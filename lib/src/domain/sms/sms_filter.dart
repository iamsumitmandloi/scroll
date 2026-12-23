import '../entities/expense_entities.dart';
import '../entities/sms_entities.dart';

/// Classification output for inbox tab routing and 1-tap OTP extraction.
class SmsClassification {
  const SmsClassification({
    required this.tab,
    this.otpCode,
    this.isPersonalSender = false,
    this.isKnownFinancialSender = false,
  });

  final SmsTab tab;
  final String? otpCode;
  final bool isPersonalSender;
  final bool isKnownFinancialSender;
}

/// Decision output from the expense pre-filter before invoking AI extraction.
class MoneyPreFilterResult {
  const MoneyPreFilterResult({
    required this.shouldExtract,
    this.dropReason,
    this.matchedKnownSender = false,
    this.manuallyOverridden = false,
  });

  final bool shouldExtract;
  final String? dropReason;
  final bool matchedKnownSender;
  final bool manuallyOverridden;
}

/// Pure-Dart SMS classifier, OTP code extractor, and high-recall money SMS
/// pre-filter.
class SmsFilter {
  const SmsFilter();

  static final RegExp _dltHeaderRegex =
      RegExp(r'^[A-Za-z]{2}-([A-Za-z0-9]{3,12})(?:-[A-Za-z])?$');
  static final RegExp _bareAlphaHeaderRegex = RegExp(r'^[A-Za-z0-9]{4,12}$');

  static final RegExp _otpKeywordRegex = RegExp(
    r'\b(?:otp|one[\s-]?time[\s-]?(?:password|passcode|pin)|verification\s+code|security\s+code|auth(?:entication)?\s+code|login\s+code|passcode|cvv)\b',
    caseSensitive: false,
  );

  static final List<RegExp> _otpExtractPatterns = <RegExp>[
    RegExp(
      r'(?:^|\s)(?:[A-Za-z]-)?(\d{4,8})\s+is\s+(?:the\s+|your\s+)?(?:[\w\s\-]{0,28}?)(?:otp|one[\s-]?time[\s-]?(?:password|passcode|pin)|verification\s+code|security\s+code|passcode|login\s+code)\b',
      caseSensitive: false,
    ),
    RegExp(
      r'\b(?:otp|one[\s-]?time[\s-]?(?:password|passcode|pin)|verification\s+code|security\s+code|passcode|login\s+code)\b(?:\s+(?:for|to|of)\s+[^.!?\n]{1,40})?\s*(?:is|:|-|is\s*:)?\s*(?:[A-Za-z]-)?(\d{4,8})\b',
      caseSensitive: false,
    ),
    RegExp(
      r'\b(?:use|enter)\s+(?:otp|code|verification\s+code)?\s*[:#-]?\s*(\d{4,8})\b',
      caseSensitive: false,
    ),
  ];

  static final RegExp _amountTokenRegex = RegExp(
    r'(?:(?:₹|INR|Rs\.?)\s*\d[\d,]*(?:\.\d{1,2})?|\d[\d,]*(?:\.\d{1,2})?\s*(?:INR|Rs\.?))',
    caseSensitive: false,
  );

  static final RegExp _moneyKeywordRegex = RegExp(
    r'\b(?:debited|credited|spent|paid|withdrawn|refunded|refund|reversed|reversal|deducted|charged|received|payment|purchase|transfer(?:red)?|sent|failed|declined|timeout|unsuccessful|avl\.?\s*bal(?:ance)?|available\s+bal(?:ance)?|avl\.?\s*lmt|auto[\s-]?debit|autopay|mandate|nach|ecs|txn|transaction)\b',
    caseSensitive: false,
  );

  static final RegExp _completedTxnVerbRegex = RegExp(
    r'\b(?:debited|credited|spent|paid|withdrawn|refunded|reversed|deducted|charged|payment\s+of\s+.{1,40}?\s+received|received\s+towards|failed\s+due\s+to|no\s+amount\s+debited|avl\.?\s*bal(?:ance)?|transfer(?:red)?\s+to)\b',
    caseSensitive: false,
  );

