import 'package:flutter_test/flutter_test.dart';
import 'package:scroll/src/domain/expense/pii_masker.dart';

void main() {
  final masker = PiiMasker();

  group('PiiMasker', () {
    test(
        'masks 10-digit phones, emails, phone VPAs, and person names while keeping merchant VPAs, amounts, bank masks, and ref IDs',
        () {
      const input =
          'INR 2,000.00 credited to A/C XX1234 from Priya Nair via UPI Ref 435609112233 '
          '(98XXXXXX10@ybl, alt 9845098450@okaxis). Contact 9876543210 or priya.nair@gmail.com. '
          'Also paid Rs.349.00 to VPA swiggy@icici from A/C XX1234.';

      final result = masker.mask(input);

      // Personal phone numbers, phone VPAs, emails, and person names must be masked.
      expect(result.maskedText, isNot(contains('9876543210')));
      expect(result.maskedText, isNot(contains('98XXXXXX10')));
      expect(result.maskedText, isNot(contains('9845098450')));
      expect(result.maskedText, isNot(contains('priya.nair@gmail.com')));
      expect(result.maskedText, isNot(contains('Priya Nair')));

      // Expected placeholder structure.
      expect(result.maskedText, contains('EMAIL_1'));
      expect(result.maskedText, contains('PHONE_1@ybl'));
      expect(result.maskedText, contains('PHONE_2@okaxis'));
      expect(result.maskedText, contains('PHONE_3'));
      expect(result.maskedText, contains('from PERSON_1'));

      // Non-PII transaction context MUST remain intact.
      expect(result.maskedText, contains('swiggy@icici'));
      expect(result.maskedText, contains('XX1234'));
      expect(result.maskedText, contains('INR 2,000.00'));
      expect(result.maskedText, contains('Rs.349.00'));
      expect(result.maskedText, contains('435609112233'));

      // Reversible unmasking restores original text verbatim.
      expect(result.unmask(result.maskedText), input);
    });

    test('preserves merchant names after from/to while masking person names',
        () {
      const merchantSms =
          'Rs.649.00 refunded to your HDFC Bank Credit Card XX9087 from AMAZON SELLER SERVICES. '
          'Amt Rs 285.00 debited towards Uber India Systems and Paid Rs 260 to Blue Tokai Coffee.';
      const personSms =
          'Rs 500.00 debited from A/C XX1234 to Rahul Sharma via UPI Ref 435611223344.';

      final merchantMasked = masker.mask(merchantSms);
      expect(merchantMasked.maskedText, contains('AMAZON SELLER SERVICES'));
      expect(merchantMasked.maskedText, contains('Uber India Systems'));
      expect(merchantMasked.maskedText, contains('Blue Tokai Coffee'));
      expect(merchantMasked.hasMaskedData, isFalse);

      final personMasked = masker.mask(personSms);
      expect(personMasked.maskedText, isNot(contains('Rahul Sharma')));
      expect(personMasked.maskedText, contains('to PERSON_1'));
      expect(personMasked.maskedText, contains('XX1234'));
      expect(personMasked.maskedText, contains('435611223344'));
      expect(personMasked.unmask('PERSON_1'), 'Rahul Sharma');
    });

    test('reuses identical placeholders and avoids partial PHONE_1 vs PHONE_10 collision',
        () {
      final inputs = <String>[
        'Paid to 9811111101@ybl',
        for (var i = 2; i <= 10; i++)
          'Call 98111111${i.toString().padLeft(2, '0')}',
      ];

      final batchResult = masker.maskBatch(inputs);
      expect(batchResult.maskedTexts.first, 'Paid to PHONE_1@ybl');
      expect(batchResult.maskedTexts.last, 'Call PHONE_10');

      final unmaskedLast =
          PiiMasker.unmask(batchResult.maskedTexts.last, batchResult.tokenToOriginal);
      expect(unmaskedLast, 'Call 9811111110');
    });
  });
}
