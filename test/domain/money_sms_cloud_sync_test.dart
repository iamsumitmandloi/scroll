import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scroll/src/data/data.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';
import 'package:scroll/src/domain/expense/backfill_pipeline.dart';
import 'package:scroll/src/domain/expense/money_sms_cloud_sync.dart';
import 'package:scroll/src/domain/repositories/sms_repository.dart';

MoneySmsRecord _rec(
  int id,
  String sender,
  String body,
  MoneySmsStatus status, {
  String? dropReason,
}) {
  final t = DateTime.utc(2026, 12, 22, 10).add(Duration(minutes: id));
  return MoneySmsRecord(
    smsId: id,
    threadId: id,
    sender: sender,
    body: body,
    smsTime: t,
    status: status,
    dropReason: dropReason,
    createdAt: t,
    updatedAt: t,
  );
}

class _Inbox implements SmsRepository {
  _Inbox(this.messages);

  final List<SmsMessage> messages;

  @override
  Future<List<SmsMessage>> queryMessagesForBackfill({
    DateTime? since,
    int page = 0,
    int pageSize = 100,
  }) async =>
      messages.skip(page * pageSize).take(pageSize).toList();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SmsMessage _sms(int id, String sender, String body) => SmsMessage(
      id: id,
      threadId: id,
      address: sender,
      body: body,
      timestamp: DateTime.utc(2026, 12, 22, 10).add(Duration(minutes: id)),
      isIncoming: true,
      status: SmsStatus.received,
    );

void main() {
  late ExpenseRepositoryImpl repo;
  late SettingsRepositoryImpl settings;
  late List<Map<String, dynamic>> uploads;
  late List<String?> authHeaders;

  const on = AppSettings(
    aiEngine: AiEngineType.demo,
    cloudSyncEnabled: true,
    cloudSyncUrl: 'https://scroll-sync.example.workers.dev',
    cloudSyncToken: 'device-token-abcdefghijklmnopqrstuvwxyz',
  );

  MockClient okServer() => MockClient((req) async {
        authHeaders.add(req.headers['Authorization']);
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        uploads.add(body);
        final ids = (body['sms'] as List).map((e) => (e as Map)['sms_id']).toList();
        return http.Response(jsonEncode({'accepted': ids, 'skipped': []}), 200);
      });

  setUp(() async {
    uploads = <Map<String, dynamic>>[];
    authHeaders = <String?>[];
    repo = ExpenseRepositoryImpl();
    settings = SettingsRepositoryImpl(inMemoryOnly: true, initialSettings: on);
    await repo.saveMoneySmsBatch(<MoneySmsRecord>[
      _rec(1, 'AD-HDFCBK', 'Rs.349.00 debited from A/C XX1234 to VPA swiggy@icici (UPI Ref No 435612987654).', MoneySmsStatus.extracted),
      _rec(2, 'AD-HDFCBK', 'Rs.1,200.00 debited from A/C XX1234 towards AMAZON. Avl Bal Rs.5,000.00', MoneySmsStatus.failed),
      _rec(3, 'AD-HDFCBK', '482913 is your OTP for login. Do not share.', MoneySmsStatus.filteredOut, dropReason: 'pure_otp'),
      _rec(4, '+919820112233', 'Bhai, dinner at 9? I paid Rs.500 last time', MoneySmsStatus.filteredOut, dropReason: 'personal_sender'),
      _rec(5, 'AD-HDFCBK', 'Rs.75.00 debited from A/C XX1234 to VPA chai@icici', MoneySmsStatus.pending),
      _rec(6, 'AD-HDFCBK', '618492 is the OTP for transaction of Rs.1,899.00', MoneySmsStatus.pending),
      _rec(7, '+919820112233', 'I paid Rs.500 for dinner', MoneySmsStatus.pending),
      _rec(8, 'AD-HDFCBK', 'Rs.90.00 debited from A/C XX1234', MoneySmsStatus.filteredOut, dropReason: 'ai_extraction_disabled'),
    ]);
  });

  test('uploads bank SMS that pass the filter, AI-checked or still queued', () async {
    final sync = MoneySmsCloudSync(
      expenseRepository: repo,
      settingsRepository: settings,
      httpClient: okServer(),
    );
    final r = await sync.syncNow();
    expect(r.error, isNull);
    expect(r.uploaded, 3);
    expect(r.keptLocal, 2); // queued OTP and personal chat
    expect(authHeaders.single, 'Bearer device-token-abcdefghijklmnopqrstuvwxyz');

    final sent = (uploads.single['sms'] as List).cast<Map<String, dynamic>>();
    expect(sent.map((e) => e['sms_id']), <int>[1, 2, 5]);
    final allBodies = sent.map((e) => e['body'] as String).join('\n');
    expect(allBodies, isNot(contains('OTP')));
    expect(allBodies, isNot(contains('dinner')));

    // Nothing new: second run sends nothing.
    final again = await sync.syncNow();
    expect(again.uploaded, 0);
    expect(uploads.length, 1);
  });

  test('without an AI key, backfill then sync uploads the whole filtered inbox',
      () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dbRepo = ExpenseRepositoryImpl(database: db);
    final noAiKey = SettingsRepositoryImpl(
      inMemoryOnly: true,
      initialSettings: on.copyWith(aiEngine: AiEngineType.cloudflareWorkersAi),
    );
    await BackfillPipeline(
      smsRepository: _Inbox(<SmsMessage>[
        for (var i = 1; i <= 60; i++)
          _sms(i, 'AD-HDFCBK', 'Rs.$i.00 debited from A/C XX1234 to VPA shop$i@icici'),
        _sms(61, 'AD-HDFCBK', '618492 is the OTP for transaction of Rs.1,899.00'),
        _sms(62, '+919820112233', 'I paid Rs.500 for dinner'),
      ]),
      expenseRepository: dbRepo,
      settingsRepository: noAiKey,
    ).runBackfill();

    final sync = MoneySmsCloudSync(
      expenseRepository: dbRepo,
      settingsRepository: noAiKey,
      httpClient: okServer(),
    );
    final r = await sync.syncNow();
    expect(r.error, isNull);
    final sentIds = uploads
        .expand((u) => (u['sms'] as List).cast<Map<String, dynamic>>())
        .map((e) => e['sms_id'])
        .toList();
    expect(sentIds, List<int>.generate(60, (i) => i + 1));
    expect((await sync.syncNow()).uploaded, 0);
  });

  test('a rejected token stops the run and marks nothing', () async {
    final sync = MoneySmsCloudSync(
      expenseRepository: repo,
      settingsRepository: settings,
      httpClient: MockClient((_) async => http.Response('{}', 401)),
    );
    final r = await sync.syncNow();
    expect(r.error, contains('token'));
    expect((await repo.getUnsyncedMoneySms()).length, 5);
  });

  test('does nothing when sync is off', () async {
    await settings.updateSettings(on.copyWith(cloudSyncEnabled: false));
    var called = false;
    final sync = MoneySmsCloudSync(
      expenseRepository: repo,
      settingsRepository: settings,
      httpClient: MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      }),
    );
    final r = await sync.syncNow();
    expect(r.ran, isFalse);
    expect(called, isFalse);
  });

  test('refuses a plain http URL', () async {
    await settings.updateSettings(on.copyWith(cloudSyncUrl: 'http://evil.example'));
    final sync = MoneySmsCloudSync(
      expenseRepository: repo,
      settingsRepository: settings,
      httpClient: okServer(),
    );
    final r = await sync.syncNow();
    expect(r.error, contains('https'));
    expect(uploads, isEmpty);
  });
}
