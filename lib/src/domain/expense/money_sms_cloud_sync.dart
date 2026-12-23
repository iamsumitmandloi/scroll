import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../entities/expense_entities.dart';
import '../entities/sms_entities.dart';
import '../repositories/expense_repository.dart';
import '../repositories/settings_repository.dart';
import '../sms/sms_filter.dart';

/// Outcome of one [MoneySmsCloudSync.syncNow] call.
class CloudSyncResult {
  const CloudSyncResult({
    this.uploaded = 0,
    this.keptLocal = 0,
    this.skippedByServer = 0,
    this.error,
    this.ran = true,
  });

  const CloudSyncResult.notRun() : this(ran: false);

  final int uploaded;

  /// Rows that failed the money filter re-check and never left the phone.
  final int keptLocal;
  final int skippedByServer;
  final String? error;
  final bool ran;
}

/// Opt-in upload of money SMS to the user's own sync worker, so an agent can
/// review them over MCP.
///
/// Privacy rule: only rows that got past the money filter are candidates, with
/// or without AI extraction (see [ExpenseRepository.getUnsyncedMoneySms]), and
/// each is re-checked with the same bank/UPI [SmsFilter] right before upload.
/// OTPs, personal chats and login alerts never leave the phone. The worker
/// refuses pure OTPs too.
class MoneySmsCloudSync {
  MoneySmsCloudSync({
    required ExpenseRepository expenseRepository,
    required SettingsRepository settingsRepository,
    http.Client? httpClient,
    SmsFilter? smsFilter,
    DateTime Function()? clock,
  })  : _expenseRepository = expenseRepository,
        _settingsRepository = settingsRepository,
        _http = httpClient ?? http.Client(),
        _filter = smsFilter ?? const SmsFilter(),
        _clock = clock ?? DateTime.now;

  static const int pageSize = 50;
  static const int maxPagesPerRun = 40; // 2,000 SMS per run, rest next time

  final ExpenseRepository _expenseRepository;
  final SettingsRepository _settingsRepository;
  final http.Client _http;
  final SmsFilter _filter;
  final DateTime Function() _clock;

  Future<CloudSyncResult>? _inFlight;

  /// Uploads pending money SMS. Safe to call often; concurrent calls share
  /// one run. Never throws: network errors come back in [CloudSyncResult.error].
  Future<CloudSyncResult> syncNow() {
    return _inFlight ??= _run().whenComplete(() => _inFlight = null);
  }

  Future<CloudSyncResult> _run() async {
    final settings = await _settingsRepository.getSettings();
    if (!settings.cloudSyncEnabled || !settings.hasCloudSyncConfig) {
      return const CloudSyncResult.notRun();
    }
    final Uri endpoint;
    try {
      endpoint = Uri.parse(settings.cloudSyncUrl!.trim()).resolve('/v1/sms');
    } catch (_) {
      return const CloudSyncResult(error: 'Sync URL is not valid');
    }
    if (endpoint.scheme != 'https' && endpoint.host != 'localhost') {
      return const CloudSyncResult(error: 'Sync URL must use https');
    }

    final knownSenders = await _expenseRepository.getKnownSenders();
    final senders =
        knownSenders.isEmpty ? StarterKnownSenders.defaults : knownSenders;

    var uploaded = 0;
    var keptLocal = 0;
    var skipped = 0;
    for (var page = 0; page < maxPagesPerRun; page++) {
      final rows = await _expenseRepository.getUnsyncedMoneySms(limit: pageSize);
      if (rows.isEmpty) break;

      final toUpload = <MoneySmsRecord>[];
      final localOnly = <int>[];
      for (final r in rows) {
        if (_passesMoneyFilter(r, senders)) {
          toUpload.add(r);
        } else {
          localOnly.add(r.smsId);
        }
      }

      final done = <int>[...localOnly];
      if (toUpload.isNotEmpty) {
        final items = <Map<String, Object?>>[];
        for (final r in toUpload) {
          items.add(await _toPayload(r));
        }
        final http.Response response;
        try {
          response = await _http
              .post(
                endpoint,
                headers: <String, String>{
                  'Authorization': 'Bearer ${settings.cloudSyncToken!.trim()}',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode(<String, Object?>{'sms': items}),
              )
              .timeout(const Duration(seconds: 30));
        } catch (e) {
          return CloudSyncResult(
            uploaded: uploaded,
            keptLocal: keptLocal,
            skippedByServer: skipped,
            error: 'Sync server not reachable: $e',
          );
        }
        if (response.statusCode != 200) {
          return CloudSyncResult(
            uploaded: uploaded,
            keptLocal: keptLocal,
            skippedByServer: skipped,
            error: response.statusCode == 401
                ? 'Sync token was rejected'
                : 'Sync server returned HTTP ${response.statusCode}',
          );
        }
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final accepted = (decoded['accepted'] as List<dynamic>? ?? const [])
            .whereType<num>()
            .map((n) => n.toInt())
            .toList();
        final serverSkipped = (decoded['skipped'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map((m) => m['sms_id'])
            .whereType<num>()
            .map((n) => n.toInt())
            .toList();
        uploaded += accepted.length;
        skipped += serverSkipped.length;
        done
          ..addAll(accepted)
          ..addAll(serverSkipped);
      }
      keptLocal += localOnly.length;

      // "Synced" here means "sync is finished with this row": uploaded, or
      // deliberately kept on the phone. Either way it isn't looked at again.
      await _expenseRepository.markMoneySmsSynced(done, _clock().toUtc());
      if (done.isEmpty) break; // nothing moved: don't spin
      if (rows.length < pageSize) break;
    }
    return CloudSyncResult(
      uploaded: uploaded,
      keptLocal: keptLocal,
      skippedByServer: skipped,
    );
  }

  bool _passesMoneyFilter(MoneySmsRecord r, List<KnownSender> senders) {
    final sms = SmsMessage(
      id: r.smsId,
      threadId: r.threadId,
      address: r.sender,
      body: r.body,
      timestamp: r.smsTime,
      isIncoming: true,
      status: SmsStatus.received,
    );
    return _filter
        .evaluateForExpense(
          sms,
          knownSenders: senders,
          manuallyIncluded: r.manuallyIncluded,
        )
        .shouldExtract;
  }

  Future<Map<String, Object?>> _toPayload(MoneySmsRecord r) async {
    Map<String, Object?>? extraction;
    final txnId = r.extractedTransactionId;
    if (txnId != null) {
      final t = await _expenseRepository.getTransactionById(txnId);
      if (t != null) {
        extraction = <String, Object?>{
          'amount_rupees': (t.amountPaise / 100).toStringAsFixed(2),
          'direction': t.direction.name,
          'kind': t.kind.name,
          'merchant': t.merchantDisplay ?? t.merchantRaw,
          'category': t.categoryId,
          'account_last4': t.accountLast4,
          'ref_id': t.refId,
          'txn_time': t.txnTime.toUtc().toIso8601String(),
          'merged_sms_ids': t.sourceSmsIds,
        };
      }
    }
    return <String, Object?>{
      'sms_id': r.smsId,
      'thread_id': r.threadId,
      'sender': r.sender,
      'body': r.body,
      'sms_time': r.smsTime.toUtc().millisecondsSinceEpoch,
      'device_status': r.status.name,
      if (extraction != null) 'device_extraction': extraction,
    };
  }
}
