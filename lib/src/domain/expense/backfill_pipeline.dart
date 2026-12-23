import 'dart:async';

import '../entities/expense_entities.dart';
import '../entities/sms_entities.dart';
import '../repositories/expense_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/sms_repository.dart';
import '../sms/sms_filter.dart';
import 'deduper.dart';
import 'extraction_engine.dart';

/// Normalized merchant resolution output.
class NormalizedMerchant {
  const NormalizedMerchant({
    required this.merchantId,
    required this.displayName,
    required this.defaultCategoryId,
    this.isKnown = false,
  });

  final String merchantId;
  final String displayName;
  final String defaultCategoryId;
  final bool isKnown;
}

/// Normalizes messy SMS/POS/VPA merchant strings (e.g. `SWIGGY*BLR`,
/// `swiggy@icici`, `UBER INDIA SYSTEMS`) into clean merchant identities.
class MerchantNormalizer {
  const MerchantNormalizer();

  static const List<Merchant> _builtInMerchants = <Merchant>[
    Merchant(
      id: 'swiggy',
      displayName: 'Swiggy',
      defaultCategoryId: 'food',
      aliases: <String>['swiggy', 'bundl technologies', 'instamart'],
    ),
    Merchant(
      id: 'zomato',
      displayName: 'Zomato',
      defaultCategoryId: 'food',
      aliases: <String>['zomato', 'zomato online'],
    ),
    Merchant(
      id: 'blue_tokai',
      displayName: 'Blue Tokai Coffee',
      defaultCategoryId: 'food',
      aliases: <String>['blue tokai', 'bluetokai'],
    ),
    Merchant(
      id: 'starbucks',
      displayName: 'Starbucks',
      defaultCategoryId: 'food',
      aliases: <String>['starbucks', 'tata starbucks'],
    ),
    Merchant(
      id: 'dominos',
      displayName: "Domino's",
      defaultCategoryId: 'food',
      aliases: <String>['dominos', 'jubilant foodworks'],
    ),
    Merchant(
      id: 'bigbasket',
      displayName: 'BigBasket',
      defaultCategoryId: 'food',
      aliases: <String>['bigbasket', 'big basket', 'supermarket grocery'],
    ),
    Merchant(
      id: 'blinkit',
      displayName: 'Blinkit',
      defaultCategoryId: 'food',
      aliases: <String>['blinkit', 'grofers'],
    ),
    Merchant(
      id: 'zepto',
      displayName: 'Zepto',
      defaultCategoryId: 'food',
      aliases: <String>['zepto', 'kiranakart'],
    ),
    Merchant(
      id: 'uber',
      displayName: 'Uber',
      defaultCategoryId: 'travel',
      aliases: <String>['uber', 'uber india', 'uber trip'],
    ),
    Merchant(
      id: 'ola',
      displayName: 'Ola',
      defaultCategoryId: 'travel',
      aliases: <String>['ola', 'ani technologies'],
    ),
    Merchant(
      id: 'rapido',
      displayName: 'Rapido',
      defaultCategoryId: 'travel',
      aliases: <String>['rapido', 'roppen'],
    ),
    Merchant(
      id: 'namma_metro',
      displayName: 'Namma Metro',
      defaultCategoryId: 'travel',
      aliases: <String>['namma metro', 'bmrcl'],
    ),
    Merchant(
      id: 'irctc',
      displayName: 'IRCTC',
      defaultCategoryId: 'travel',
      aliases: <String>['irctc'],
    ),
    Merchant(
      id: 'indigo',
      displayName: 'IndiGo',
      defaultCategoryId: 'travel',
      aliases: <String>['indigo', 'interglobe aviation'],
    ),
    Merchant(
      id: 'shell',
      displayName: 'Shell',
      defaultCategoryId: 'travel',
      aliases: <String>['shell petrol', 'shell india'],
    ),
    Merchant(
      id: 'amazon',
      displayName: 'Amazon',
      defaultCategoryId: 'shopping',
      aliases: <String>['amazon', 'amazon pay', 'amazon seller'],
    ),
    Merchant(
      id: 'flipkart',
      displayName: 'Flipkart',
      defaultCategoryId: 'shopping',
      aliases: <String>['flipkart'],
    ),
    Merchant(
      id: 'myntra',
      displayName: 'Myntra',
      defaultCategoryId: 'shopping',
      aliases: <String>['myntra'],
    ),
    Merchant(
      id: 'nykaa',
      displayName: 'Nykaa',
      defaultCategoryId: 'shopping',
      aliases: <String>['nykaa'],
    ),
    Merchant(
      id: 'airtel',
      displayName: 'Airtel',
      defaultCategoryId: 'bills',
      aliases: <String>['airtel', 'bharti airtel'],
    ),
    Merchant(
      id: 'jio',
      displayName: 'Jio',
      defaultCategoryId: 'bills',
      aliases: <String>['jio', 'reliance jio'],
    ),
    Merchant(
      id: 'bescom',
      displayName: 'BESCOM',
      defaultCategoryId: 'bills',
      aliases: <String>['bescom'],
    ),
    Merchant(
      id: 'netflix',
      displayName: 'Netflix',
      defaultCategoryId: 'bills',
      aliases: <String>['netflix'],
    ),
  ];

  /// Normalizes [rawMerchant] against user/stored [knownMerchants] first,
  /// then built-in Indian merchants, and finally cleans unknown POS/VPA labels.
  NormalizedMerchant normalize(
    String? rawMerchant, {
    List<Merchant> knownMerchants = const <Merchant>[],
  }) {
    if (rawMerchant == null || rawMerchant.trim().isEmpty) {
      return const NormalizedMerchant(
        merchantId: 'unknown',
        displayName: 'Unknown',
        defaultCategoryId: 'other',
      );
    }

    final rawTrimmed = rawMerchant.trim();
    final comparable = _simplifyForLookup(rawTrimmed);

    // 1. Check persisted/user-customized merchants first.
    for (final merchant in knownMerchants) {
      if (_matchesMerchant(comparable, rawTrimmed, merchant)) {
        return NormalizedMerchant(
          merchantId: merchant.id,
          displayName: merchant.displayName,
          defaultCategoryId: merchant.defaultCategoryId,
          isKnown: true,
        );
      }
    }

    // 2. Check built-in curated merchant dictionary.
    for (final merchant in _builtInMerchants) {
      if (_matchesMerchant(comparable, rawTrimmed, merchant)) {
        return NormalizedMerchant(
          merchantId: merchant.id,
          displayName: merchant.displayName,
          defaultCategoryId: merchant.defaultCategoryId,
          isKnown: true,
        );
      }
    }

    // 3. Fallback formatting for unrecognized merchant strings.
    final cleanedDisplay = _cleanDisplayName(rawTrimmed);
    final slug = cleanedDisplay
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return NormalizedMerchant(
      merchantId: slug.isEmpty ? 'unknown' : slug,
      displayName: cleanedDisplay.isEmpty ? rawTrimmed : cleanedDisplay,
      defaultCategoryId: 'other',
    );
  }

