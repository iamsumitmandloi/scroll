import 'dart:convert';

import 'package:http/http.dart' as http;

import '../entities/expense_entities.dart';
import '../entities/sms_entities.dart';
import '../sms/sms_filter.dart';
import 'pii_masker.dart';

/// Exception thrown when an extraction backend cannot complete a request
/// (e.g., missing credentials, network error, or non-200 API response).
class ExtractionException implements Exception {
  const ExtractionException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => statusCode == null
      ? 'ExtractionException: $message'
      : 'ExtractionException($statusCode): $message';
}

/// Why a backend asked us to stop and come back later.
enum RetryLaterReason {
  /// Daily free allocation used up (Cloudflare: 10,000 neurons/day, resets
  /// 00:00 UTC) or HTTP 429.
  quota,

  /// Network down / timeouts / 5xx. Try again on the next run.
  transient,

  /// No engine credentials yet (or the engine isn't built yet).
  notConfigured,
}

/// The backend can't take more work right now. Callers must stop the run
/// and leave the SMS unprocessed (not failed) so they're picked up later.
/// Never counts as an extraction attempt.
class ExtractionRetryLaterException extends ExtractionException {
  const ExtractionRetryLaterException(
    super.message, {
    required this.reason,
    this.retryAfter,
    super.statusCode,
  });

  final RetryLaterReason reason;

  /// Earliest time worth trying again (UTC), when known.
  final DateTime? retryAfter;

  /// Next 00:00 UTC (+5 min slack), when Cloudflare's free neurons reset.
  static DateTime nextQuotaReset(DateTime nowUtc) {
    final n = nowUtc.toUtc();
    return DateTime.utc(n.year, n.month, n.day)
        .add(const Duration(days: 1, minutes: 5));
  }
}

/// The model's JSON was cut off (hit max_tokens). Retrying the same batch
/// gives the same result, so callers should split the batch.
class ExtractionTruncatedException extends ExtractionException {
  const ExtractionTruncatedException(super.message);
}

/// Engine used when the AI engine is selected but can't run yet (missing
/// Cloudflare details, or on-device not built). It never falls back to regex:
/// it tells the pipeline to wait, so SMS stay queued for the real engine.
class UnconfiguredExtractionEngine implements ExtractionEngine {
  const UnconfiguredExtractionEngine(this.engineType, this.reason);

  @override
  final AiEngineType engineType;
  final String reason;

  Never _throw() => throw ExtractionRetryLaterException(
        reason,
        reason: RetryLaterReason.notConfigured,
      );

  @override
  Future<ExtractionResult> extractSingle(
    SmsMessage sms, {
    AppSettings? settings,
  }) async =>
      _throw();

  @override
  Future<List<ExtractionResult>> extractBatch(
    List<SmsMessage> batch, {
    AppSettings? settings,
  }) async =>
      _throw();
}

/// Abstract contract for structured transaction extraction from candidate SMS.
abstract interface class ExtractionEngine {
  AiEngineType get engineType;

  Future<ExtractionResult> extractSingle(
    SmsMessage sms, {
    AppSettings? settings,
  });

  Future<List<ExtractionResult>> extractBatch(
    List<SmsMessage> batch, {
    AppSettings? settings,
  });
}

/// Validates AI/heuristic extraction results against the source SMS text
/// and enforces credit-card bill payment transfer tagging.
abstract final class ExtractionValidator {
  static final RegExp _currencyAmountPrefixRegex = RegExp(
    r'(?:₹|INR|Rs\.?)\s*(\d[\d,]*(?:\.\d{1,2})?)',
    caseSensitive: false,
  );
  static final RegExp _currencyAmountSuffixRegex = RegExp(
    r'(\d[\d,]*(?:\.\d{1,2})?)\s*(?:INR|Rs\.?)',
    caseSensitive: false,
  );
  static final RegExp _genericAmountRegex = RegExp(
    r'\b(\d[\d,]*(?:\.\d{1,2})?)\b',
  );

  static final RegExp _ccBillPaymentRegex = RegExp(
    r'(?:payment\s+(?:of\s+.{1,45}?\s+)?(?:received\s+)?towards\s+(?:your\s+)?(?:[A-Za-z]+\s+){0,3}credit\s+card|credit\s+card\s+(?:no\.?\s*)?(?:xx?\d{2,4}\s+)?bill\s+pay(?:ment)?|paid\s+.{1,45}?\s+credit\s+card\s+bill|cred\s+credit\s+card\s+bill)',
    caseSensitive: false,
  );

  /// Returns true when the SMS body represents a credit card bill payment
  /// (which must be tagged as [TransactionDirection.transfer] to avoid double-counting spend).
  static bool isCreditCardBillPayment(String body) {
    return _ccBillPaymentRegex.hasMatch(body);
  }

