import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';
import 'package:scroll/src/domain/expense/extraction_engine.dart';

SmsMessage _sms({
  required int id,
  required String address,
  required String body,
  DateTime? timestamp,
}) {
  return SmsMessage(
    id: id,
    threadId: 1,
    address: address,
    body: body,
    timestamp: timestamp ?? DateTime.utc(2026, 12, 22, 10, 0),
    isIncoming: true,
    status: SmsStatus.received,
  );
}

void main() {
  group('CannedExtractionEngine', () {
    const engine = CannedExtractionEngine();

    test('extracts integer paise debit, balance, refId, accountLast4, and VPA',
        () async {
      final sms = _sms(
        id: 406,
        address: 'AD-HDFCBK',
        body:
            'Rs.349.00 debited from A/C XX1234 on 22-12-26 to VPA swiggy@icici (UPI Ref No 435612987654). Avl Bal Rs.48,250.50 -HDFC Bank',
      );

      final result = await engine.extractSingle(sms);
      expect(result.isValid, isTrue);
      expect(result.isTransaction, isTrue);
      expect(result.kind, TransactionKind.debit);
      expect(result.direction, TransactionDirection.debit);
      expect(result.amountPaise, 34900);
      expect(result.balanceAfterPaise, 4825050);
      expect(result.accountLast4, '1234');
      expect(result.bankName, 'HDFC Bank');
      expect(result.instrument, Instrument.upi);
      expect(result.refId, '435612987654');
      expect(result.merchantRaw, 'swiggy@icici');
    });

    test('tags credit card bill payment as TransactionDirection.transfer',
        () async {
      final sms = _sms(
        id: 402,
        address: 'AD-HDFCBK',
        body:
            'Thank you! Payment of Rs.12,450.00 towards HDFC Credit Card XX9087 received on 19-12-26 via NetBanking from A/C XX1234. Ref NB88441200.',
      );

      final result = await engine.extractSingle(sms);
      expect(result.isValid, isTrue);
      expect(result.isCreditCardBillPayment, isTrue);
      expect(result.direction, TransactionDirection.transfer);
      expect(result.amountPaise, 1245000);
      expect(result.refId, 'NB88441200');
    });

    test('marks failed transactions as TransactionKind.failed with none direction',
        () async {
      final sms = _sms(
        id: 503,
        address: 'VM-ICICIB',
        body:
            'Transaction of Rs.3,499.00 on ICICI Bank Debit Card XX4321 at FLIPKART failed due to timeout on 17-12-26. No amount debited.',
      );

      final result = await engine.extractSingle(sms);
      expect(result.isValid, isTrue);
      expect(result.kind, TransactionKind.failed);
      expect(result.direction, TransactionDirection.none);
      expect(result.amountPaise, 349900);
    });
  });

  group('CloudflareWorkersAiEngine', () {
    test(
        'masks personal PII before HTTP call, preserves merchant VPA, unmasks locally, and tags CC bill transfer',
        () async {
      late String capturedRequestBody;
      final mockClient = MockClient((http.Request request) async {
        expect(
          request.url.toString(),
          'https://api.cloudflare.com/client/v4/accounts/acct_123/ai/run/@cf/meta/llama-3.1-8b-instruct',
        );
        expect(request.headers['Authorization'], 'Bearer tok_secret');
        capturedRequestBody = request.body;

        final responsePayload = <String, Object?>{
          'success': true,
          'result': <String, Object?>{
            'response': jsonEncode(<String, Object?>{
              'items': <Map<String, Object?>>[
                <String, Object?>{
                  'sms_id': 1,
                  'is_transaction': true,
                  'kind': 'credit',
                  'direction': 'credit',
                  'amount_paise': 200000,
                  'currency': 'INR',
                  'instrument': 'upi',
                  'account_last4': '1234',
                  'bank_name': 'HDFC Bank',
                  'merchant_raw': null,
                  'merchant_normalized': null,
                  'counterparty': 'PERSON_1 (PHONE_1@ybl)',
                  'category_hint': 'transfers',
                  'ref_id': '435609112233',
                  'txn_time_iso': '2026-12-22T09:55:00Z',
                  'balance_after_paise': 4859950,
                  'is_credit_card_bill_payment': false,
                  'confidence': 0.96,
                },
                <String, Object?>{
                  'sms_id': 2,
                  'is_transaction': true,
                  'kind': 'debit',
                  // Intentionally returned as 'debit' by AI to verify enforcement to 'transfer':
                  'direction': 'debit',
                  'amount_paise': 1245000,
                  'currency': 'INR',
                  'instrument': 'netbanking',
                  'account_last4': '9087',
                  'bank_name': 'HDFC Bank',
                  'merchant_raw': 'HDFC Credit Card',
                  'merchant_normalized': 'HDFC Credit Card',
                  'counterparty': 'HDFC Credit Card',
                  'category_hint': 'bills',
                  'ref_id': 'NB88441200',
                  'txn_time_iso': '2026-12-22T09:00:00Z',
                  'is_credit_card_bill_payment': false,
                  'confidence': 0.95,
                },
              ],
            }),
          },
        };
        return http.Response(jsonEncode(responsePayload), 200);
      });

      final engine = CloudflareWorkersAiEngine(
        httpClient: mockClient,
        accountId: 'acct_123',
        apiToken: 'tok_secret',
      );

      final sms1 = _sms(
        id: 1,
        address: 'AD-HDFCBK',
        body:
            'INR 2,000.00 credited to A/C XX1234 from Priya Nair (98XXXXXX10@ybl, email priya@gmail.com, tel 9876543210) via UPI Ref 435609112233; paid Rs.100 to swiggy@icici.',
      );
      final sms2 = _sms(
        id: 2,
        address: 'AD-HDFCBK',
        body:
            'Thank you! Payment of Rs.12,450.00 towards HDFC Credit Card XX9087 received via NetBanking from A/C XX1234. Ref NB88441200.',
      );

      final results = await engine.extractBatch(<SmsMessage>[sms1, sms2]);

      // Verify raw personal PII NEVER left the device in the HTTP payload.
      expect(capturedRequestBody, isNot(contains('Priya Nair')));
      expect(capturedRequestBody, isNot(contains('98XXXXXX10')));
      expect(capturedRequestBody, isNot(contains('priya@gmail.com')));
      expect(capturedRequestBody, isNot(contains('9876543210')));

      // Merchant VPA, bank mask, amount, and ref ID remained intact for the AI.
      expect(capturedRequestBody, contains('swiggy@icici'));
      expect(capturedRequestBody, contains('XX1234'));
      expect(capturedRequestBody, contains('435609112233'));

      expect(results, hasLength(2));
      expect(results[0].isValid, isTrue);
      expect(results[0].amountPaise, 200000);
      expect(results[0].counterparty, 'Priya Nair (98XXXXXX10@ybl)');

      expect(results[1].isValid, isTrue);
      expect(results[1].isCreditCardBillPayment, isTrue);
      expect(results[1].direction, TransactionDirection.transfer);
    });

    test(
        'masks personal phone numbers in sender field (including non-Indian numbers) while preserving alphanumeric headers',
        () async {
      late String capturedRequestBody;
      final mockClient = MockClient((http.Request request) async {
        capturedRequestBody = request.body;
        return http.Response(
          jsonEncode(<String, Object?>{
            'success': true,
            'result': <String, Object?>{
              'response': jsonEncode(<String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{
                    'sms_id': 201,
                    'is_transaction': true,
                    'kind': 'debit',
                    'direction': 'debit',
                    'amount_paise': 42000,
                    'counterparty': 'PHONE_1',
                    'txn_time_iso': '2026-12-22T10:00:00Z',
                  },
                  <String, Object?>{
                    'sms_id': 202,
                    'is_transaction': true,
                    'kind': 'debit',
                    'direction': 'debit',
                    'amount_paise': 15000,
                    'counterparty': 'PHONE_SENDER_1',
                    'txn_time_iso': '2026-12-22T10:00:00Z',
                  },
                ],
              }),
            },
          }),
          200,
        );
      });

      final engine = CloudflareWorkersAiEngine(
        httpClient: mockClient,
        accountId: 'acct_123',
        apiToken: 'tok_secret',
      );

      final personalIndian = _sms(
        id: 201,
        address: '+919820112233',
        body: 'Paid Rs 420.00 to Uber for airport cab',
      );
      final personalIntl = _sms(
        id: 202,
        address: '+14155550199',
        body: 'Paid Rs 150.00 to Metro',
      );

      final results = await engine.extractBatch(
        <SmsMessage>[personalIndian, personalIntl],
      );

      expect(capturedRequestBody, isNot(contains('9820112233')));
      expect(capturedRequestBody, isNot(contains('14155550199')));
      expect(capturedRequestBody, contains('PHONE_1'));
      expect(capturedRequestBody, contains('PHONE_SENDER_1'));

      expect(results[0].isValid, isTrue);
      expect(results[0].counterparty, '+919820112233');
      expect(results[1].isValid, isTrue);
      expect(results[1].counterparty, '+14155550199');
    });

    test('rejects hallucinated amount not present in original SMS text',
        () async {
      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode(<String, Object?>{
            'success': true,
            'result': <String, Object?>{
              'response': jsonEncode(<String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{
                    'sms_id': 10,
                    'is_transaction': true,
                    'kind': 'debit',
                    'direction': 'debit',
                    'amount_paise': 99900, // Hallucinated ₹999 (SMS says ₹349)
                    'txn_time_iso': '2026-12-22T10:00:00Z',
                  },
                ],
              }),
            },
          }),
          200,
        );
      });

      final engine = CloudflareWorkersAiEngine(
        httpClient: mockClient,
        accountId: 'acct_123',
        apiToken: 'tok_secret',
      );

      final sms = _sms(
        id: 10,
        address: 'AD-HDFCBK',
        body: 'Rs.349.00 debited from A/C XX1234 to VPA swiggy@icici.',
      );

      final result = await engine.extractSingle(sms);
      expect(result.isValid, isFalse);
      expect(result.rejectionReason, 'amount_not_found_in_sms');
    });

    test('rejects timestamp outside SMS date range', () async {
      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode(<String, Object?>{
            'success': true,
            'result': <String, Object?>{
              'response': jsonEncode(<String, Object?>{
                'items': <Map<String, Object?>>[
                  <String, Object?>{
                    'sms_id': 11,
                    'is_transaction': true,
                    'kind': 'debit',
                    'direction': 'debit',
                    'amount_paise': 34900,
                    'txn_time_iso': '2024-01-01T10:00:00Z', // Way out of range
                  },
                ],
              }),
            },
          }),
          200,
        );
      });

      final engine = CloudflareWorkersAiEngine(
        httpClient: mockClient,
        accountId: 'acct_123',
        apiToken: 'tok_secret',
      );

      final sms = _sms(
        id: 11,
        address: 'AD-HDFCBK',
        body: 'Rs.349.00 debited from A/C XX1234 to VPA swiggy@icici.',
        timestamp: DateTime.utc(2026, 12, 22, 10, 0),
      );

      final result = await engine.extractSingle(sms);
      expect(result.isValid, isFalse);
      expect(result.rejectionReason, 'timestamp_out_of_range');
    });

    test('throws ExtractionException when credentials are missing or HTTP fails',
        () async {
      final engineNoCreds = CloudflareWorkersAiEngine(
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      final sms = _sms(
        id: 12,
        address: 'AD-HDFCBK',
        body: 'Rs.349.00 debited from A/C XX1234.',
      );

      await expectLater(
        engineNoCreds.extractSingle(sms),
        throwsA(isA<ExtractionException>()),
      );

      final engineHttpErr = CloudflareWorkersAiEngine(
        httpClient: MockClient((_) async => http.Response('Unauthorized', 401)),
        accountId: 'acct',
        apiToken: 'bad',
      );

      await expectLater(
        engineHttpErr.extractSingle(sms),
        throwsA(
          isA<ExtractionException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
    });
  });
}
