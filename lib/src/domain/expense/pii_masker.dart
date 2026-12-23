/// Result of masking PII in a single text or batch.
class PiiMaskResult {
  const PiiMaskResult({
    required this.maskedText,
    required this.tokenToOriginal,
  });

  final String maskedText;
  final Map<String, String> tokenToOriginal;

  bool get hasMaskedData => tokenToOriginal.isNotEmpty;

  /// Restores masked placeholders (`PHONE_1`, `EMAIL_1`, `PERSON_1`, ...)
  /// in [text] back to their original values using [tokenToOriginal].
  String unmask(String text) => PiiMasker.unmask(text, tokenToOriginal);
}

/// Masks personal identifiers before any SMS text is sent to a cloud AI engine,
/// while preserving monetary amounts, masked card/account digits (`XX1234`),
/// UPI/bank reference IDs, merchant names, and merchant VPAs (`swiggy@icici`).
class PiiMasker {
  PiiMasker({Set<String> extraPreservedMerchants = const <String>{}})
      : _extraPreservedMerchants = extraPreservedMerchants
            .map((e) => e.trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toSet();

  final Set<String> _extraPreservedMerchants;

  static final RegExp _emailRegex = RegExp(
    r'\b[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(?:\.[A-Za-z0-9\-]+)+\b',
  );

  // Matches UPI VPAs where the user handle is a phone number (e.g. 9845098450@okaxis,
  // 919876543210@ybl) or a partially-masked phone number (e.g. 98XXXXXX10@ybl,
  // 98****3210@okicici, XXXXXX8450@ibl).
  static final RegExp _phoneVpaRegex = RegExp(
    r'(?<![A-Za-z0-9._\-])((?:\+?91)?(?:[6-9]\d{9}|[0-9Xx*]{6,12}))@([A-Za-z][A-Za-z0-9]{1,24})(?![A-Za-z0-9.])',
  );

  // Matches Indian 10-digit mobile numbers with optional +91/91/0 prefix and spaces/dashes,
  // while avoiding 12-digit UPI RRN/Ref numbers and toll-free helplines.
  static final RegExp _phoneRegex = RegExp(
    r'(?<![A-Za-z0-9])(?:(?:\+91|91|0)[\s\-]?)?([6-9]\d{4}[\s\-]?\d{5})(?!\d)',
  );

  static final RegExp _refContextPrefixRegex = RegExp(
    r'(?:ref(?:\s*no\.?|\s*id)?|rrn|utr|upi(?:\s*ref(?:\s*no\.?)?)?|txn(?:\s*id)?|order(?:\s*id)?|#)\s*[:\-]?\s*$',
    caseSensitive: false,
  );

  // Captures candidate 1-3 word name phrase immediately after `from` or `to`,
  // stopping before transaction boundary markers or punctuation.
  static final RegExp _fromToPhraseRegex = RegExp(
    r'\b(from|to)\s+((?:(?:Mr|Mrs|Ms|Dr|Shri|Smt)\.?\s+)?(?!on\b|via\b|for\b|at\b|in\b|by\b|ref\b|upi\b|neft\b|imps\b|rtgs\b|avl\b|available\b|call\b|sms\b|if\b|towards\b|against\b|using\b|from\b|to\b)[A-Za-z][A-Za-z.]{1,20}(?:\s+(?!on\b|via\b|for\b|at\b|in\b|by\b|ref\b|upi\b|neft\b|imps\b|rtgs\b|avl\b|available\b|call\b|sms\b|if\b|towards\b|against\b|using\b|from\b|to\b)[A-Za-z][A-Za-z.]{0,20}){0,2})(?=\s+(?:on|via|for|at|in|by|ref|upi|neft|imps|rtgs|avl|available|call|sms|if|towards|against|using|from|to)\b|\s*[.,;:\n\(\)\-\d]|$)',
    caseSensitive: false,
  );

  static final RegExp _placeholderRegex =
      RegExp(r'\b(?:PHONE_SENDER|PHONE|EMAIL|PERSON)_\d+\b');

  static const Set<String> _nonPersonFirstTokens = <String>{
    'a',
    'an',
    'the',
    'your',
    'my',
    'our',
    'this',
    'that',
    'a/c',
    'ac',
    'acct',
    'account',
    'card',
    'credit',
    'debit',
    'bank',
    'vpa',
    'upi',
    'neft',
    'imps',
    'rtgs',
    'atm',
    'wallet',
    'netbanking',
    'merchant',
    'unknown',
    'self',
    'own',
    'hdfc',
    'icici',
    'sbi',
    'axis',
    'kotak',
    'yes',
    'idfc',
    'indusind',
    'pnb',
    'bob',
    'federal',
    'rbl',
    'amex',
    'phonepe',
    'gpay',
    'google',
    'paytm',
    'amazon',
    'cred',
    'razorpay',
    'pay',
    'avoid',
    'activate',
    'login',
    'verify',
    'complete',
    'unlock',
    'claim',
    'get',
  };

  static const Set<String> _businessIndicatorTokens = <String>{
    'pvt',
    'ltd',
    'limited',
    'llp',
    'inc',
    'corp',
    'corporation',
    'co',
    'company',
    'enterprises',
    'services',
    'solutions',
    'systems',
    'technologies',
    'technology',
    'tech',
    'india',
    'online',
    'retail',
    'stores',
    'store',
    'mart',
    'supermarket',
    'motors',
    'petrol',
    'pump',
    'fuel',
    'fuels',
    'pharmacy',
    'hospital',
    'clinic',
    'restaurant',
    'cafe',
    'coffee',
    'foods',
    'food',
    'kitchen',
    'bakery',
    'brewpub',
    'pay',
    'billpay',
    'payments',
    'recharge',
    'refund',
    'bank',
    'card',
    'credit',
    'account',
    'acct',
    'metro',
    'railways',
    'airlines',
    'airways',
    'cabs',
    'travels',
    'logistics',
    'digital',
    'telecom',
    'fibernet',
    'broadband',
    'power',
    'electricity',
    'gas',
    'water',
    'insurance',
    'finance',
    'finserv',
    'ecom',
    'marketplace',
    'seller',
    'sellers',
  };

  static const Set<String> _knownMerchantTokens = <String>{
    'swiggy',
    'zomato',
    'uber',
    'ola',
    'rapido',
    'amazon',
    'flipkart',
    'myntra',
    'ajio',
    'nykaa',
    'meesho',
    'bigbasket',
    'blinkit',
    'zepto',
    'instamart',
    'dunzo',
    'jiomart',
    'irctc',
    'makemytrip',
    'goibibo',
    'cleartrip',
    'redbus',
    'indigo',
    'vistara',
    'airindia',
    'bookmyshow',
    'netflix',
    'spotify',
    'hotstar',
    'youtube',
    'apple',
    'microsoft',
    'airtel',
    'jio',
    'vodafone',
    'bsnl',
    'bescom',
    'tata',
    'reliance',
    'croma',
    'decathlon',
    'starbucks',
    'dominos',
    'mcdonalds',
    'kfc',
    'haldirams',
    'shell',
    'hpcl',
    'bpcl',
    'iocl',
    'fastag',
    'namma',
    'blue',
    'tokai',
    'acme',
    'lic',
    'zerodha',
    'groww',
  };

  /// Masks PII in a single SMS body and returns the masked text + reversible map.
  PiiMaskResult mask(
    String input, {
    Set<String> preservedMerchants = const <String>{},
  }) {
    final session = _MaskSession(
      preservedMerchants: <String>{
        ..._extraPreservedMerchants,
        ...preservedMerchants.map((e) => e.trim().toLowerCase()),
      },
    );
    final masked = session.maskText(input);
    return PiiMaskResult(
      maskedText: masked,
      tokenToOriginal: Map<String, String>.unmodifiable(session.tokenToOriginal),
    );
  }

  /// Masks PII across multiple SMS texts using a shared placeholder namespace
  /// (`PHONE_1`, `EMAIL_1`, `PERSON_1`, ...).
  ({List<String> maskedTexts, Map<String, String> tokenToOriginal}) maskBatch(
    List<String> inputs, {
    Set<String> preservedMerchants = const <String>{},
  }) {
    final session = _MaskSession(
      preservedMerchants: <String>{
        ..._extraPreservedMerchants,
        ...preservedMerchants.map((e) => e.trim().toLowerCase()),
      },
    );
    final maskedTexts = inputs.map(session.maskText).toList(growable: false);
    return (
      maskedTexts: maskedTexts,
      tokenToOriginal: Map<String, String>.unmodifiable(session.tokenToOriginal),
    );
  }

  /// Replaces masked placeholders in [text] with their original values.
  static String unmask(String text, Map<String, String> tokenToOriginal) {
    if (text.isEmpty || tokenToOriginal.isEmpty) return text;
    return text.replaceAllMapped(_placeholderRegex, (match) {
      final token = match.group(0)!;
      return tokenToOriginal[token] ?? token;
    });
  }
}

class _MaskSession {
  _MaskSession({required this.preservedMerchants});