  /// Extracts all monetary amounts appearing in [smsBody] as integer paise.
  static Set<int> extractAmountCandidatesPaise(String smsBody) {
    final results = <int>{};
    for (final m in _currencyAmountPrefixRegex.allMatches(smsBody)) {
      final parsed = MoneyFormat.parseRupeesToPaise(m.group(1)!);
      if (parsed != null && parsed > 0) results.add(parsed);
    }
    for (final m in _currencyAmountSuffixRegex.allMatches(smsBody)) {
      final parsed = MoneyFormat.parseRupeesToPaise(m.group(1)!);
      if (parsed != null && parsed > 0) results.add(parsed);
    }
    if (results.isEmpty) {
      for (final m in _genericAmountRegex.allMatches(smsBody)) {
        final raw = m.group(1)!;
        // Skip 4-digit card suffixes or 12-digit RRNs when no currency prefix exists.
        if (raw.length > 9 && !raw.contains('.') && !raw.contains(',')) {
          continue;
        }
        final parsed = MoneyFormat.parseRupeesToPaise(raw);
        if (parsed != null && parsed > 0) results.add(parsed);
      }
    }
    return results;
  }

  /// Verifies that [amountPaise] matches an amount literally present in [smsBody].
  static bool verifyAmountInSmsText(int amountPaise, String smsBody) {
    if (amountPaise <= 0) return false;
    final candidates = extractAmountCandidatesPaise(smsBody);
    return candidates.contains(amountPaise);
  }

  /// Verifies that [txnTime] falls within `[smsTime - maxPastDrift, smsTime + maxFutureDrift]`.
  static bool verifyTimestampInRange(
    DateTime txnTime,
    DateTime smsTime, {
    Duration maxPastDrift = const Duration(days: 3),
    Duration maxFutureDrift = const Duration(hours: 24),
  }) {
    final earliest = smsTime.subtract(maxPastDrift);
    final latest = smsTime.add(maxFutureDrift);
    return !txnTime.isBefore(earliest) && !txnTime.isAfter(latest);
  }

  /// Validates and normalizes an [ExtractionResult] against [sms].
  static ExtractionResult validateAgainstSms(
    ExtractionResult raw,
    SmsMessage sms, {
    Duration maxPastDrift = const Duration(days: 3),
    Duration maxFutureDrift = const Duration(hours: 24),
  }) {
    if (!raw.isTransaction ||
        raw.kind == TransactionKind.notTxn ||
        raw.kind == TransactionKind.balanceInfo ||
        raw.kind == TransactionKind.upcoming) {
      return raw.copyWith(isValid: true);
    }

    final amountPaise = raw.amountPaise;
    if (amountPaise == null || amountPaise <= 0) {
      return raw.copyWith(
        isValid: false,
        rejectionReason: 'missing_or_non_positive_amount',
      );
    }

    if (!verifyAmountInSmsText(amountPaise, sms.body)) {
      return raw.copyWith(
        isValid: false,
        rejectionReason: 'amount_not_found_in_sms',
      );
    }

    final effectiveTxnTime = raw.txnTime ?? sms.timestamp;
    if (!verifyTimestampInRange(
      effectiveTxnTime,
      sms.timestamp,
      maxPastDrift: maxPastDrift,
      maxFutureDrift: maxFutureDrift,
    )) {
      return raw.copyWith(
        isValid: false,
        rejectionReason: 'timestamp_out_of_range',
      );
    }

    final isCcBill =
        raw.isCreditCardBillPayment || isCreditCardBillPayment(sms.body);
    final effectiveDirection = isCcBill
        ? TransactionDirection.transfer
        : (raw.kind == TransactionKind.failed
            ? TransactionDirection.none
            : raw.direction);

    return raw.copyWith(
      txnTime: effectiveTxnTime,
      direction: effectiveDirection,
      isCreditCardBillPayment: isCcBill,
      isValid: true,
    );
  }
}

/// Offline deterministic extraction engine for demo mode, tests, and local fallback.
class CannedExtractionEngine implements ExtractionEngine {
  const CannedExtractionEngine();

  @override
  AiEngineType get engineType => AiEngineType.demo;

  static final RegExp _amountRegex = RegExp(
    r'(?:(?:₹|INR|Rs\.?)\s*(\d[\d,]*(?:\.\d{1,2})?)|(\d[\d,]*(?:\.\d{1,2})?)\s*(?:INR|Rs\.?))',
    caseSensitive: false,
  );

  static final RegExp _balanceRegex = RegExp(
    r'(?:avl\.?\s*bal(?:ance)?|available\s+bal(?:ance)?)\s*(?:is|:)?\s*(?:₹|INR|Rs\.?)?\s*(\d[\d,]*(?:\.\d{1,2})?)',
    caseSensitive: false,
  );

  static final RegExp _accountLast4Regex = RegExp(
    r'(?:a/c(?:\s*no\.?)?|acct|account|card(?:\s*no\.?)?)\s*(?:xx|x|\*){0,4}(\d{4})\b|\b(?:xx|x)(\d{4})\b',
    caseSensitive: false,
  );

  static final RegExp _refIdRegex = RegExp(
    r'(?:upi\s*(?:ref(?:\s*no\.?)?|transaction\s*id)|upi|neft\s*ref|imps\s*ref|ref(?:\s*no\.?)?|rrn|utr)\s*[:#\-]?\s*([A-Za-z0-9]{6,22})\b',
    caseSensitive: false,
  );