  static final RegExp _bankOrPaymentContextRegex = RegExp(
    r'\b(?:bank|a/c|acct|account|card|credit\s+card|debit\s+card|upi|vpa|neft|imps|rtgs|atm|wallet|phonepe|gpay|google\s+pay|paytm|amazon\s+pay|cred|hdfc|icici|sbi|axis|kotak|yes\s+bank|idfc|indusind|pnb|bob|federal|rbl|amex|rupay|visa|mastercard)\b',
    caseSensitive: false,
  );

  static final RegExp _loanOrOfferPromoRegex = RegExp(
    r'\b(?:pre[\s-]?approved|preapproved|personal\s+loan|instant\s+loan|loan\s+ready|apply\s+now|zero\s+processing\s+fee|credit\s+limit\s+upgrade|0%\s+down\s+payment|emi\s+store|click\s+to\s+activate|flat\s+\d+%\s+off|use\s+code|end\s+of\s+reason\s+sale|wishlist|expiring|grab\s+now|t&c\s+apply|shop\s+for)\b',
    caseSensitive: false,
  );

  static final RegExp _billDueReminderRegex = RegExp(
    r'\b(?:is\s+due\s+on|bill\s+(?:of|is)\s+due|payment\s+due|due\s+date|avoid\s+late\s+fee|minimum\s+due|min\.?\s*amt\.?\s*due|total\s+amt\.?\s*due|statement\s+generated|reminder:)\b',
    caseSensitive: false,
  );

  static final RegExp _nonMoneyPromoKeywordsRegex = RegExp(
    r'\b(?:sale|discount|off|offer|coupon|promo|deal|order\s+#?\d+|delivery\s+partner|picked\s+up|out\s+for\s+delivery|subscribe|unsubscribe|win\s+up\s+to|cashback\s+on|supercoins)\b',
    caseSensitive: false,
  );

  /// Extracts the normalized brand/entity code from an Indian DLT sender header
  /// (e.g. `AD-HDFCBK` -> `HDFCBK`, `AX-MYNTRA-P` -> `MYNTRA`).
  static String extractSenderBrand(String address) {
    final trimmed = address.trim().toUpperCase();
    final dltMatch = _dltHeaderRegex.firstMatch(trimmed);
    if (dltMatch != null) {
      return dltMatch.group(1)!;
    }
    return trimmed;
  }

  /// Returns `true` when [address] represents a personal 10-digit (or E.164)
  /// phone number rather than an alphanumeric brand header or short code.
  static bool isPersonalPhoneNumber(String address) {
    final trimmed = address.trim();
    if (trimmed.isEmpty) return false;
    if (RegExp(r'[A-Za-z]').hasMatch(trimmed)) return false;
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    return digits.length >= 10 && digits.length <= 15;
  }

  /// Returns `true` when [address] is an alphanumeric service/business header.
  static bool isAlphanumericSender(String address) {
    final trimmed = address.trim();
    if (_dltHeaderRegex.hasMatch(trimmed)) return true;
    return RegExp(r'[A-Za-z]').hasMatch(trimmed) &&
        _bareAlphaHeaderRegex.hasMatch(trimmed.replaceAll('-', ''));
  }

  /// Checks whether [address] matches any enabled [KnownSender] rule.
  KnownSender? matchKnownSender(
    String address, {
    List<KnownSender> knownSenders = StarterKnownSenders.defaults,
  }) {
    final normalizedBrand = extractSenderBrand(address);
    final upperAddress = address.trim().toUpperCase();
    for (final sender in knownSenders) {
      if (!sender.isEnabled) continue;
      final pattern = sender.senderPattern.trim().toUpperCase();
      if (pattern.isEmpty) continue;
      if (normalizedBrand == pattern ||
          upperAddress == pattern ||
          normalizedBrand.contains(pattern)) {
        return sender;
      }
    }
    return null;
  }

  /// Extracts a 4–8 digit OTP code when [body] (or [sender]) indicates an OTP
  /// message; otherwise returns `null`.
  String? extractOtpCode(String body, {String? sender}) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return null;

    final senderUpper = (sender ?? '').toUpperCase();
    final hasOtpHeader = senderUpper.contains('OTP');
    final hasOtpKeyword = _otpKeywordRegex.hasMatch(trimmed);