  static bool _matchesMerchant(
    String comparable,
    String rawTrimmed,
    Merchant merchant,
  ) {
    final lowerRaw = rawTrimmed.toLowerCase();
    final lowerDisplay = merchant.displayName.toLowerCase();
    if (comparable == lowerDisplay ||
        comparable.contains(lowerDisplay) ||
        lowerRaw.startsWith('$lowerDisplay@')) {
      return true;
    }
    for (final alias in merchant.aliases) {
      final lowerAlias = alias.toLowerCase();
      if (comparable == lowerAlias ||
          comparable.contains(lowerAlias) ||
          lowerRaw.startsWith('$lowerAlias@')) {
        return true;
      }
    }
    return false;
  }

  static String _simplifyForLookup(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'@[a-z0-9]+$'), '')
        .replaceAll(RegExp(r'\*+'), ' ')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
  }

  static String _cleanDisplayName(String raw) {
    var s = raw.trim();
    if (s.contains('@')) {
      s = s.split('@').first;
    }
    // Strip common city/branch suffixes after * (e.g. SWIGGY*BLR -> SWIGGY).
    s = s.replaceAll(
      RegExp(
          r'[\*\-_](?:BLR|BENGALURU|MUM|DEL|HYD|CHE|PUN|KOL|GGN|NOIDA|ONLINE|POS|ECOM)\b',
          caseSensitive: false),
      '',
    );
    s = s.replaceAll(RegExp(r'[*_]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.isEmpty) return raw.trim();

    final words = s.split(' ');
    return words.map((w) {
      if (w.isEmpty) return w;
      if (w.length <= 4 && w == w.toUpperCase() && !RegExp(r'\d').hasMatch(w)) {
        // Keep short uppercase acronyms like ATM, HPCL, SBI, HDFC.
        if (const <String>{'ATM', 'HPCL', 'BPCL', 'IOCL', 'SBI', 'HDFC', 'KFC'}
            .contains(w)) {
          return w;
        }
      }
      if (w.length == 1) return w.toUpperCase();
      return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
    }).join(' ');
  }
}

/// Auto-categorizes transactions into canonical category IDs.
class ExpenseCategorizer {
  const ExpenseCategorizer();

  static const Set<String> canonicalIds = <String>{
    'food',
    'travel',
    'bills',
    'shopping',
    'transfers',
    'other',
  };

  String categorize({
    required ExtractionResult extraction,
    required NormalizedMerchant merchant,
    required String smsBody,
    List<ExpenseCategory> categories = StarterCategories.defaults,
  }) {
    if (extraction.isCreditCardBillPayment ||
        extraction.direction == TransactionDirection.transfer) {
      return 'transfers';
    }

    if (merchant.isKnown && _categoryExists(merchant.defaultCategoryId, categories)) {
      return merchant.defaultCategoryId;
    }

    final hint = extraction.categoryHint?.trim().toLowerCase();
    if (hint != null && _categoryExists(hint, categories)) {
      return hint;
    }

    final combined =
        '${extraction.merchantRaw ?? ''} ${merchant.displayName} $smsBody'
            .toLowerCase();

    if (RegExp(r'\b(?:food|restaurant|cafe|coffee|biryani|pizza|burger|dining|grocery|groceries|bakery|swiggy|zomato|blinkit|zepto|bigbasket)\b')
        .hasMatch(combined)) {
      return 'food';
    }
    if (RegExp(r'\b(?:cab|taxi|auto|metro|train|rail|flight|airline|petrol|diesel|fuel|pump|fastag|toll|parking|uber|ola|rapido|irctc)\b')
        .hasMatch(combined)) {
      return 'travel';
    }
    if (RegExp(r'\b(?:bill|billpay|postpaid|prepaid|recharge|broadband|fibernet|electricity|power|water|gas|rent|emi|insurance|netflix|spotify)\b')
        .hasMatch(combined)) {
      return 'bills';
    }
    if (RegExp(r'\b(?:amazon|flipkart|myntra|ajio|nykaa|meesho|mall|mart|electronics|fashion|apparel|retail)\b')
        .hasMatch(combined)) {
      return 'shopping';
    }
    if (extraction.instrument == Instrument.atm ||
        RegExp(r'\b(?:neft|rtgs|imps|self\s+transfer|atm)\b')
            .hasMatch(combined)) {
      return 'transfers';
    }

    return 'other';
  }

  static bool _categoryExists(
    String categoryId,
    List<ExpenseCategory> categories,
  ) {
    return categories.any((c) => c.id == categoryId) ||
        canonicalIds.contains(categoryId);
  }
}

/// Summary returned for live incoming SMS expense extraction.
class LiveSmsExpenseOutcome {
  const LiveSmsExpenseOutcome({
    required this.smsRecord,
    this.transaction,
    this.wasMerged = false,
    this.notificationSummary,
  });

  final MoneySmsRecord smsRecord;
  final MoneyTransaction? transaction;
  final bool wasMerged;
  final String? notificationSummary;
}

/// Resumable, idempotent orchestrator for historical SMS backfill and live
/// incoming SMS expense extraction.
class BackfillPipeline {
  BackfillPipeline({
    required SmsRepository smsRepository,
    required ExpenseRepository expenseRepository,
    required SettingsRepository settingsRepository,
    SmsFilter? smsFilter,
    ExtractionEngine Function(AppSettings settings)? engineResolver,
    Deduper? deduper,
    MerchantNormalizer? merchantNormalizer,
    ExpenseCategorizer? categorizer,
  })  : _smsRepository = smsRepository,
        _expenseRepository = expenseRepository,
        _settingsRepository = settingsRepository,
        _smsFilter = smsFilter ?? const SmsFilter(),
        _engineResolver = engineResolver ?? _defaultEngineResolver,
        _deduper = deduper ?? const Deduper(),
        _merchantNormalizer = merchantNormalizer ?? const MerchantNormalizer(),
        _categorizer = categorizer ?? const ExpenseCategorizer();

  final SmsRepository _smsRepository;
  final ExpenseRepository _expenseRepository;
  final SettingsRepository _settingsRepository;
  final SmsFilter _smsFilter;
  final ExtractionEngine Function(AppSettings settings) _engineResolver;
  final Deduper _deduper;
  final MerchantNormalizer _merchantNormalizer;
  final ExpenseCategorizer _categorizer;

  bool _cancelRequested = false;
  Future<BackfillProgress>? _activeBackfillFuture;

  /// Failed extractions are retried on later runs, up to this many tries.
  /// Quota / network / missing-credential stops never count as a try.
  static const int maxExtractionAttempts = 3;

  /// How far back an incremental scan re-reads before the last watermark,
  /// to catch SMS that landed with slightly older timestamps.
  static const Duration watermarkOverlap = Duration(days: 2);

  static ExtractionEngine _defaultEngineResolver(AppSettings settings) {
    switch (settings.aiEngine) {
      case AiEngineType.cloudflareWorkersAi:
        if (settings.hasCloudflareCredentials) {
          return CloudflareWorkersAiEngine(
            accountId: settings.cloudflareAccountId,
            apiToken: settings.cloudflareApiToken,
            model: settings.cloudflareModel,
          );
        }
        // No silent regex fallback: wait for creds, keep SMS queued.
        return const UnconfiguredExtractionEngine(
          AiEngineType.cloudflareWorkersAi,
          'Add your Cloudflare account ID and API token in Settings to turn on AI extraction.',
        );
      case AiEngineType.onDevice:
        return const UnconfiguredExtractionEngine(
          AiEngineType.onDevice,
          'On-device AI is not built yet. Pick Cloudflare Workers AI in Settings.',
        );
      case AiEngineType.demo:
      case AiEngineType.off:
        return const CannedExtractionEngine();
    }
  }

  /// Requests graceful cancellation after the current batch finishes.
  void cancel() {
    _cancelRequested = true;
  }

  /// Formats a concise user-facing notification summary such as
  /// `"₹250 paid to Swiggy"`.
  static String formatNotificationSummary(MoneyTransaction txn) {
    final amount = MoneyFormat.formatPaise(txn.amountPaise);
    final party = txn.displayParty;
    final hasKnownParty = party != 'Unknown' && party.isNotEmpty;

    switch (txn.kind) {
      case TransactionKind.failed:
        return hasKnownParty
            ? '$amount transaction failed at $party'
            : '$amount transaction failed';
      case TransactionKind.refund:
      case TransactionKind.reversal:
        return hasKnownParty
            ? '$amount refunded from $party'
            : '$amount refunded';
      case TransactionKind.credit:
        return hasKnownParty
            ? '$amount received from $party'
            : '$amount credited';
      case TransactionKind.debit:
        if (txn.direction == TransactionDirection.transfer) {
          return hasKnownParty
              ? '$amount transferred to $party'
              : '$amount transferred';
        }
        if (txn.instrument == Instrument.atm) {
          return hasKnownParty && party != txn.bankName
              ? '$amount withdrawn at $party'
              : '$amount withdrawn at ATM';
        }
        return hasKnownParty ? '$amount paid to $party' : '$amount debited';
      case TransactionKind.upcoming:
        return hasKnownParty
            ? '$amount upcoming bill for $party'
            : '$amount upcoming bill';
      case TransactionKind.balanceInfo:
        return '$amount balance alert';
      case TransactionKind.notTxn:
        return amount;
    }
  }

  /// Processes a single live incoming SMS immediately (batch size = 1).
  Future<LiveSmsExpenseOutcome> processLiveSms(
    SmsMessage sms, {
    bool manuallyIncluded = false,
  }) async {
    final settings = await _settingsRepository.getSettings();
    if (!manuallyIncluded &&
        (!settings.autoExtractIncomingSms ||
            settings.aiEngine == AiEngineType.off)) {
      final now = DateTime.now().toUtc();
      final record = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.filteredOut,
        dropReason: 'ai_extraction_disabled',
        createdAt: now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(record);
      return LiveSmsExpenseOutcome(smsRecord: record);
    }

    final knownSenders = await _expenseRepository.getKnownSenders();
    final knownMerchants = await _expenseRepository.getMerchants();
    final categories = await _expenseRepository.getCategories();

    final filterResult = _smsFilter.evaluateForExpense(
      sms,
      knownSenders: knownSenders.isEmpty ? StarterKnownSenders.defaults : knownSenders,
      manuallyIncluded: manuallyIncluded,
    );

    final now = DateTime.now().toUtc();
    if (!filterResult.shouldExtract) {
      final filteredRecord = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.filteredOut,
        dropReason: filterResult.dropReason,
        manuallyIncluded: manuallyIncluded,
        createdAt: now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(filteredRecord);
      return LiveSmsExpenseOutcome(smsRecord: filteredRecord);
    }

    final engine = _engineResolver(settings);
    final existing = await _expenseRepository.getMoneySmsById(sms.id);
    try {
      final extraction = await engine.extractSingle(sms, settings: settings);
      final outcome = await _persistExtraction(
        sms: sms,
        extraction: extraction,
        manuallyIncluded: manuallyIncluded,
        knownMerchants: knownMerchants,
        categories: categories.isEmpty ? StarterCategories.defaults : categories,
        dedupeWindow: Duration(minutes: settings.dedupeWindowMinutes),
        now: now,
      );
      if (outcome.smsRecord.status == MoneySmsStatus.failed) {
        final counted = outcome.smsRecord.copyWith(
          attemptCount: (existing?.attemptCount ?? 0) + 1,
        );
        await _expenseRepository.saveMoneySms(counted);
        return LiveSmsExpenseOutcome(
          smsRecord: counted,
          transaction: outcome.transaction,
          wasMerged: outcome.wasMerged,
          notificationSummary: outcome.notificationSummary,
        );
      }
      return outcome;
    } on ExtractionRetryLaterException catch (e) {
      // Quota / offline / no creds: queue it. Backfill picks pending rows up
      // on the next run, and it doesn't count as a failed try.
      final queued = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.pending,
        manuallyIncluded: manuallyIncluded,
        errorMessage: e.message,
        attemptCount: existing?.attemptCount ?? 0,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(queued);
      if (e.reason == RetryLaterReason.quota && e.retryAfter != null) {
        final prev = await _expenseRepository.getBackfillProgress();
        await _expenseRepository.saveBackfillProgress(
          prev.copyWith(pausedUntil: e.retryAfter),
        );
      }
      return LiveSmsExpenseOutcome(smsRecord: queued);
    } catch (e) {
      final failedRecord = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.failed,
        manuallyIncluded: manuallyIncluded,
        errorMessage: e.toString(),
        attemptCount: (existing?.attemptCount ?? 0) + 1,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(failedRecord);
      return LiveSmsExpenseOutcome(smsRecord: failedRecord);
    }
  }

  /// Extracts a single SMS into a standalone [MoneyTransaction] for an explicit
  /// user split action WITHOUT running deduplication or merging back into
  /// [parentTransactionId].
  Future<LiveSmsExpenseOutcome> extractStandaloneForSplit(
    SmsMessage sms, {
    required String parentTransactionId,
  }) async {
    final settings = await _settingsRepository.getSettings();
    final knownMerchants = await _expenseRepository.getMerchants();
    final categories = await _expenseRepository.getCategories();
    final existingRecord = await _expenseRepository.getMoneySmsById(sms.id);
    final manuallyIncluded = existingRecord?.manuallyIncluded ?? true;
    final now = DateTime.now().toUtc();

    final engine = _engineResolver(settings);
    final ExtractionResult extraction;
    try {
      extraction = await engine.extractSingle(sms, settings: settings);
    } catch (e) {
      final failedRecord = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.failed,
        manuallyIncluded: manuallyIncluded,
        errorMessage: e.toString(),
        createdAt: existingRecord?.createdAt ?? now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(failedRecord);
      return LiveSmsExpenseOutcome(smsRecord: failedRecord);
    }

    if (!extraction.isValid) {
      final failedRecord = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.failed,
        manuallyIncluded: manuallyIncluded,
        errorMessage: extraction.rejectionReason ?? 'validation_failed',
        createdAt: existingRecord?.createdAt ?? now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(failedRecord);
      return LiveSmsExpenseOutcome(smsRecord: failedRecord);
    }

    if (!extraction.isTransaction ||
        extraction.kind == TransactionKind.notTxn ||
        extraction.kind == TransactionKind.balanceInfo ||
        extraction.kind == TransactionKind.upcoming ||
        extraction.amountPaise == null ||
        extraction.amountPaise! <= 0) {
      final filteredRecord = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.filteredOut,
        dropReason: 'ai_${extraction.kind.name}',
        manuallyIncluded: manuallyIncluded,
        createdAt: existingRecord?.createdAt ?? now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(filteredRecord);
      return LiveSmsExpenseOutcome(smsRecord: filteredRecord);
    }

    var standaloneId = 'txn_sms_${sms.id}';
    if (standaloneId == parentTransactionId ||
        await _expenseRepository.getTransactionById(standaloneId) != null) {
      standaloneId = '${parentTransactionId}_split_${sms.id}';
      if (await _expenseRepository.getTransactionById(standaloneId) != null) {
        standaloneId =
            '${parentTransactionId}_split_${sms.id}_${now.microsecondsSinceEpoch}';
      }
    }

    final candidateTxn = _buildTransactionFromExtraction(
      transactionId: standaloneId,
      sms: sms,
      extraction: extraction,
      knownMerchants: knownMerchants,
      categories: categories.isEmpty ? StarterCategories.defaults : categories,
      now: now,
    );

    final savedTxn = await _expenseRepository.saveTransaction(candidateTxn);
    final record = MoneySmsRecord(
      smsId: sms.id,
      threadId: sms.threadId,
      sender: sms.address,
      body: sms.body,
      smsTime: sms.timestamp,
      status: MoneySmsStatus.extracted,
      manuallyIncluded: manuallyIncluded,
      extractedTransactionId: savedTxn.id,
      createdAt: existingRecord?.createdAt ?? now,
      updatedAt: now,
    );
    await _expenseRepository.saveMoneySms(record);

    return LiveSmsExpenseOutcome(
      smsRecord: record,
      transaction: savedTxn,
      wasMerged: false,
      notificationSummary: formatNotificationSummary(savedTxn),
    );
  }

  /// Marks an SMS as manually included (`"Missed one? Add it"`) and extracts it.
  ///
  /// For non-personal sender headers not already matched by an enabled
  /// [KnownSender], persists a user-added [KnownSender] so future messages from
  /// the same sender are automatically included.
  Future<LiveSmsExpenseOutcome> addMissedSms(SmsMessage sms) async {
    await _expenseRepository.markSmsManuallyIncluded(sms.id);
    if (!SmsFilter.isPersonalPhoneNumber(sms.address)) {
      final existingSenders = await _expenseRepository.getKnownSenders();
      final matched = _smsFilter.matchKnownSender(
        sms.address,
        knownSenders: existingSenders,
      );
      if (matched == null) {
        final brand = SmsFilter.extractSenderBrand(sms.address);
        if (brand.isNotEmpty) {
          final slug = brand
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
              .replaceAll(RegExp(r'^_+|_+$'), '');
          final displayBrand =
              (sms.contactName != null && sms.contactName!.trim().isNotEmpty)
                  ? sms.contactName!.trim()
                  : brand;
          await _expenseRepository.saveKnownSender(
            KnownSender(
              id: 'user_${slug.isEmpty ? brand.toLowerCase() : slug}',
              senderPattern: brand,
              bankOrBrandName: displayBrand,
              isEnabled: true,
              isUserAdded: true,
            ),
          );
        }
      }
    }
    return processLiveSms(sms, manuallyIncluded: true);
  }

  /// Runs or resumes historical SMS backfill using batches of 10–20 SMS.
  ///
  /// Concurrent calls coalesce onto the active backfill run instead of
  /// launching overlapping scans. Idempotent across repeated calls:
  /// already-extracted SMS and non-overridden filtered-out SMS are skipped
  /// unless [forceReprocess] is `true`.
  Future<BackfillProgress> runBackfill({
    BackfillDepth? depthOverride,
    bool forceReprocess = false,
    void Function(BackfillProgress progress)? onProgress,
  }) {
    final inFlight = _activeBackfillFuture;
    if (inFlight != null) {
      return inFlight.then((progress) {
        onProgress?.call(progress);
        return progress;
      });
    }

    final future = _runBackfillInternal(
      depthOverride: depthOverride,
      forceReprocess: forceReprocess,
      onProgress: onProgress,
    );
    _activeBackfillFuture = future;
    return future.whenComplete(() {
      if (identical(_activeBackfillFuture, future)) {
        _activeBackfillFuture = null;
      }
    });
  }

  Future<BackfillProgress> _runBackfillInternal({
    BackfillDepth? depthOverride,
    bool forceReprocess = false,
    void Function(BackfillProgress progress)? onProgress,
  }) async {
    _cancelRequested = false;

    final settings = await _settingsRepository.getSettings();
    if (settings.aiEngine == AiEngineType.off) {
      final existing = await _expenseRepository.getBackfillProgress();
      return existing.copyWith(
        isRunning: false,
        currentBatchInfo: 'AI extraction is turned off',
      );
    }

    final previousProgress = await _expenseRepository.getBackfillProgress();
    final nowUtc = DateTime.now().toUtc();
    final pausedUntil = previousProgress.pausedUntil;
    if (!forceReprocess &&
        pausedUntil != null &&
        nowUtc.isBefore(pausedUntil.toUtc())) {
      // Daily AI quota is used up. Don't burn calls that will just 429.
      final waiting = previousProgress.copyWith(
        isRunning: false,
        currentBatchInfo: _quotaPausedLabel(pausedUntil),
      );
      onProgress?.call(waiting);
      return waiting;
    }

    final effectiveDepth = depthOverride ?? settings.backfillDepth;
    final batchSize = settings.backfillBatchSize.clamp(
      AppSettings.minBackfillBatchSize,
      AppSettings.maxBackfillBatchSize,
    );
    final dedupeWindow = Duration(minutes: settings.dedupeWindowMinutes);
    final depthSince = effectiveDepth == BackfillDepth.last12Months
        ? nowUtc.subtract(const Duration(days: 365))
        : null;

    // Incremental scan: if a previous full scan already covered this range,
    // only re-read the inbox from its watermark (minus an overlap).
    final prevWatermark = previousProgress.scanWatermark;
    final prevFloor = previousProgress.scanFloor;
    final rangeCovered = prevFloor == null ||
        (depthSince != null && !depthSince.isBefore(prevFloor));
    final useWatermark =
        !forceReprocess && prevWatermark != null && rangeCovered;
    DateTime? scanSince = depthSince;
    if (useWatermark) {
      final wm = prevWatermark.toUtc().subtract(watermarkOverlap);
      scanSince =
          (depthSince == null || wm.isAfter(depthSince)) ? wm : depthSince;
    }

    final knownSenders = await _expenseRepository.getKnownSenders();
    final effectiveSenders =
        knownSenders.isEmpty ? StarterKnownSenders.defaults : knownSenders;
    final knownMerchants = await _expenseRepository.getMerchants();
    final categories = await _expenseRepository.getCategories();
    final effectiveCategories =
        categories.isEmpty ? StarterCategories.defaults : categories;

    // 1. Scan historical SMS pages.
    final allMessages = <SmsMessage>[];
    const pageSize = 100;
    var page = 0;
    while (true) {
      final slice = await _smsRepository.queryMessagesForBackfill(
        since: scanSince,
        page: page,
        pageSize: pageSize,
      );
      if (slice.isEmpty) break;
      allMessages.addAll(slice);
      if (slice.length < pageSize) break;
      page++;
    }
    DateTime? newestScanned;
    for (final m in allMessages) {
      if (newestScanned == null || m.timestamp.isAfter(newestScanned)) {
        newestScanned = m.timestamp;
      }
    }

    // 2. What's already done? Index covers EVERY money_sms row (no 10k cap).
    final index = await _expenseRepository.getMoneySmsIndex();

    // Older rows the incremental scan didn't re-read but that still need
    // work: queued (pending) and failed-but-retryable. Rebuilt from money_sms.
    if (useWatermark) {
      final seen = <int>{for (final m in allMessages) m.id};
      for (final status in const <MoneySmsStatus>[
        MoneySmsStatus.pending,
        MoneySmsStatus.failed,
      ]) {
        final rows =
            await _expenseRepository.getMoneySms(status: status, limit: 100000);
        for (final r in rows) {
          if (seen.contains(r.smsId)) continue;
          if (scanSince != null && !r.smsTime.isBefore(scanSince)) continue;
          if (depthSince != null && r.smsTime.isBefore(depthSince)) continue;
          seen.add(r.smsId);
          allMessages.add(
            SmsMessage(
              id: r.smsId,
              threadId: r.threadId,
              address: r.sender,
              body: r.body,
              timestamp: r.smsTime,
              isIncoming: true,
              status: SmsStatus.received,
            ),
          );
        }
      }
    }

    final attemptsBySmsId = <int, int>{};
    final pendingToProcess = <SmsMessage>[];
    for (final sms in allMessages) {
      final existing = index[sms.id];
      if (!forceReprocess && existing != null) {
        if (existing.status == MoneySmsStatus.extracted) continue;
        if (existing.status == MoneySmsStatus.filteredOut &&
            !existing.manuallyIncluded) {
          continue;
        }
        if (existing.status == MoneySmsStatus.failed &&
            existing.attemptCount >= maxExtractionAttempts) {
          continue; // gave up on this one; manual "Missed one?" still works
        }
      }
      attemptsBySmsId[sms.id] =
          forceReprocess ? 0 : (existing?.attemptCount ?? 0);
      pendingToProcess.add(sms);
    }

    // Sort oldest -> newest so chronological deduplication and balances align naturally.
    pendingToProcess.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    // The watermark only moves when a run gets through everything it scanned.
    BackfillProgress withScanComplete(BackfillProgress p) {
      final watermark = (newestScanned != null &&
              (prevWatermark == null || newestScanned.isAfter(prevWatermark)))
          ? newestScanned
          : prevWatermark;
      final floor = useWatermark ? prevFloor : depthSince;
      return p.copyWith(
        scanWatermark: watermark,
        scanFloor: floor,
        clearScanFloor: floor == null,
        clearPausedUntil: true,
      );
    }

    if (pendingToProcess.isEmpty) {
      final preservedProgress = withScanComplete(
        forceReprocess
            ? BackfillProgress(
                isRunning: false,
                isCompleted: true,
                totalCandidateSms: 0,
                processedSms: 0,
                extractedCount: 0,
                filteredOutCount: 0,
                failedCount: 0,
                mergedCount: 0,
                startedAt: DateTime.now().toUtc(),
                completedAt: DateTime.now().toUtc(),
                currentBatchInfo: 'Up to date',
              )
            : previousProgress.copyWith(
                isRunning: false,
                isCompleted: true,
                completedAt:
                    previousProgress.completedAt ?? DateTime.now().toUtc(),
                currentBatchInfo: 'Up to date',
              ),
      );
      await _expenseRepository.saveBackfillProgress(preservedProgress);
      onProgress?.call(preservedProgress);
      return preservedProgress;
    }

    // Counters: a finished run starts fresh next time, so totals don't grow
    // forever. A paused/stopped run carries its counters over.
    final isResumeOfUnfinished = !forceReprocess && !previousProgress.isCompleted;
    final baseProcessed =
        isResumeOfUnfinished ? previousProgress.processedSms : 0;
    final totalCandidates = baseProcessed + pendingToProcess.length;
    final startedAt = isResumeOfUnfinished
        ? (previousProgress.startedAt ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();

    var progress = BackfillProgress(
      isRunning: true,
      isCompleted: false,
      totalCandidateSms: totalCandidates,
      processedSms: baseProcessed,
      extractedCount:
          isResumeOfUnfinished ? previousProgress.extractedCount : 0,
      filteredOutCount:
          isResumeOfUnfinished ? previousProgress.filteredOutCount : 0,
      failedCount: isResumeOfUnfinished ? previousProgress.failedCount : 0,
      mergedCount: isResumeOfUnfinished ? previousProgress.mergedCount : 0,
      lastProcessedSmsId: previousProgress.lastProcessedSmsId,
      lastProcessedSmsTime: previousProgress.lastProcessedSmsTime,
      startedAt: startedAt,
      currentBatchInfo: 'Scanning ${pendingToProcess.length} messages',
      scanWatermark: prevWatermark,
      scanFloor: prevFloor,
    );
    await _expenseRepository.saveBackfillProgress(progress);
    onProgress?.call(progress);

    final engine = _engineResolver(settings);
    final candidateBatch = <SmsMessage>[];
    final manualOverrides = <int, bool>{};

    try {
      for (final sms in pendingToProcess) {
        if (_cancelRequested) {
          progress = progress.copyWith(
            isRunning: false,
            isCompleted: false,
            currentBatchInfo: 'Paused',
          );
          await _expenseRepository.saveBackfillProgress(progress);
          onProgress?.call(progress);
          return progress;
        }

        final manuallyIncluded = index[sms.id]?.manuallyIncluded ?? false;
        final filterResult = _smsFilter.evaluateForExpense(
          sms,
          knownSenders: effectiveSenders,
          manuallyIncluded: manuallyIncluded,
        );

        if (!filterResult.shouldExtract) {
          final now = DateTime.now().toUtc();
          await _expenseRepository.saveMoneySms(
            MoneySmsRecord(
              smsId: sms.id,
              threadId: sms.threadId,
              sender: sms.address,
              body: sms.body,
              smsTime: sms.timestamp,
              status: MoneySmsStatus.filteredOut,
              dropReason: filterResult.dropReason,
              manuallyIncluded: manuallyIncluded,
              createdAt: now,
              updatedAt: now,
            ),
          );
          progress = progress.copyWith(
            processedSms: progress.processedSms + 1,
            filteredOutCount: progress.filteredOutCount + 1,
            lastProcessedSmsId: sms.id,
            lastProcessedSmsTime: sms.timestamp,
          );
          continue;
        }

        candidateBatch.add(sms);
        manualOverrides[sms.id] = manuallyIncluded;

        if (candidateBatch.length >= batchSize) {
          progress = await _processBatch(
            batch: List<SmsMessage>.from(candidateBatch),
            manualOverrides: manualOverrides,
            attemptsBySmsId: attemptsBySmsId,
            engine: engine,
            settings: settings,
            knownMerchants: knownMerchants,
            categories: effectiveCategories,
            dedupeWindow: dedupeWindow,
            progress: progress,
            onProgress: onProgress,
          );
          candidateBatch.clear();
        }
      }

      if (candidateBatch.isNotEmpty && !_cancelRequested) {
        progress = await _processBatch(
          batch: List<SmsMessage>.from(candidateBatch),
          manualOverrides: manualOverrides,
          attemptsBySmsId: attemptsBySmsId,
          engine: engine,
          settings: settings,
          knownMerchants: knownMerchants,
          categories: effectiveCategories,
          dedupeWindow: dedupeWindow,
          progress: progress,
          onProgress: onProgress,
        );
        candidateBatch.clear();
      }
    } on _BatchStopped catch (stop) {
      if (stop.cause.reason == RetryLaterReason.notConfigured) {
        await _queueMoneySms(
          pendingToProcess.where((sms) => index[sms.id] == null),
          effectiveSenders,
        );
      }
      return _stopForRetryLater(stop.progress, stop.cause, onProgress);
    }

    progress = progress.copyWith(
      isRunning: false,
      isCompleted: !_cancelRequested,
      completedAt: _cancelRequested ? null : DateTime.now().toUtc(),
      currentBatchInfo: _cancelRequested ? 'Paused' : 'Completed',
    );
    if (!_cancelRequested) progress = withScanComplete(progress);
    await _expenseRepository.saveBackfillProgress(progress);
    onProgress?.call(progress);
    return progress;
  }

  static String _quotaPausedLabel(DateTime resumeAt) {
    final local = resumeAt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return 'Paused: daily AI limit reached, resumes after $hh:$mm';
  }

  /// Saves new SMS that pass the money filter as pending. Without an AI key
  /// nothing gets extracted, but cloud sync can still upload these.
  Future<void> _queueMoneySms(
    Iterable<SmsMessage> messages,
    List<KnownSender> knownSenders,
  ) async {
    final now = DateTime.now().toUtc();
    await _expenseRepository.saveMoneySmsBatch(<MoneySmsRecord>[
      for (final sms in messages)
        if (_smsFilter
            .evaluateForExpense(sms, knownSenders: knownSenders)
            .shouldExtract)
          MoneySmsRecord(
            smsId: sms.id,
            threadId: sms.threadId,
            sender: sms.address,
            body: sms.body,
            smsTime: sms.timestamp,
            status: MoneySmsStatus.pending,
            createdAt: now,
            updatedAt: now,
          ),
    ]);
  }

  Future<BackfillProgress> _stopForRetryLater(
    BackfillProgress progress,
    ExtractionRetryLaterException cause,
    void Function(BackfillProgress progress)? onProgress,
  ) async {
    final String label;
    switch (cause.reason) {
      case RetryLaterReason.quota:
        final resume = cause.retryAfter ??
            ExtractionRetryLaterException.nextQuotaReset(DateTime.now());
        label = _quotaPausedLabel(resume);
      case RetryLaterReason.transient:
        label = 'Paused: AI not reachable, will retry on next run';
      case RetryLaterReason.notConfigured:
        label = cause.message;
    }
    final stopped = progress.copyWith(
      isRunning: false,
      isCompleted: false,
      currentBatchInfo: label,
      lastError: cause.message,
      pausedUntil:
          cause.reason == RetryLaterReason.quota ? cause.retryAfter : null,
    );
    await _expenseRepository.saveBackfillProgress(stopped);
    onProgress?.call(stopped);
    return stopped;
  }

  Future<BackfillProgress> _processBatch({
    required List<SmsMessage> batch,
    required Map<int, bool> manualOverrides,
    required Map<int, int> attemptsBySmsId,
    required ExtractionEngine engine,
    required AppSettings settings,
    required List<Merchant> knownMerchants,
    required List<ExpenseCategory> categories,
    required Duration dedupeWindow,
    required BackfillProgress progress,
    void Function(BackfillProgress progress)? onProgress,
  }) async {
    var nextProgress = progress.copyWith(
      currentBatchInfo: 'Extracting batch of ${batch.length} SMS',
    );
    await _expenseRepository.saveBackfillProgress(nextProgress);
    onProgress?.call(nextProgress);

    List<ExtractionResult> extractions;
    try {
      extractions = await engine.extractBatch(batch, settings: settings);
    } on ExtractionRetryLaterException catch (e) {
      // Nothing in this batch is marked: it stays queued for the next run.
      throw _BatchStopped(nextProgress, e);
    } on ExtractionTruncatedException catch (e) {
      if (batch.length > 1) {
        // Same input = same cut-off output. Halve it and try each half.
        final mid = batch.length ~/ 2;
        var p = nextProgress;
        for (final half in <List<SmsMessage>>[
          batch.sublist(0, mid),
          batch.sublist(mid),
        ]) {
          p = await _processBatch(
            batch: half,
            manualOverrides: manualOverrides,
            attemptsBySmsId: attemptsBySmsId,
            engine: engine,
            settings: settings,
            knownMerchants: knownMerchants,
            categories: categories,
            dedupeWindow: dedupeWindow,
            progress: p,
            onProgress: onProgress,
          );
        }
        return p;
      }
      return _markBatchFailed(
        batch,
        e,
        manualOverrides,
        attemptsBySmsId,
        nextProgress,
        onProgress,
      );
    } catch (e) {
      return _markBatchFailed(
        batch,
        e,
        manualOverrides,
        attemptsBySmsId,
        nextProgress,
        onProgress,
      );
    }

    final bySmsId = <int, ExtractionResult>{
      for (final res in extractions) res.smsId: res,
    };

    for (final sms in batch) {
      final extraction = bySmsId[sms.id];
      final now = DateTime.now().toUtc();
      if (extraction == null) {
        await _expenseRepository.saveMoneySms(
          MoneySmsRecord(
            smsId: sms.id,
            threadId: sms.threadId,
            sender: sms.address,
            body: sms.body,
            smsTime: sms.timestamp,
            status: MoneySmsStatus.failed,
            manuallyIncluded: manualOverrides[sms.id] ?? false,
            errorMessage: 'missing_extraction_result',
            attemptCount: (attemptsBySmsId[sms.id] ?? 0) + 1,
            createdAt: now,
            updatedAt: now,
          ),
        );
        nextProgress = nextProgress.copyWith(
          processedSms: nextProgress.processedSms + 1,
          failedCount: nextProgress.failedCount + 1,
          lastProcessedSmsId: sms.id,
          lastProcessedSmsTime: sms.timestamp,
        );
        continue;
      }

      final outcome = await _persistExtraction(
        sms: sms,
        extraction: extraction,
        manuallyIncluded: manualOverrides[sms.id] ?? false,
        knownMerchants: knownMerchants,
        categories: categories,
        dedupeWindow: dedupeWindow,
        now: now,
      );
      if (outcome.smsRecord.status == MoneySmsStatus.failed) {
        await _expenseRepository.saveMoneySms(
          outcome.smsRecord.copyWith(
            attemptCount: (attemptsBySmsId[sms.id] ?? 0) + 1,
          ),
        );
      }

      nextProgress = nextProgress.copyWith(
        processedSms: nextProgress.processedSms + 1,
        extractedCount: outcome.smsRecord.status == MoneySmsStatus.extracted
            ? nextProgress.extractedCount + 1
            : nextProgress.extractedCount,
        filteredOutCount: outcome.smsRecord.status == MoneySmsStatus.filteredOut
            ? nextProgress.filteredOutCount + 1
            : nextProgress.filteredOutCount,
        failedCount: outcome.smsRecord.status == MoneySmsStatus.failed
            ? nextProgress.failedCount + 1
            : nextProgress.failedCount,
        mergedCount: outcome.wasMerged
            ? nextProgress.mergedCount + 1
            : nextProgress.mergedCount,
        lastProcessedSmsId: sms.id,
        lastProcessedSmsTime: sms.timestamp,
      );
    }

    await _expenseRepository.saveBackfillProgress(nextProgress);
    onProgress?.call(nextProgress);
    return nextProgress;
  }

  Future<BackfillProgress> _markBatchFailed(
    List<SmsMessage> batch,
    Object error,
    Map<int, bool> manualOverrides,
    Map<int, int> attemptsBySmsId,
    BackfillProgress progress,
    void Function(BackfillProgress progress)? onProgress,
  ) async {
    final now = DateTime.now().toUtc();
    final failedRecords = batch
        .map(
          (sms) => MoneySmsRecord(
            smsId: sms.id,
            threadId: sms.threadId,
            sender: sms.address,
            body: sms.body,
            smsTime: sms.timestamp,
            status: MoneySmsStatus.failed,
            manuallyIncluded: manualOverrides[sms.id] ?? false,
            errorMessage: error.toString(),
            attemptCount: (attemptsBySmsId[sms.id] ?? 0) + 1,
            createdAt: now,
            updatedAt: now,
          ),
        )
        .toList(growable: false);
    await _expenseRepository.saveMoneySmsBatch(failedRecords);
    final next = progress.copyWith(
      processedSms: progress.processedSms + batch.length,
      failedCount: progress.failedCount + batch.length,
      lastProcessedSmsId: batch.last.id,
      lastProcessedSmsTime: batch.last.timestamp,
      lastError: error.toString(),
    );
    await _expenseRepository.saveBackfillProgress(next);
    onProgress?.call(next);
    return next;
  }

  Future<LiveSmsExpenseOutcome> _persistExtraction({
    required SmsMessage sms,
    required ExtractionResult extraction,
    required bool manuallyIncluded,
    required List<Merchant> knownMerchants,
    required List<ExpenseCategory> categories,
    required Duration dedupeWindow,
    required DateTime now,
  }) async {
    if (!extraction.isValid) {
      final failed = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.failed,
        manuallyIncluded: manuallyIncluded,
        errorMessage: extraction.rejectionReason ?? 'validation_failed',
        createdAt: now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(failed);
      return LiveSmsExpenseOutcome(smsRecord: failed);
    }

    if (!extraction.isTransaction ||
        extraction.kind == TransactionKind.notTxn ||
        extraction.kind == TransactionKind.balanceInfo ||
        extraction.kind == TransactionKind.upcoming ||
        extraction.amountPaise == null ||
        extraction.amountPaise! <= 0) {
      final filtered = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.filteredOut,
        dropReason: 'ai_${extraction.kind.name}',
        manuallyIncluded: manuallyIncluded,
        createdAt: now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(filtered);
      return LiveSmsExpenseOutcome(smsRecord: filtered);
    }

    final candidateTxn = _buildTransactionFromExtraction(
      transactionId: 'txn_sms_${sms.id}',
      sms: sms,
      extraction: extraction,
      knownMerchants: knownMerchants,
      categories: categories,
      now: now,
    );

    // Check idempotency if a transaction with this deterministic ID already exists.
    final existingSelf =
        await _expenseRepository.getTransactionById(candidateTxn.id);
    if (existingSelf != null) {
      final mergedSelf = _deduper.merge(existingSelf, candidateTxn, now: now);
      await _expenseRepository.saveTransaction(mergedSelf);
      final record = MoneySmsRecord(
        smsId: sms.id,
        threadId: sms.threadId,
        sender: sms.address,
        body: sms.body,
        smsTime: sms.timestamp,
        status: MoneySmsStatus.extracted,
        manuallyIncluded: manuallyIncluded,
        extractedTransactionId: mergedSelf.id,
        createdAt: now,
        updatedAt: now,
      );
      await _expenseRepository.saveMoneySms(record);
      return LiveSmsExpenseOutcome(
        smsRecord: record,
        transaction: mergedSelf,
        wasMerged: false,
        notificationSummary: formatNotificationSummary(mergedSelf),
      );
    }

    // Gather dedupe candidates via exact refId + fuzzy time-window queries.
    final candidates = <MoneyTransaction>[];
    if (candidateTxn.refId != null && candidateTxn.refId!.trim().isNotEmpty) {
      candidates.addAll(
        await _expenseRepository.findTransactionsByRefId(candidateTxn.refId!),
      );
    }
    candidates.addAll(
      await _expenseRepository.findCandidateTransactionsForFuzzyMatch(
        amountPaise: candidateTxn.amountPaise,
        direction: candidateTxn.direction,
        windowStart: candidateTxn.txnTime.subtract(dedupeWindow),
        windowEnd: candidateTxn.txnTime.add(dedupeWindow),
      ),
    );

    // Deduplicate candidates list by ID before running Deduper.
    final uniqueCandidates = <String, MoneyTransaction>{
      for (final c in candidates) c.id: c,
    }.values;

    final match = _deduper.findMatch(
      candidateTxn,
      uniqueCandidates,
      window: dedupeWindow,
    );

    late final MoneyTransaction savedTxn;
    var wasMerged = false;
    if (match != null) {
      wasMerged = !match.existing.sourceSmsIds.contains(sms.id);
      savedTxn = _deduper.merge(match.existing, candidateTxn, now: now);
      await _expenseRepository.saveTransaction(savedTxn);
      await _expenseRepository.linkSmsToTransaction(savedTxn.id, sms.id);
    } else {
      savedTxn = await _expenseRepository.saveTransaction(candidateTxn);
    }

    final record = MoneySmsRecord(
      smsId: sms.id,
      threadId: sms.threadId,
      sender: sms.address,
      body: sms.body,
      smsTime: sms.timestamp,
      status: MoneySmsStatus.extracted,
      manuallyIncluded: manuallyIncluded,
      extractedTransactionId: savedTxn.id,
      createdAt: now,
      updatedAt: now,
    );
    await _expenseRepository.saveMoneySms(record);

    return LiveSmsExpenseOutcome(
      smsRecord: record,
      transaction: savedTxn,
      wasMerged: wasMerged,
      notificationSummary: formatNotificationSummary(savedTxn),
    );
  }

  MoneyTransaction _buildTransactionFromExtraction({
    required String transactionId,
    required SmsMessage sms,
    required ExtractionResult extraction,
    required List<Merchant> knownMerchants,
    required List<ExpenseCategory> categories,
    required DateTime now,
  }) {
    final rawMerchant =
        extraction.merchantNormalized ?? extraction.merchantRaw ?? extraction.counterparty;
    final normalizedMerchant = _merchantNormalizer.normalize(
      rawMerchant,
      knownMerchants: knownMerchants,
    );

    final categoryId = _categorizer.categorize(
      extraction: extraction,
      merchant: normalizedMerchant,
      smsBody: sms.body,
      categories: categories,
    );

    final effectiveDirection = extraction.isCreditCardBillPayment
        ? TransactionDirection.transfer
        : extraction.direction;

    return MoneyTransaction(
      id: transactionId,
      kind: extraction.kind,
      direction: effectiveDirection,
      amountPaise: extraction.amountPaise!,
      currency: extraction.currency,
      instrument: extraction.instrument,
      accountLast4: extraction.accountLast4,
      bankName: extraction.bankName,
      merchantId: normalizedMerchant.merchantId == 'unknown'
          ? null
          : normalizedMerchant.merchantId,
      merchantRaw: extraction.merchantRaw,
      merchantDisplay: normalizedMerchant.displayName == 'Unknown'
          ? null
          : normalizedMerchant.displayName,
      counterparty: extraction.counterparty,
      categoryId: categoryId,
      refId: extraction.refId,
      txnTime: extraction.txnTime ?? sms.timestamp,
      balanceAfterPaise: extraction.balanceAfterPaise,
      sourceSmsIds: <int>[sms.id],
      confidence: extraction.confidence,
      createdAt: now,
      updatedAt: now,
    );
  }
}

/// Internal signal: the engine said "retry later" mid-run. Carries the
/// progress so far (filtered-out SMS counted) up to the run loop.
class _BatchStopped implements Exception {
  const _BatchStopped(this.progress, this.cause);
  final BackfillProgress progress;
  final ExtractionRetryLaterException cause;
}