  final Set<String> preservedMerchants;
  final Map<String, String> tokenToOriginal = <String, String>{};
  final Map<String, String> _originalToToken = <String, String>{};

  int _phoneSeq = 0;
  int _emailSeq = 0;
  int _personSeq = 0;

  String _getOrCreateToken(String prefix, String original) {
    final key = '$prefix::$original';
    final existing = _originalToToken[key];
    if (existing != null) return existing;

    final nextNum = switch (prefix) {
      'PHONE' => ++_phoneSeq,
      'EMAIL' => ++_emailSeq,
      'PERSON' => ++_personSeq,
      _ => 1,
    };
    final token = '${prefix}_$nextNum';
    _originalToToken[key] = token;
    tokenToOriginal[token] = original;
    return token;
  }

  String maskText(String input) {
    if (input.isEmpty) return input;

    // 1. Emails first (so email local/domain parts aren't misparsed as VPA/names).
    var text = input.replaceAllMapped(PiiMasker._emailRegex, (m) {
      return _getOrCreateToken('EMAIL', m.group(0)!);
    });

    // 2. Phone-based UPI VPAs (e.g. 98XXXXXX10@ybl -> PHONE_1@ybl, 9845098450@okaxis -> PHONE_1@okaxis).
    // Preserves merchant VPAs like swiggy@icici.
    text = text.replaceAllMapped(PiiMasker._phoneVpaRegex, (m) {
      final localPart = m.group(1)!;
      final handle = m.group(2)!;
      if (!_looksLikePhoneVpaLocalPart(localPart)) {
        return m.group(0)!;
      }
      final token = _getOrCreateToken('PHONE', localPart);
      return '$token@$handle';
    });

    // 3. Standalone 10-digit Indian mobile numbers (outside Ref/RRN/UTR/Order IDs).
    text = text.replaceAllMapped(PiiMasker._phoneRegex, (m) {
      final prefixStart = (m.start - 24).clamp(0, m.start);
      final preceding = text.substring(prefixStart, m.start);
      if (PiiMasker._refContextPrefixRegex.hasMatch(preceding)) {
        return m.group(0)!;
      }
      final fullMatch = m.group(0)!;
      return _getOrCreateToken('PHONE', fullMatch);
    });

    // 4. Person names after `from` / `to` while preserving accounts, VPAs, banks, and merchants.
    text = text.replaceAllMapped(PiiMasker._fromToPhraseRegex, (m) {
      final prep = m.group(1)!;
      final candidate = m.group(2)!.trim();
      if (!_looksLikePersonName(candidate)) {
        return m.group(0)!;
      }
      final token = _getOrCreateToken('PERSON', candidate);
      return '$prep $token';
    });

    return text;
  }

