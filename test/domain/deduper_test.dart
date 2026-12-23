import 'package:flutter_test/flutter_test.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/expense/deduper.dart';

MoneyTransaction _txn({
  required String id,
  required int smsId,
  required int amountPaise,
  TransactionKind kind = TransactionKind.debit,
  TransactionDirection direction = TransactionDirection.debit,
  Instrument instrument = Instrument.upi,
  String? accountLast4 = '1234',
  String? bankName,
  String? merchantId,
  String? merchantRaw,
  String? merchantDisplay,
  String? counterparty,
  String categoryId = 'other',
  String? refId,
  DateTime? txnTime,
  int? balanceAfterPaise,
  bool isUserEdited = false,
}) {
  final t = txnTime ?? DateTime.utc(2026, 12, 22, 10, 0);
  return MoneyTransaction(
    id: id,
    kind: kind,
    direction: direction,
    amountPaise: amountPaise,
    instrument: instrument,
    accountLast4: accountLast4,
    bankName: bankName,
    merchantId: merchantId,
    merchantRaw: merchantRaw,
    merchantDisplay: merchantDisplay,
    counterparty: counterparty,
    categoryId: categoryId,
    refId: refId,
    txnTime: t,
    balanceAfterPaise: balanceAfterPaise,
    sourceSmsIds: <int>[smsId],
    createdAt: t,
    updatedAt: t,
    isUserEdited: isUserEdited,
  );
}