    if (!hasOtpKeyword && !hasOtpHeader) {
      return null;
    }

    // If a transaction SMS merely includes a security footer ("Never share OTP")
    // without an actual OTP token, do not falsely classify it as an OTP.
    final isGenericFooterOnly = RegExp(
      r'(?:never|do\s+not)\s+share\s+(?:your\s+)?otp',
      caseSensitive: false,
    ).hasMatch(trimmed);

    for (final pattern in _otpExtractPatterns) {
      final match = pattern.firstMatch(trimmed);
      if (match != null) {
        final code = match.group(1);
        if (code != null && _isPlausibleOtp(code, trimmed)) {
          return code;
        }
      }
    }

    if (isGenericFooterOnly && !hasOtpHeader) {
      // Only check fallback if the word OTP appears outside the "do not share" clause.
      final withoutWarning = trimmed.replaceAll(
        RegExp(
          r'(?:never|do\s+not)\s+share\s+(?:your\s+)?otp[^.!?\n]*',
          caseSensitive: false,
        ),
        '',
      );
      if (!_otpKeywordRegex.hasMatch(withoutWarning)) {
        return null;
      }
    }

    // Fallback: look for standalone 4–8 digit candidate tokens not tied to
    // amounts, card masks, references, dates, or toll-free helplines.
    final matches = RegExp(r'(?<![A-Za-z0-9#₹.])\b(\d{4,8})\b(?!\.\d{2})')
        .allMatches(trimmed);
    String? bestCandidate;
    for (final m in matches) {
      final code = m.group(1)!;
      final before =
          trimmed.substring((m.start - 16).clamp(0, m.start), m.start);
      final after =
          trimmed.substring(m.end, (m.end + 10).clamp(m.end, trimmed.length));
      if (RegExp(r'(?:ref|rrn|order|#|xx|x|rs\.?|inr|₹|1800)\s*$',
              caseSensitive: false)
          .hasMatch(before)) {
        continue;
      }
      if (RegExp(r'^[-/]\d{2}').hasMatch(after)) {
        continue; // Date like 22-12-26
      }
      if (code.startsWith('1800') || code.startsWith('1860')) {
        continue;
      }
      if (_isPlausibleOtp(code, trimmed)) {
        if (code.length == 6) return code;
        bestCandidate ??= code;
      }
    }
    return bestCandidate;
  }

  static bool _isPlausibleOtp(String code, String body) {
    if (code.length < 4 || code.length > 8) return false;
    // Reject years like 2025/2026 if surrounded by date syntax.
    if ((code == '2024' || code == '2025' || code == '2026' || code == '2027') &&
        body.contains('-$code')) {
      return false;
    }
    return true;
  }

  /// Classifies an SMS message into `personal`, `transactions`, `otp`, or `promos`
  /// and extracts its OTP code when applicable.
  SmsClassification classifySms(
    SmsMessage sms, {
    List<KnownSender> knownSenders = StarterKnownSenders.defaults,
  }) {
    final otp = extractOtpCode(sms.body, sender: sms.address);
    final known = matchKnownSender(sms.address, knownSenders: knownSenders);
    final personal = isPersonalPhoneNumber(sms.address);

    if (otp != null) {
      return SmsClassification(
        tab: SmsTab.otp,
        otpCode: otp,
        isPersonalSender: personal,
        isKnownFinancialSender: known != null,
      );
    }

    if (personal) {
      return SmsClassification(
        tab: SmsTab.personal,
        isPersonalSender: true,
        isKnownFinancialSender: known != null,
      );
    }

    final body = sms.body;
    final hasAmount = _amountTokenRegex.hasMatch(body);
    final hasCompletedVerb = _completedTxnVerbRegex.hasMatch(body);
    final isPromo = _loanOrOfferPromoRegex.hasMatch(body) ||
        (_billDueReminderRegex.hasMatch(body) && !hasCompletedVerb);

    if (!isPromo &&
        hasAmount &&
        hasCompletedVerb &&
        (known != null || _bankOrPaymentContextRegex.hasMatch(body))) {
      return SmsClassification(
        tab: SmsTab.transactions,
        isPersonalSender: false,
        isKnownFinancialSender: known != null,
      );
    }

    if (known != null && hasAmount && !isPromo && _moneyKeywordRegex.hasMatch(body)) {
      return const SmsClassification(
        tab: SmsTab.transactions,
        isPersonalSender: false,
        isKnownFinancialSender: true,
      );
    }

    if (_nonMoneyPromoKeywordsRegex.hasMatch(body) || isPromo || isAlphanumericSender(sms.address)) {
      return SmsClassification(
        tab: SmsTab.promos,
        isPersonalSender: false,
        isKnownFinancialSender: known != null,
      );
    }

    return SmsClassification(
      tab: SmsTab.personal,
      isPersonalSender: false,
      isKnownFinancialSender: known != null,
    );
  }

  /// High-recall pre-filter deciding whether an SMS should be passed to the
  /// AI/canned extraction engine, logging [MoneyPreFilterResult.dropReason]
  /// whenever filtered out.
  ///
  /// Setting [manuallyIncluded] to `true` honors the user's `"Missed one? Add it"`
  /// override and bypasses automatic exclusions.
  MoneyPreFilterResult evaluateForExpense(
    SmsMessage sms, {
    List<KnownSender> knownSenders = StarterKnownSenders.defaults,
    bool manuallyIncluded = false,
  }) {
    final known = matchKnownSender(sms.address, knownSenders: knownSenders);

    if (manuallyIncluded) {
      return MoneyPreFilterResult(
        shouldExtract: true,
        matchedKnownSender: known != null,
        manuallyOverridden: true,
      );
    }

    if (!sms.isIncoming) {
      return MoneyPreFilterResult(
        shouldExtract: false,
        dropReason: 'outgoing_message',
        matchedKnownSender: known != null,
      );
    }

    if (isPersonalPhoneNumber(sms.address)) {
      return MoneyPreFilterResult(
        shouldExtract: false,
        dropReason: 'personal_sender',
        matchedKnownSender: known != null,
      );
    }

    final body = sms.body;
    final otp = extractOtpCode(body, sender: sms.address);
    if (otp != null) {
      // Drop pure OTPs even when they mention a transaction amount (e.g. "618492 is the OTP for transaction of Rs.1,899.00").
      final isConfirmedPostTxnWithOtp = RegExp(
        r'\b(?:has\s+been\s+debited|debited\s+from|spent\s+on|credited\s+to)\b',
        caseSensitive: false,
      ).hasMatch(body);
      if (!isConfirmedPostTxnWithOtp) {
        return MoneyPreFilterResult(
          shouldExtract: false,
          dropReason: 'pure_otp',
          matchedKnownSender: known != null,
        );
      }
    }

    if (_loanOrOfferPromoRegex.hasMatch(body) &&
        !_completedTxnVerbRegex.hasMatch(body)) {
      return MoneyPreFilterResult(
        shouldExtract: false,
        dropReason: 'loan_promo',
        matchedKnownSender: known != null,
      );
    }

    if (_billDueReminderRegex.hasMatch(body) &&
        !_completedTxnVerbRegex.hasMatch(body)) {
      return MoneyPreFilterResult(
        shouldExtract: false,
        dropReason: 'bill_due_reminder',
        matchedKnownSender: known != null,
      );
    }

    if (!_amountTokenRegex.hasMatch(body)) {
      return MoneyPreFilterResult(
        shouldExtract: false,
        dropReason: 'no_amount_token',
        matchedKnownSender: known != null,
      );
    }

    final hasBankOrUpiHeader = known != null ||
        (isAlphanumericSender(sms.address) &&
            _bankOrPaymentContextRegex.hasMatch(body));

    if (!hasBankOrUpiHeader) {
      return const MoneyPreFilterResult(
        shouldExtract: false,
        dropReason: 'unrecognized_sender',
        matchedKnownSender: false,
      );
    }

    if (!_moneyKeywordRegex.hasMatch(body)) {
      return MoneyPreFilterResult(
        shouldExtract: false,
        dropReason: 'no_money_keyword',
        matchedKnownSender: known != null,
      );
    }

    return MoneyPreFilterResult(
      shouldExtract: true,
      matchedKnownSender: known != null,
    );
  }
}