  bool _looksLikePhoneVpaLocalPart(String localPart) {
    // Reject if already masked placeholder.
    if (localPart.startsWith('PHONE_') || localPart.startsWith('EMAIL_')) {
      return false;
    }
    // Check masked phone pattern like 98XXXXXX10, 98****3210, XXXXXX8450.
    final hasMaskChar =
        localPart.contains('X') || localPart.contains('x') || localPart.contains('*');
    if (hasMaskChar) {
      // Must consist exclusively of digits and X/x/* characters, length 8..14.
      return RegExp(r'^(?:\+?91)?[0-9Xx*]{8,12}$').hasMatch(localPart);
    }
    // Unmasked digits: must be 10 digits [6-9]xxxxxxxxx or +91/91 + 10 digits.
    final digits = localPart.replaceAll(RegExp(r'\D'), '');
    if (digits.length != localPart.replaceFirst('+', '').length) {
      return false;
    }
    if (digits.length == 10 && RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
      return true;
    }
    if (digits.length == 12 && RegExp(r'^91[6-9]\d{9}$').hasMatch(digits)) {
      return true;
    }
    return false;
  }

  bool _looksLikePersonName(String candidate) {
    final trimmed = candidate.trim();
    if (trimmed.isEmpty) return false;
    // Skip placeholders already inserted in steps 1-3.
    if (trimmed.startsWith('PHONE_') ||
        trimmed.startsWith('EMAIL_') ||
        trimmed.startsWith('PERSON_')) {
      return false;
    }
    // Skip masked card/account digits like XX1234 or X8901.
    if (RegExp(r'^X{1,4}\d{2,6}$', caseSensitive: false).hasMatch(trimmed)) {
      return false;
    }

    final lowerFull = trimmed.toLowerCase();
    if (preservedMerchants.contains(lowerFull)) {
      return false;
    }
    for (final preserved in preservedMerchants) {
      if (lowerFull.contains(preserved)) {
        return false;
      }
    }

    final tokens = trimmed
        .split(RegExp(r'\s+'))
        .map((t) => t.replaceAll(RegExp(r'[^A-Za-z0-9/]'), '').toLowerCase())
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty || tokens.length > 4) return false;

    if (PiiMasker._nonPersonFirstTokens.contains(tokens.first)) {
      return false;
    }

    for (final token in tokens) {
      if (PiiMasker._businessIndicatorTokens.contains(token) ||
          PiiMasker._knownMerchantTokens.contains(token) ||
          preservedMerchants.contains(token)) {
        return false;
      }
    }

    // Common SMS non-name phrases like "login", "avail", "know more".
    if (tokens.length == 1 && tokens.first.length < 3) {
      return false;
    }

    return true;
  }
}