  @override
  Future<ExtractionResult> extractSingle(
    SmsMessage sms, {
    AppSettings? settings,
  }) async {
    return _extractSync(sms);
  }

  @override
  Future<List<ExtractionResult>> extractBatch(
    List<SmsMessage> batch, {
    AppSettings? settings,
  }) async {
    return batch.map(_extractSync).toList(growable: false);
  }

  ExtractionResult _extractSync(SmsMessage sms) {
    final body = sms.body;
    final lower = body.toLowerCase();

    final amountPaise = _extractPrimaryAmountPaise(body);
    if (amountPaise == null) {
      return ExtractionResult(
        smsId: sms.id,
        isTransaction: false,
        kind: TransactionKind.notTxn,
        direction: TransactionDirection.none,
        txnTime: sms.timestamp,
        confidence: 0.9,
        isValid: true,
      );
    }

    final isCcBillPayment = ExtractionValidator.isCreditCardBillPayment(body);
    final isFailed = RegExp(
      r'\b(?:failed|declined|unsuccessful|no\s+amount\s+debited|timed?\s*out)\b',
      caseSensitive: false,
    ).hasMatch(body);
    final isUpcoming = RegExp(
      r'\b(?:is\s+due\s+on|payment\s+due|bill\s+(?:of|is)\s+due|before\s+due\s+date)\b',
      caseSensitive: false,
    ).hasMatch(body) &&
        !RegExp(r'\b(?:debited|spent|paid|received)\b', caseSensitive: false)
            .hasMatch(body);
    final isRefund = RegExp(
      r'\b(?:refunded|refund)\b',
      caseSensitive: false,
    ).hasMatch(body);
    final isReversal = RegExp(
      r'\b(?:reversed|reversal)\b',
      caseSensitive: false,
    ).hasMatch(body);
    final isDebit = RegExp(
      r'\b(?:debited|spent|paid|withdrawn|deducted|charged|purchase)\b',
      caseSensitive: false,
    ).hasMatch(body);
    final isCredit = RegExp(
      r'\b(?:credited|received|deposited)\b',
      caseSensitive: false,
    ).hasMatch(body);

    late final TransactionKind kind;
    late final TransactionDirection direction;
    if (isUpcoming) {
      kind = TransactionKind.upcoming;
      direction = TransactionDirection.none;
    } else if (isFailed) {
      kind = TransactionKind.failed;
      direction = TransactionDirection.none;
    } else if (isRefund) {
      kind = TransactionKind.refund;
      direction = TransactionDirection.credit;
    } else if (isReversal) {
      kind = TransactionKind.reversal;
      direction = TransactionDirection.credit;
    } else if (isCcBillPayment) {
      kind = TransactionKind.debit;
      direction = TransactionDirection.transfer;
    } else if (isDebit) {
      kind = TransactionKind.debit;
      direction = TransactionDirection.debit;
    } else if (isCredit) {
      kind = TransactionKind.credit;
      direction = TransactionDirection.credit;
    } else if (lower.contains('avl bal') || lower.contains('available bal')) {
      kind = TransactionKind.balanceInfo;
      direction = TransactionDirection.none;
    } else {
      kind = TransactionKind.notTxn;
      direction = TransactionDirection.none;
    }

    final instrument = _detectInstrument(body, sms.address);
    final accountLast4 = _extractAccountLast4(body);
    final bankName = _detectBankName(sms.address, body);
    final refId = _extractRefId(body);
    final balanceAfterPaise = _extractBalanceAfterPaise(body);
    final party = _extractParty(
      body: body,
      kind: kind,
      direction: direction,
      isCcBillPayment: isCcBillPayment,
      bankName: bankName,
    );

    final isTxn = kind != TransactionKind.notTxn &&
        kind != TransactionKind.balanceInfo &&
        kind != TransactionKind.upcoming;

    final raw = ExtractionResult(
      smsId: sms.id,
      isTransaction: isTxn,
      kind: kind,
      direction: direction,
      amountPaise: amountPaise,
      instrument: instrument,
      accountLast4: accountLast4,
      bankName: bankName,
      merchantRaw: party.merchantRaw,
      counterparty: party.counterparty,
      refId: refId,
      txnTime: sms.timestamp,
      balanceAfterPaise: balanceAfterPaise,
      isCreditCardBillPayment: isCcBillPayment,
      confidence: 0.94,
    );

    return ExtractionValidator.validateAgainstSms(raw, sms);
  }

  int? _extractPrimaryAmountPaise(String body) {
    final match = _amountRegex.firstMatch(body);
    if (match == null) return null;
    final token = match.group(1) ?? match.group(2);
    if (token == null) return null;
    return MoneyFormat.parseRupeesToPaise(token);
  }

  int? _extractBalanceAfterPaise(String body) {
    final match = _balanceRegex.firstMatch(body);
    if (match == null) return null;
    return MoneyFormat.parseRupeesToPaise(match.group(1)!);
  }