void main() {
  const deduper = Deduper();

  group('Deduper Rule 1 (exact refId)', () {
    test('merges bank SMS and UPI app SMS sharing exact refId and keeps both sourceSmsIds',
        () {
      final phonePe = _txn(
        id: 'txn_sms_803',
        smsId: 803,
        amountPaise: 34900,
        accountLast4: '1234',
        merchantId: 'swiggy',
        merchantDisplay: 'Swiggy',
        categoryId: 'food',
        refId: '435612987654',
        txnTime: DateTime.utc(2026, 12, 22, 9, 59),
      );
      final hdfc = _txn(
        id: 'txn_sms_406',
        smsId: 406,
        amountPaise: 34900,
        accountLast4: '1234',
        bankName: 'HDFC Bank',
        merchantId: 'swiggy',
        merchantRaw: 'swiggy@icici',
        merchantDisplay: 'Swiggy',
        categoryId: 'food',
        refId: '435612987654',
        txnTime: DateTime.utc(2026, 12, 22, 10, 0),
        balanceAfterPaise: 4825050,
      );

      final merged = deduper.deduplicateAll(<MoneyTransaction>[phonePe, hdfc]);
      expect(merged, hasLength(1));
      expect(merged.first.sourceSmsIds, <int>[406, 803]);
      expect(merged.first.balanceAfterPaise, 4825050);
      expect(merged.first.bankName, 'HDFC Bank');
      expect(merged.first.refId, '435612987654');
    });
  });

  group('Deduper Rule 2 (no ref fuzzy window)', () {
    test('merges matching amountPaise, direction, accountLast4, and merchant within 10 min',
        () {
      final hdfc = _txn(
        id: 'txn_sms_404',
        smsId: 404,
        amountPaise: 28500,
        accountLast4: '1234',
        bankName: 'HDFC Bank',
        merchantRaw: 'Uber India Systems',
        merchantDisplay: 'Uber',
        categoryId: 'travel',
        txnTime: DateTime.utc(2026, 12, 21, 10, 0),
        balanceAfterPaise: 4659950,
      );
      final phonePe = _txn(
        id: 'txn_sms_801',
        smsId: 801,
        amountPaise: 28500,
        accountLast4: '1234',
        merchantRaw: 'Uber India Systems',
        merchantDisplay: 'Uber',
        categoryId: 'travel',
        txnTime: DateTime.utc(2026, 12, 21, 10, 4),
      );

      final match = deduper.findMatch(phonePe, <MoneyTransaction>[hdfc]);
      expect(match, isNotNull);
      expect(match!.rule, DedupeRule.fuzzyWindow);

      final merged = deduper.merge(hdfc, phonePe);
      expect(merged.sourceSmsIds, <int>[404, 801]);
      expect(merged.balanceAfterPaise, 4659950);
    });

    test('matches via counterparty when accountLast4 is absent and respects configurable window',
        () {
      final a = _txn(
        id: 'a',
        smsId: 1,
        amountPaise: 50000,
        accountLast4: null,
        counterparty: 'Blue Tokai Coffee',
        merchantDisplay: 'Blue Tokai Coffee',
        txnTime: DateTime.utc(2026, 12, 22, 10, 0),
      );
      final b = _txn(
        id: 'b',
        smsId: 2,
        amountPaise: 50000,
        accountLast4: null,
        counterparty: 'Blue Tokai Coffee',
        merchantDisplay: 'Blue Tokai Coffee',
        txnTime: DateTime.utc(2026, 12, 22, 10, 12),
      );

      // Default 10-minute window rejects 12-minute gap.
      expect(deduper.findMatch(b, <MoneyTransaction>[a]), isNull);
      // Configurable 15-minute window merges it.
      expect(
        deduper.findMatch(
          b,
          <MoneyTransaction>[a],
          window: const Duration(minutes: 15),
        ),
        isNotNull,
      );
    });

    test('does not merge when explicit refIds differ or merchants differ', () {
      final swiggy = _txn(
        id: 'a',
        smsId: 1,
        amountPaise: 34900,
        merchantId: 'swiggy',
        merchantDisplay: 'Swiggy',
        refId: 'REF111111',
      );
      final zomato = _txn(
        id: 'b',
        smsId: 2,
        amountPaise: 34900,
        merchantId: 'zomato',
        merchantDisplay: 'Zomato',
        refId: 'REF222222',
      );
      final swiggySecondOrder = _txn(
        id: 'c',
        smsId: 3,
        amountPaise: 34900,
        merchantId: 'swiggy',
        merchantDisplay: 'Swiggy',
        refId: 'REF333333',
      );

      expect(deduper.findMatch(zomato, <MoneyTransaction>[swiggy]), isNull);
      expect(
        deduper.findMatch(swiggySecondOrder, <MoneyTransaction>[swiggy]),
        isNull,
      );
    });
  });

  group('Deduper.splitTransaction', () {
    test('detaches a single wrongly merged SMS or splits all sourceSmsIds', () {
      final sms1Txn = _txn(
        id: 'txn_sms_10',
        smsId: 10,
        amountPaise: 28500,
        bankName: 'HDFC Bank',
        merchantDisplay: 'Uber',
        txnTime: DateTime.utc(2026, 12, 22, 10, 0),
        balanceAfterPaise: 4659950,
      );
      final sms2Txn = _txn(
        id: 'txn_sms_11',
        smsId: 11,
        amountPaise: 28500,
        merchantDisplay: 'Uber',
        txnTime: DateTime.utc(2026, 12, 22, 10, 4),
      );

      final merged = deduper.merge(sms1Txn, sms2Txn);
      expect(merged.sourceSmsIds, <int>[10, 11]);

      // Detach SMS 11 specifically.
      final singleSplit = deduper.splitTransaction(
        merged: merged,
        originalPerSmsTransactions: <MoneyTransaction>[sms1Txn, sms2Txn],
        smsIdToSplitOut: 11,
      );
      expect(singleSplit.remaining, isNotNull);
      expect(singleSplit.remaining!.sourceSmsIds, <int>[10]);
      expect(singleSplit.remaining!.balanceAfterPaise, 4659950);
      expect(singleSplit.splitTransactions, hasLength(1));
      expect(singleSplit.splitTransactions.first.sourceSmsIds, <int>[11]);
      expect(singleSplit.splitTransactions.first.id, 'txn_sms_11');

      // Full split of all sources.
      final fullSplit = deduper.splitTransaction(
        merged: merged,
        originalPerSmsTransactions: <MoneyTransaction>[sms1Txn, sms2Txn],
      );
      expect(fullSplit.remaining, isNull);
      expect(fullSplit.splitTransactions, hasLength(2));
      expect(
        fullSplit.splitTransactions.map((t) => t.sourceSmsIds.single).toSet(),
        <int>{10, 11},
      );
    });
  });
}
