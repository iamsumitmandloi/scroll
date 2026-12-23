import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scroll/src/data/data.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/expense/money_sms_cloud_sync.dart';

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
      _rec(5, 'AD-HDFCBK', 'Rs.500 debited from A/C XX1234 for OTP 123456 verification', MoneySmsStatus.pending),
    ]);
  });

  test('uploads only extractor-checked bank SMS, with a Bearer header', () async {
    final sync = MoneySmsCloudSync(
      expenseRepository: repo,
      settingsRepository: settings,
      httpClient: okServer(),
    );
    final r = await sync.syncNow();
    expect(r.error, isNull);
    expect(r.uploaded, 2);
    expect(authHeaders.single, 'Bearer device-token-abcdefghijklmnopqrstuvwxyz');

    final sent = (uploads.single['sms'] as List).cast<Map<String, dynamic>>();
    expect(sent.map((e) => e['sms_id']), <int>[1, 2]);
    final allBodies = sent.map((e) => e['body'] as String).join('\n');
    expect(allBodies, isNot(contains('OTP')));
    expect(allBodies, isNot(contains('dinner')));

    // Nothing new: second run sends nothing.
    final again = await sync.syncNow();
    expect(again.uploaded, 0);
    expect(uploads.length, 1);
  });

  test('a rejected token stops the run and marks nothing', () async {
    final sync = MoneySmsCloudSync(
      expenseRepository: repo,
      settingsRepository: settings,
      httpClient: MockClient((_) async => http.Response('{}', 401)),
    );
    final r = await sync.syncNow();
    expect(r.error, contains('token'));
    expect((await repo.getUnsyncedMoneySms()).length, 2);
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