  String? _extractAccountLast4(String body) {
    final match = _accountLast4Regex.firstMatch(body);
    if (match == null) return null;
    return match.group(1) ?? match.group(2);
  }

  String? _extractRefId(String body) {
    for (final m in _refIdRegex.allMatches(body)) {
      final candidate = m.group(1)!.trim();
      if (candidate.toUpperCase() == 'NO' || candidate.toUpperCase() == 'ID') {
        continue;
      }
      if (RegExp(r'\d').hasMatch(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  Instrument _detectInstrument(String body, String address) {
    final lower = '${address.toLowerCase()} ${body.toLowerCase()}';
    if (lower.contains('atm') || lower.contains('withdrawn from')) {
      return Instrument.atm;
    }
    if (lower.contains('credit card') ||
        lower.contains('debit card') ||
        RegExp(r'\bcard\b').hasMatch(lower)) {
      return Instrument.card;
    }
    if (lower.contains('upi') ||
        lower.contains('vpa') ||
        lower.contains('phonepe') ||
        lower.contains('google pay') ||
        lower.contains('gpay') ||
        lower.contains('paytm') ||
        body.contains('@')) {
      return Instrument.upi;
    }
    if (lower.contains('netbanking') ||
        lower.contains('neft') ||
        lower.contains('imps') ||
        lower.contains('rtgs')) {
      return Instrument.netbanking;
    }
    if (lower.contains('wallet') || lower.contains('amazon pay')) {
      return Instrument.wallet;
    }
    return Instrument.unknown;
  }

  String? _detectBankName(String address, String body) {
    final combined = '$address $body'.toLowerCase();
    if (combined.contains('hdfc')) return 'HDFC Bank';
    if (combined.contains('icici')) return 'ICICI Bank';
    if (combined.contains('sbi')) return 'SBI';
    if (combined.contains('axis')) return 'Axis Bank';
    if (combined.contains('kotak')) return 'Kotak Bank';
    if (combined.contains('yes bank') || combined.contains('yesbnk')) {
      return 'Yes Bank';
    }
    if (combined.contains('idfc')) return 'IDFC FIRST Bank';
    if (combined.contains('indus')) return 'IndusInd Bank';
    if (combined.contains('federal')) return 'Federal Bank';
    if (combined.contains('rbl')) return 'RBL Bank';
    if (combined.contains('amex')) return 'American Express';
    return null;
  }

  ({String? merchantRaw, String? counterparty}) _extractParty({
    required String body,
    required TransactionKind kind,
    required TransactionDirection direction,
    required bool isCcBillPayment,
    required String? bankName,
  }) {
    if (isCcBillPayment) {
      final ccMatch = RegExp(
        r'towards\s+(?:your\s+)?((?:[A-Za-z]+\s+){0,3}Credit\s+Card(?:\s+(?:no\.?\s*)?XX?\d{4})?)',
        caseSensitive: false,
      ).firstMatch(body);
      final label = ccMatch?.group(1)?.trim() ??
          (bankName != null ? '$bankName Credit Card' : 'Credit Card Bill');
      return (merchantRaw: label, counterparty: label);
    }

    // ICICI style: "; ZOMATO ONLINE credited."
    final iciciMatch = RegExp(
      r';\s*([A-Za-z0-9 &*._\-]{2,45}?)\s+credited\b',
      caseSensitive: false,
    ).firstMatch(body);
    if (iciciMatch != null) {
      final raw = iciciMatch.group(1)!.trim();
      return (merchantRaw: raw, counterparty: raw);
    }

    // UPI VPA style: "to VPA swiggy@icici" or "from 9845098450@okaxis"
    final vpaMatch = RegExp(
      r'\b(?:to|from)\s+(?:VPA\s+)?([A-Za-z0-9._*+\-]+@[A-Za-z0-9]+)',
      caseSensitive: false,
    ).firstMatch(body);
    if (vpaMatch != null) {
      final vpa = vpaMatch.group(1)!.trim();
      final isPhoneVpa =
          RegExp(r'^(?:\+?91)?[0-9Xx*]{8,12}@').hasMatch(vpa);
      return (
        merchantRaw: isPhoneVpa ? null : vpa,
        counterparty: vpa,
      );
    }

    // "at MERCHANT on ..." or "at ATM ..."
    final atMatch = RegExp(
      r'\bat\s+([A-Za-z0-9 &*._\-]{2,45}?)(?=\s+(?:on|via|for|failed|ref|avl|call|upi)\b|[.,;\n]|$)',
      caseSensitive: false,
    ).firstMatch(body);
    if (atMatch != null) {
      final raw = atMatch.group(1)!.trim();
      return (merchantRaw: raw, counterparty: raw);
    }

    // "towards MERCHANT on ..."
    final towardsMatch = RegExp(
      r'\btowards\s+([A-Za-z0-9 &*._\-]{2,45}?)(?=\s+(?:on|via|for|ref|avl|call|upi)\b|[.,;\n]|$)',
      caseSensitive: false,
    ).firstMatch(body);
    if (towardsMatch != null) {
      final raw = towardsMatch.group(1)!.trim();
      return (merchantRaw: raw, counterparty: raw);
    }

    // "Paid ₹X to MERCHANT via ..." / "transfer to MERCHANT" / "debited ... to MERCHANT"
    final toMatch = RegExp(
      r'\b(?:paid\s+.{1,40}?\s+to|transfer\s+to|to)\s+([A-Za-z0-9 &*._\-]{2,45}?)(?=\s+(?:via|on|for|using|from|ref|upi|avl)\b|[.,;\n]|$)',
      caseSensitive: false,
    ).firstMatch(body);
    if (toMatch != null && direction != TransactionDirection.credit) {
      final raw = toMatch.group(1)!.trim();
      if (!RegExp(r'^(?:your|a/c|acct|account)\b', caseSensitive: false)
          .hasMatch(raw)) {
        return (merchantRaw: raw, counterparty: raw);
      }
    }

    // Credits / refunds: "from MERCHANT on ..."
    final fromMatch = RegExp(
      r'\bfrom\s+([A-Za-z0-9 &*._\-]{2,45}?)(?=\s+(?:on|via|for|neft|imps|rtgs|ref|upi|avl)\b|[.,;\n]|$)',
      caseSensitive: false,
    ).firstMatch(body);
    if (fromMatch != null) {
      final raw = fromMatch.group(1)!.trim();
      if (!RegExp(r'^(?:your|a/c|acct|account)\b', caseSensitive: false)
          .hasMatch(raw)) {
        return (merchantRaw: raw, counterparty: raw);
      }
    }

    // SBI style: "for Namma Metro Card Recharge"
    final forMatch = RegExp(
      r'\bfor\s+([A-Za-z0-9 &*._\-]{2,45}?)(?=\s+(?:on|via|ref|avl)\b|[.,;\n]|$)',
      caseSensitive: false,
    ).firstMatch(body);
    if (forMatch != null) {
      final raw = forMatch.group(1)!.trim();
      return (merchantRaw: raw, counterparty: raw);
    }

    return (merchantRaw: null, counterparty: null);
  }
}

/// Cloudflare Workers AI REST extraction engine with mandatory PII masking,
/// strict JSON schema validation, amount verification against source SMS text,
/// timestamp drift verification, and credit-card bill payment transfer tagging.
class CloudflareWorkersAiEngine implements ExtractionEngine {
  CloudflareWorkersAiEngine({
    http.Client? httpClient,
    PiiMasker? piiMasker,
    this.accountId,
    this.apiToken,
    this.model = '@cf/meta/llama-3.1-8b-instruct',
    this.maxPastDrift = const Duration(days: 3),
    this.maxFutureDrift = const Duration(hours: 24),
    this.maxTokens = defaultMaxTokens,
  })  : _httpClient = httpClient ?? http.Client(),
        _piiMasker = piiMasker ?? PiiMasker();

  final http.Client _httpClient;
  final PiiMasker _piiMasker;
  final String? accountId;
  final String? apiToken;
  final String model;
  final Duration maxPastDrift;
  final Duration maxFutureDrift;

  /// Output budget per call. ~17 fields per SMS is ~150-200 tokens, so 4096
  /// covers a batch of 8 with room to spare.
  final int maxTokens;
  static const int defaultMaxTokens = 4096;

  /// Maps a non-2xx Workers AI response to the right exception.
  /// 429 / "neurons" / daily-allocation errors = quota (wait for 00:00 UTC);
  /// 5xx and 408 = transient; anything else = a real failure.
  ///
  /// Not verified against a live quota error: Cloudflare's docs say the free
  /// tier is 10,000 neurons/day; the exact error body is matched loosely.
  static ExtractionException classifyHttpError(
    int statusCode,
    String body,
    DateTime nowUtc,
  ) {
    final lower = body.toLowerCase();
    final looksLikeQuota = statusCode == 429 ||
        lower.contains('neuron') ||
        lower.contains('daily free allocation') ||
        lower.contains('rate limit') ||
        lower.contains('quota');
    if (looksLikeQuota) {
      return ExtractionRetryLaterException(
        'Cloudflare Workers AI limit reached (HTTP $statusCode)',
        reason: RetryLaterReason.quota,
        retryAfter: ExtractionRetryLaterException.nextQuotaReset(nowUtc),
        statusCode: statusCode,
      );
    }
    if (statusCode >= 500 || statusCode == 408) {
      return ExtractionRetryLaterException(
        'Cloudflare Workers AI temporarily unavailable (HTTP $statusCode)',
        reason: RetryLaterReason.transient,
        statusCode: statusCode,
      );
    }
    return ExtractionException(
      'Cloudflare Workers AI returned HTTP $statusCode: $body',
      statusCode: statusCode,
    );
  }

  @override
  AiEngineType get engineType => AiEngineType.cloudflareWorkersAi;

  @override
  Future<ExtractionResult> extractSingle(
    SmsMessage sms, {
    AppSettings? settings,
  }) async {
    final results = await extractBatch(<SmsMessage>[sms], settings: settings);
    return results.first;
  }

  @override
  Future<List<ExtractionResult>> extractBatch(
    List<SmsMessage> batch, {
    AppSettings? settings,
  }) async {
    if (batch.isEmpty) return const <ExtractionResult>[];

    final effectiveAccountId =
        (settings?.cloudflareAccountId?.trim().isNotEmpty ?? false)
            ? settings!.cloudflareAccountId!.trim()
            : accountId?.trim();
    final effectiveApiToken =
        (settings?.cloudflareApiToken?.trim().isNotEmpty ?? false)
            ? settings!.cloudflareApiToken!.trim()
            : apiToken?.trim();
    final effectiveModel =
        (settings?.cloudflareModel.trim().isNotEmpty ?? false)
            ? settings!.cloudflareModel.trim()
            : model;

    if (effectiveAccountId == null ||
        effectiveAccountId.isEmpty ||
        effectiveApiToken == null ||
        effectiveApiToken.isEmpty) {
      throw const ExtractionRetryLaterException(
        'Cloudflare Workers AI credentials are not configured.',
        reason: RetryLaterReason.notConfigured,
      );
    }

    // Mask PII locally before sending ANY SMS payload to Cloudflare,
    // including personal phone numbers in the sender field (e.g. manual overrides).
    final textsToMask = <String>[
      for (final sms in batch) sms.body,
      for (final sms in batch)
        if (SmsFilter.isPersonalPhoneNumber(sms.address)) sms.address,
    ];
    final maskedBatch = _piiMasker.maskBatch(textsToMask);
    final combinedMapping = Map<String, String>.from(maskedBatch.tokenToOriginal);

    final maskedSenders = <int, String>{};
    var senderMaskIndex = batch.length;
    var fallbackSeq = 0;
    for (var i = 0; i < batch.length; i++) {
      final rawSender = batch[i].address;
      if (SmsFilter.isPersonalPhoneNumber(rawSender)) {
        var maskedSender = maskedBatch.maskedTexts[senderMaskIndex++];
        if (maskedSender == rawSender) {
          // Non-Indian personal number fallback: guarantee raw digits never leave device.
          fallbackSeq++;
          final token = 'PHONE_SENDER_$fallbackSeq';
          combinedMapping[token] = rawSender;
          maskedSender = token;
        }
        maskedSenders[i] = maskedSender;
      } else {
        maskedSenders[i] = rawSender;
      }
    }

    final payloadItems = <Map<String, Object?>>[
      for (var i = 0; i < batch.length; i++)
        <String, Object?>{
          'sms_id': batch[i].id,
          'sender': maskedSenders[i]!,
          'sms_time_iso': batch[i].timestamp.toUtc().toIso8601String(),
          'body': maskedBatch.maskedTexts[i],
        },
    ];

    final uri = Uri.parse(
      'https://api.cloudflare.com/client/v4/accounts/$effectiveAccountId/ai/run/$effectiveModel',
    );

    final requestBody = jsonEncode(<String, Object?>{
      'messages': <Map<String, String>>[
        <String, String>{
          'role': 'system',
          'content': _systemPrompt,
        },
        <String, String>{
          'role': 'user',
          'content': jsonEncode(<String, Object?>{'messages': payloadItems}),
        },
      ],
      'temperature': 0.0,
      'max_tokens': maxTokens,
    });

    final http.Response response;
    try {
      response = await _httpClient.post(
        uri,
        headers: <String, String>{
          'Authorization': 'Bearer $effectiveApiToken',
          'Content-Type': 'application/json',
        },
        body: requestBody,
      );
    } catch (e) {
      throw ExtractionRetryLaterException(
        'Network request to Cloudflare AI failed: $e',
        reason: RetryLaterReason.transient,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw classifyHttpError(
        response.statusCode,
        response.body,
        DateTime.now().toUtc(),
      );
    }

    final decodedItems = _decodeResponseItems(response.body);
    final bySmsId = <int, Map<String, dynamic>>{};
    for (final item in decodedItems) {
      final smsId = _parseInt(item['sms_id']);
      if (smsId != null) {
        bySmsId[smsId] = item;
      }
    }

    final out = <ExtractionResult>[];
    for (final sms in batch) {
      final jsonItem = bySmsId[sms.id];
      if (jsonItem == null) {
        out.add(
          ExtractionResult(
            smsId: sms.id,
            isTransaction: false,
            kind: TransactionKind.notTxn,
            direction: TransactionDirection.none,
            txnTime: sms.timestamp,
            isValid: false,
            rejectionReason: 'missing_item_in_ai_response',
          ),
        );
        continue;
      }

      final parsed = _parseAndValidateItem(
        jsonItem,
        sms,
        combinedMapping,
      );
      out.add(parsed);
    }
    return out;
  }

  List<Map<String, dynamic>> _decodeResponseItems(String responseBody) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(responseBody);
    } catch (e) {
      throw ExtractionException('Invalid JSON from Cloudflare AI: $e');
    }

    dynamic payload = decoded;
    if (decoded is Map<String, dynamic>) {
      if (decoded['success'] == false) {
        throw ExtractionException(
          'Cloudflare Workers AI reported failure: ${decoded['errors']}',
        );
      }
      if (decoded.containsKey('result')) {
        final result = decoded['result'];
        if (result is Map<String, dynamic> && result.containsKey('response')) {
          payload = result['response'];
        } else {
          payload = result;
        }
      }
    }

    if (payload is String) {
      final cleaned = _stripMarkdownFences(payload);
      try {
        payload = jsonDecode(cleaned);
      } catch (e) {
        final t = cleaned.trimLeft();
        if (t.startsWith('{') || t.startsWith('[')) {
          // Started as JSON but never closed: the model ran out of tokens.
          throw ExtractionTruncatedException(
            'AI JSON was cut off (likely max_tokens): $e',
          );
        }
        throw ExtractionException('AI model returned non-JSON text: $e');
      }
    }

    if (payload is Map<String, dynamic>) {
      if (payload['items'] is List) {
        return _asMapList(payload['items'] as List<dynamic>);
      }
      if (payload['transactions'] is List) {
        return _asMapList(payload['transactions'] as List<dynamic>);
      }
      return <Map<String, dynamic>>[payload];
    }

    if (payload is List) {
      return _asMapList(payload);
    }

    throw const ExtractionException(
      'Unexpected Cloudflare Workers AI JSON response structure.',
    );
  }

  static List<Map<String, dynamic>> _asMapList(List<dynamic> list) {
    return list
        .whereType<Map<dynamic, dynamic>>()
        .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
        .toList(growable: false);
  }

  static String _stripMarkdownFences(String raw) {
    var trimmed = raw.trim();
    if (trimmed.startsWith('```')) {
      final firstNewline = trimmed.indexOf('\n');
      if (firstNewline != -1) {
        trimmed = trimmed.substring(firstNewline + 1);
      }
      if (trimmed.endsWith('```')) {
        trimmed = trimmed.substring(0, trimmed.length - 3);
      }
    }
    return trimmed.trim();
  }

  ExtractionResult _parseAndValidateItem(
    Map<String, dynamic> item,
    SmsMessage sms,
    Map<String, String> piiMapping,
  ) {
    final isTxnRaw = item['is_transaction'];
    if (isTxnRaw is! bool) {
      return ExtractionResult(
        smsId: sms.id,
        isTransaction: false,
        kind: TransactionKind.notTxn,
        direction: TransactionDirection.none,
        txnTime: sms.timestamp,
        rawJson: jsonEncode(item),
        isValid: false,
        rejectionReason: 'invalid_schema_missing_is_transaction',
      );
    }

    final kind = _parseKind(item['kind']?.toString());
    var direction = _parseDirection(item['direction']?.toString());
    if (kind == null || direction == null) {
      return ExtractionResult(
        smsId: sms.id,
        isTransaction: false,
        kind: TransactionKind.notTxn,
        direction: TransactionDirection.none,
        txnTime: sms.timestamp,
        rawJson: jsonEncode(item),
        isValid: false,
        rejectionReason: 'invalid_schema_enum',
      );
    }

    final isCcBill = (item['is_credit_card_bill_payment'] == true) ||
        ExtractionValidator.isCreditCardBillPayment(sms.body);
    if (isCcBill) {
      direction = TransactionDirection.transfer;
    }

    // The model returns rupees as a string ("250.50"); code does the x100.
    // Small models get the paise conversion wrong, so rupees win when present.
    final amountPaise = _parseRupeesFirst(
      item['amount_rupees'] ?? item['amount'],
      item['amount_paise'] ?? item['amountPaise'],
    );
    final balanceAfterPaise = _parseRupeesFirst(
      item['balance_after_rupees'],
      item['balance_after_paise'] ?? item['balanceAfterPaise'],
    );

    final txnTimeRaw = item['txn_time_iso'] ?? item['txn_time'] ?? item['txnTime'];
    DateTime? parsedTxnTime;
    if (txnTimeRaw != null && txnTimeRaw.toString().trim().isNotEmpty) {
      parsedTxnTime = DateTime.tryParse(txnTimeRaw.toString().trim());
      if (parsedTxnTime == null) {
        return ExtractionResult(
          smsId: sms.id,
          isTransaction: false,
          kind: TransactionKind.notTxn,
          direction: TransactionDirection.none,
          txnTime: sms.timestamp,
          rawJson: jsonEncode(item),
          isValid: false,
          rejectionReason: 'invalid_timestamp_format',
        );
      }
    }

    final merchantRaw = _unmaskNullable(item['merchant_raw']?.toString(), piiMapping);
    final merchantNorm =
        _unmaskNullable(item['merchant_normalized']?.toString(), piiMapping);
    final counterparty =
        _unmaskNullable(item['counterparty']?.toString(), piiMapping);
    final confidence = _parseConfidence(item['confidence']);

    final draft = ExtractionResult(
      smsId: sms.id,
      isTransaction: isTxnRaw,
      kind: kind,
      direction: direction,
      amountPaise: amountPaise,
      currency: (item['currency']?.toString().trim().isNotEmpty ?? false)
          ? item['currency'].toString().trim().toUpperCase()
          : 'INR',
      instrument: _parseInstrument(item['instrument']?.toString()),
      accountLast4: _nullableString(item['account_last4']?.toString()),
      bankName: _nullableString(item['bank_name']?.toString()),
      merchantRaw: merchantRaw,
      merchantNormalized: merchantNorm,
      counterparty: counterparty,
      categoryHint: _nullableString(item['category_hint']?.toString()),
      refId: _nullableString(item['ref_id']?.toString()),
      txnTime: parsedTxnTime ?? sms.timestamp,
      balanceAfterPaise: balanceAfterPaise,
      isCreditCardBillPayment: isCcBill,
      confidence: confidence,
      rawJson: jsonEncode(item),
    );

    return ExtractionValidator.validateAgainstSms(
      draft,
      sms,
      maxPastDrift: maxPastDrift,
      maxFutureDrift: maxFutureDrift,
    );
  }

  static String? _unmaskNullable(String? value, Map<String, String> mapping) {
    final trimmed = _nullableString(value);
    if (trimmed == null) return null;
    return PiiMasker.unmask(trimmed, mapping);
  }

  static String? _nullableString(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;
    return trimmed;
  }

  static int? _parseInt(dynamic v) {
    if (v is int) return v;
    if (v is num && v == v.roundToDouble()) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  static int? _parseRupeesFirst(dynamic rupees, dynamic paise) {
    if (rupees != null) {
      final parsed = MoneyFormat.parseRupeesToPaise(rupees.toString());
      if (parsed != null) return parsed;
    }
    return _parseMoneyPaise(paise);
  }

  static int? _parseMoneyPaise(dynamic paiseValue, {dynamic fallbackRupees}) {
    if (paiseValue != null) {
      if (paiseValue is int) return paiseValue;
      if (paiseValue is String) {
        final asInt = int.tryParse(paiseValue.trim());
        if (asInt != null) return asInt;
      }
      if (paiseValue is num && paiseValue == paiseValue.roundToDouble()) {
        return paiseValue.toInt();
      }
      // Reject fractional paise floats rather than silently coercing.
      return null;
    }
    if (fallbackRupees != null) {
      return MoneyFormat.parseRupeesToPaise(fallbackRupees.toString());
    }
    return null;
  }

  static double _parseConfidence(dynamic v) {
    if (v is num) return v.toDouble().clamp(0.0, 1.0);
    if (v is String) {
      final parsed = double.tryParse(v.trim());
      if (parsed != null) return parsed.clamp(0.0, 1.0);
    }
    return 0.85;
  }

  static TransactionKind? _parseKind(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'debit':
        return TransactionKind.debit;
      case 'credit':
        return TransactionKind.credit;
      case 'refund':
        return TransactionKind.refund;
      case 'reversal':
        return TransactionKind.reversal;
      case 'failed':
        return TransactionKind.failed;
      case 'upcoming':
        return TransactionKind.upcoming;
      case 'balanceinfo':
      case 'balance_info':
        return TransactionKind.balanceInfo;
      case 'nottxn':
      case 'not_txn':
        return TransactionKind.notTxn;
      default:
        return null;
    }
  }

  static TransactionDirection? _parseDirection(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'debit':
        return TransactionDirection.debit;
      case 'credit':
        return TransactionDirection.credit;
      case 'transfer':
        return TransactionDirection.transfer;
      case 'none':
        return TransactionDirection.none;
      default:
        return null;
    }
  }

  static Instrument _parseInstrument(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'upi':
        return Instrument.upi;
      case 'card':
        return Instrument.card;
      case 'netbanking':
        return Instrument.netbanking;
      case 'atm':
        return Instrument.atm;
      case 'wallet':
        return Instrument.wallet;
      default:
        return Instrument.unknown;
    }
  }

  static const String _systemPrompt = '''
You extract Indian financial SMS transactions into strict JSON.
Return ONLY a JSON object {"items": [...]} with one object per input SMS.
Each item MUST contain:
- "sms_id": integer matching input sms_id
- "is_transaction": boolean
- "kind": one of "debit"|"credit"|"refund"|"reversal"|"failed"|"upcoming"|"balance_info"|"not_txn"
- "direction": one of "debit"|"credit"|"transfer"|"none"
- "amount_rupees": the amount exactly as written in the SMS, as a string without commas or currency (e.g. "250.50"), or null if not_txn
- "currency": "INR"
- "instrument": one of "upi"|"card"|"netbanking"|"atm"|"wallet"|"unknown"
- "account_last4": 4-digit string or null
- "bank_name": string or null
- "merchant_raw": string or null
- "merchant_normalized": string or null
- "counterparty": string or null (preserve placeholders like PHONE_1 or PERSON_1 verbatim)
- "category_hint": one of "food"|"travel"|"bills"|"shopping"|"transfers"|"other"
- "ref_id": string or null
- "txn_time_iso": ISO-8601 UTC timestamp string within the SMS date
- "balance_after_rupees": available balance as a string (e.g. "10234.00") or null
- "is_credit_card_bill_payment": boolean (true if paying a credit card bill; tag direction="transfer")
- "confidence": number between 0 and 1
''';
}
