import 'package:flutter_test/flutter_test.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';
import 'package:scroll/src/domain/sms/sms_filter.dart';

SmsMessage _msg({
  required int id,
  required String address,
  required String body,
  bool isIncoming = true,
}) {
  return SmsMessage(
    id: id,
    threadId: 1,
    address: address,
    body: body,
    timestamp: DateTime.utc(2026, 12, 22, 10, 0),
    isIncoming: isIncoming,
    status: isIncoming ? SmsStatus.received : SmsStatus.sent,
  );
}

void main() {
  const filter = SmsFilter();

  group('SmsFilter.classifySms & OTP extraction', () {
    test('classifies 10-digit numbers as personal even if body mentions money',
        () {
      final sms = _msg(
        id: 1,
        address: '+919845098450',
        body:
            'Good. Sent Rs 2,000 on UPI for society maintenance, let me know.',
      );

      final result = filter.classifySms(sms);
      expect(result.tab, SmsTab.personal);
      expect(result.isPersonalSender, isTrue);
      expect(result.otpCode, isNull);
    });

    test('extracts 4, 6, and 8 digit OTPs accurately and ignores noise numbers',
        () {
      final swiggyOtp = _msg(
        id: 2,
        address: 'JM-SWIGGY',
        body:
            '482910 is your Swiggy OTP to login. Do not share this OTP with anyone. Valid for 5 mins.',
      );
      final hdfcTxnOtp = _msg(
        id: 3,
        address: 'AD-HDFOTP',
        body:
            '618492 is the OTP for transaction of Rs.1,899.00 on HDFC Credit Card XX9087 at AMAZON PAY INDIA. Do not share OTP.',
      );
      final netbankingOtp = _msg(
        id: 4,
        address: 'AD-HDFOTP',
        body:
            'OTP is 739204 for NetBanking login on HDFC Bank. Never share OTP with anyone. Ref #9921.',
      );
      final fourDigitOtp = _msg(
        id: 5,
        address: 'AX-APPOTP',
        body: 'Use verification code 4821 to sign in.',
      );
      final eightDigitOtp = _msg(
        id: 6,
        address: 'AD-BANKIT',
        body: 'Your one-time password is 84920193 for login. Valid 3 mins.',
      );

      expect(filter.classifySms(swiggyOtp).tab, SmsTab.otp);
      expect(filter.extractOtpCode(swiggyOtp.body), '482910');

      expect(filter.classifySms(hdfcTxnOtp).tab, SmsTab.otp);
      expect(filter.extractOtpCode(hdfcTxnOtp.body), '618492');

      expect(filter.classifySms(netbankingOtp).tab, SmsTab.otp);
      expect(filter.extractOtpCode(netbankingOtp.body), '739204');

      expect(filter.classifySms(fourDigitOtp).tab, SmsTab.otp);
      expect(filter.extractOtpCode(fourDigitOtp.body), '4821');

      expect(filter.classifySms(eightDigitOtp).tab, SmsTab.otp);
      expect(filter.extractOtpCode(eightDigitOtp.body), '84920193');
    });

    test('does not treat bank transaction debit with security footer as OTP',
        () {
      final txn = _msg(
        id: 7,
        address: 'AD-HDFCBK',
        body:
            'Rs.349.00 debited from A/C XX1234 on 22-12-26 to VPA swiggy@icici (UPI Ref No 435612987654). Never share OTP/PIN.',
      );

      final result = filter.classifySms(txn);
      expect(result.tab, SmsTab.transactions);
      expect(result.otpCode, isNull);
    });

    test('classifies promotional and order tracking SMS as promos', () {
      final myntra = _msg(
        id: 8,
        address: 'AX-MYNTRA',
        body:
            'MYNTRA END OF REASON SALE! Flat 60% OFF on Roadster & HRX. Use code EORS60 before midnight. T&C apply.',
      );
      final bajajLoan = _msg(
        id: 9,
        address: 'AD-BAJAJF',
        body:
            'Congrats! Pre-approved Personal Loan of Rs.5,00,000 ready at 10.99% p.a. Zero processing fee. Apply now: bit.ly/bf-loan',
      );
      final swiggyOrder = _msg(
        id: 10,
        address: 'JM-SWIGGY',
        body:
            'Your Swiggy order #194827381 from Meghana Foods has been picked up by delivery partner.',
      );

      expect(filter.classifySms(myntra).tab, SmsTab.promos);
      expect(filter.classifySms(bajajLoan).tab, SmsTab.promos);
      expect(filter.classifySms(swiggyOrder).tab, SmsTab.promos);
    });
  });

  group('SmsFilter.evaluateForExpense pre-filter', () {
    test('accepts bank and UPI alerts with known sender + amount + money verb',
        () {
      final hdfcDebit = _msg(
        id: 20,
        address: 'AD-HDFCBK',
        body:
            'Rs.349.00 debited from A/C XX1234 on 22-12-26 to VPA swiggy@icici (UPI Ref No 435612987654).',
      );
      final phonePe = _msg(
        id: 21,
        address: 'AD-PHNEPE',
        body:
            'Paid ₹260.00 to Blue Tokai Coffee via PhonePe from HDFC XX1234. UPI Ref: 435601112233.',
      );
      final iciciFailed = _msg(
        id: 22,
        address: 'VM-ICICIB',
        body:
            'Transaction of Rs.3,499.00 on ICICI Bank Debit Card XX4321 at FLIPKART failed due to timeout. No amount debited.',
      );

      expect(filter.evaluateForExpense(hdfcDebit).shouldExtract, isTrue);
      expect(filter.evaluateForExpense(phonePe).shouldExtract, isTrue);
      expect(filter.evaluateForExpense(iciciFailed).shouldExtract, isTrue);
    });

    test('drops pure OTPs even when they mention an amount, logging dropReason',
        () {
      final otpWithAmount = _msg(
        id: 23,
        address: 'AD-HDFOTP',
        body:
            '618492 is the OTP for transaction of Rs.1,899.00 on HDFC Credit Card XX9087 at AMAZON PAY INDIA. Do not share OTP.',
      );

      final res = filter.evaluateForExpense(otpWithAmount);
      expect(res.shouldExtract, isFalse);
      expect(res.dropReason, 'pure_otp');
    });

    test('drops pre-approved loan promos and bill-due reminders without debit',
        () {
      final loanPromo = _msg(
        id: 24,
        address: 'AD-BAJAJF',
        body:
            'Congrats! Pre-approved Personal Loan of Rs.5,00,000 ready at 10.99% p.a. Apply now.',
      );
      final billReminder = _msg(
        id: 25,
        address: 'AD-BAJAJF',
        body:
            'Reminder: Your Bajaj Finserv EMI Bill of Rs.4,200.00 is due on 28-12-26. Pay before due date to avoid late fee.',
      );

      final loanRes = filter.evaluateForExpense(loanPromo);
      expect(loanRes.shouldExtract, isFalse);
      expect(loanRes.dropReason, 'loan_promo');

      final billRes = filter.evaluateForExpense(billReminder);
      expect(billRes.shouldExtract, isFalse);
      expect(billRes.dropReason, 'bill_due_reminder');
    });

    test('supports manual "Missed one? Add it" override for dropped SMS', () {
      final personalChat = _msg(
        id: 26,
        address: '+919845098450',
        body: 'Sent Rs 2,000 on UPI for society maintenance.',
      );

      final autoRes = filter.evaluateForExpense(personalChat);
      expect(autoRes.shouldExtract, isFalse);
      expect(autoRes.dropReason, 'personal_sender');

      final manualRes = filter.evaluateForExpense(
        personalChat,
        manuallyIncluded: true,
      );
      expect(manualRes.shouldExtract, isTrue);
      expect(manualRes.manuallyOverridden, isTrue);
      expect(manualRes.dropReason, isNull);
    });
  });

  group('BlockedSenderPattern', () {
    test('supports exact phone normalization and wildcard patterns like AD-*',
        () {
      final now = DateTime.utc(2026, 12, 22);
      final exactPhone = BlockedSenderPattern(
        id: 'b1',
        pattern: '9876543210',
        matchType: BlockMatchType.exact,
        createdAt: now,
      );
      final wildcard = BlockedSenderPattern.fromWildcard(
        id: 'b2',
        wildcardPattern: 'AD-*',
        createdAt: now,
      );

      expect(exactPhone.matches('+919876543210'), isTrue);
      expect(exactPhone.matches('+919999999999'), isFalse);

      expect(wildcard.matches('AD-BAJAJF'), isTrue);
      expect(wildcard.matches('AD-HDFCBK'), isTrue);
      expect(wildcard.matches('AX-MYNTRA'), isFalse);
    });
  });
}
