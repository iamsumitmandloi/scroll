import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';
import 'package:scroll/src/domain/expense/extraction_engine.dart';

SmsMessage _sms(int id, String body) => SmsMessage(
      id: id,
      threadId: id,
      address: 'AD-HDFCBK',
      body: body,
      timestamp: DateTime.now().toUtc(),
      isIncoming: true,
      status: SmsStatus.received,
    );

CloudflareWorkersAiEngine _engine(MockClient client) =>
    CloudflareWorkersAiEngine(
      httpClient: client,
      accountId: 'acct',
      apiToken: 'tok',
    );

void main() {
  group('Cloudflare engine limits', () {
    test('defaults to the AI engine and a small batch', () {
      expect(const AppSettings().aiEngine, AiEngineType.cloudflareWorkersAi);
      expect(const AppSettings().backfillBatchSize, lessThanOrEqualTo(8));
    });

    test('sends max_tokens 4096 and reads rupee strings, converting in code',
        () async {
      late Map<String, dynamic> sent;
      final engine = _engine(
        MockClient((req) async {
          sent = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode(<String, Object?>{
              'success': true,
              'result': <String, Object?>{
                'response': jsonEncode(<String, Object?>{
                  'items': <Object?>[
                    <String, Object?>{
                      'sms_id': 1,
                      'is_transaction': true,
                      'kind': 'debit',
                      'direction': 'debit',
                      'amount_rupees': '1,250.50',
                      'instrument': 'upi',
                      'confidence': 0.9,
                    },
                  ],
                }),
              },
            }),
            200,
          );
        }),
      );
      final out = await engine.extractBatch(<SmsMessage>[
        _sms(1, 'Rs.1,250.50 debited from A/C XX1234 to VPA zomato@hdfcbank'),
      ]);
      expect(sent['max_tokens'], 4096);
      expect(out.single.amountPaise, 125050);
      expect(out.single.isValid, isTrue);
    });

    test('HTTP 429 becomes a quota stop that resumes after 00:00 UTC',
        () async {
      final engine = _engine(
        MockClient((_) async => http.Response('{"errors":[]}', 429)),
      );
      await expectLater(
        engine.extractBatch(<SmsMessage>[_sms(1, 'Rs.10 debited')]),
        throwsA(
          isA<ExtractionRetryLaterException>()
              .having((e) => e.reason, 'reason', RetryLaterReason.quota)
              .having((e) => e.retryAfter, 'retryAfter', isNotNull),
        ),
      );
    });

    test('classifies daily neuron errors, 5xx and other errors', () {
      final now = DateTime.utc(2026, 12, 23, 18, 30);
      final quota = CloudflareWorkersAiEngine.classifyHttpError(
        400,
        'you have used up your daily free allocation of 10,000 neurons',
        now,
      );
      expect(quota, isA<ExtractionRetryLaterException>());
      expect(
        (quota as ExtractionRetryLaterException).retryAfter,
        DateTime.utc(2026, 12, 24, 0, 5),
      );

      final down = CloudflareWorkersAiEngine.classifyHttpError(503, '', now);
      expect(
        (down as ExtractionRetryLaterException).reason,
        RetryLaterReason.transient,
      );

      final bad = CloudflareWorkersAiEngine.classifyHttpError(400, 'bad', now);
      expect(bad, isNot(isA<ExtractionRetryLaterException>()));
    });

    test('network failure is a transient stop, not a failure', () async {
      final engine = _engine(
        MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        engine.extractBatch(<SmsMessage>[_sms(1, 'Rs.10 debited')]),
        throwsA(
          isA<ExtractionRetryLaterException>()
              .having((e) => e.reason, 'reason', RetryLaterReason.transient),
        ),
      );
    });

    test('cut-off JSON is reported as truncated', () async {
      final engine = _engine(
        MockClient(
          (_) async => http.Response(
            jsonEncode(<String, Object?>{
              'success': true,
              'result': <String, Object?>{
                'response': '{"items": [{"sms_id": 1, "kind": "deb',
              },
            }),
            200,
          ),
        ),
      );
      await expectLater(
        engine.extractBatch(<SmsMessage>[_sms(1, 'Rs.10 debited')]),
        throwsA(isA<ExtractionTruncatedException>()),
      );
    });

    test('missing credentials ask to retry later instead of failing', () async {
      final engine = CloudflareWorkersAiEngine(
        httpClient: MockClient((_) async => http.Response('', 200)),
      );
      await expectLater(
        engine.extractBatch(<SmsMessage>[_sms(1, 'Rs.10 debited')]),
        throwsA(
          isA<ExtractionRetryLaterException>().having(
            (e) => e.reason,
            'reason',
            RetryLaterReason.notConfigured,
          ),
        ),
      );
    });
  });
}
