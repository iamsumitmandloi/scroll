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
        return const CannedExtractionEngine();
      case AiEngineType.demo:
      case AiEngineType.onDevice:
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
    try {
      final extraction = await engine.extractSingle(sms, settings: settings);
      return await _persistExtraction(
        sms: sms,
        extraction: extraction,
        manuallyIncluded: manuallyIncluded,
        knownMerchants: knownMerchants,
        categories: categories.isEmpty ? StarterCategories.defaults : categories,
        dedupeWindow: Duration(minutes: settings.dedupeWindowMinutes),
        now: now,
      );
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
        createdAt: now,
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

    final effectiveDepth = depthOverride ?? settings.backfillDepth;
    final batchSize = settings.backfillBatchSize.clamp(10, 20);
    final dedupeWindow = Duration(minutes: settings.dedupeWindowMinutes);
    final since = effectiveDepth == BackfillDepth.last12Months
        ? DateTime.now().toUtc().subtract(const Duration(days: 365))
        : null;

    final knownSenders = await _expenseRepository.getKnownSenders();
    final effectiveSenders =
        knownSenders.isEmpty ? StarterKnownSenders.defaults : knownSenders;
    final knownMerchants = await _expenseRepository.getMerchants();
    final categories = await _expenseRepository.getCategories();
    final effectiveCategories =
        categories.isEmpty ? StarterCategories.defaults : categories;

    // 1. Scan historical SMS pages and determine which messages still need processing.
    final allMessages = <SmsMessage>[];
    const pageSize = 100;
    var page = 0;
    while (true) {
      final slice = await _smsRepository.queryMessagesForBackfill(
        since: since,
        page: page,
        pageSize: pageSize,
      );
      if (slice.isEmpty) break;
      allMessages.addAll(slice);
      if (slice.length < pageSize) break;
      page++;
    }

    final existingRecords = await _expenseRepository.getMoneySms(limit: 10000);
    final recordBySmsId = <int, MoneySmsRecord>{
      for (final r in existingRecords) r.smsId: r,
    };

    final pendingToProcess = <SmsMessage>[];
    for (final sms in allMessages) {
      final existing = recordBySmsId[sms.id];
      if (!forceReprocess && existing != null) {
        if (existing.status == MoneySmsStatus.extracted) continue;
        if (existing.status == MoneySmsStatus.filteredOut &&
            !existing.manuallyIncluded) {
          continue;
        }
      }
      pendingToProcess.add(sms);
    }

    // Sort oldest -> newest so chronological deduplication and balances align naturally.
    pendingToProcess.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    final previousProgress = await _expenseRepository.getBackfillProgress();
    if (pendingToProcess.isEmpty) {
      final preservedProgress = forceReprocess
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
            );
      await _expenseRepository.saveBackfillProgress(preservedProgress);
      onProgress?.call(preservedProgress);
      return preservedProgress;
    }

    final isIncrementalResume = !forceReprocess;
    final baseProcessed =
        isIncrementalResume ? previousProgress.processedSms : 0;
    final totalCandidates = isIncrementalResume
        ? (!previousProgress.isCompleted &&
                previousProgress.totalCandidateSms >=
                    baseProcessed + pendingToProcess.length
            ? previousProgress.totalCandidateSms
            : baseProcessed + pendingToProcess.length)
        : pendingToProcess.length;
    final startedAt = previousProgress.startedAt ?? DateTime.now().toUtc();

    var progress = BackfillProgress(
      isRunning: true,
      isCompleted: false,
      totalCandidateSms: totalCandidates,
      processedSms: baseProcessed,
      extractedCount: forceReprocess ? 0 : previousProgress.extractedCount,
      filteredOutCount: forceReprocess ? 0 : previousProgress.filteredOutCount,
      failedCount: forceReprocess ? 0 : previousProgress.failedCount,
      mergedCount: forceReprocess ? 0 : previousProgress.mergedCount,
      lastProcessedSmsId: previousProgress.lastProcessedSmsId,
      lastProcessedSmsTime: previousProgress.lastProcessedSmsTime,
      startedAt: startedAt,
      currentBatchInfo: 'Scanning ${pendingToProcess.length} messages',
    );
    await _expenseRepository.saveBackfillProgress(progress);
    onProgress?.call(progress);

    final engine = _engineResolver(settings);
    final candidateBatch = <SmsMessage>[];
    final manualOverrides = <int, bool>{};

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

      final existingRecord = recordBySmsId[sms.id];
      final manuallyIncluded = existingRecord?.manuallyIncluded ?? false;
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
            createdAt: existingRecord?.createdAt ?? now,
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

    progress = progress.copyWith(
      isRunning: false,
      isCompleted: !_cancelRequested,
      completedAt: _cancelRequested ? null : DateTime.now().toUtc(),
      currentBatchInfo: _cancelRequested ? 'Paused' : 'Completed',
    );
    await _expenseRepository.saveBackfillProgress(progress);
    onProgress?.call(progress);
    return progress;
  }

  Future<BackfillProgress> _processBatch({
    required List<SmsMessage> batch,
    required Map<int, bool> manualOverrides,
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
    } catch (e) {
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
              errorMessage: e.toString(),
              createdAt: now,
              updatedAt: now,
            ),
          )
          .toList(growable: false);
      await _expenseRepository.saveMoneySmsBatch(failedRecords);
      nextProgress = nextProgress.copyWith(
        processedSms: nextProgress.processedSms + batch.length,
        failedCount: nextProgress.failedCount + batch.length,
        lastProcessedSmsId: batch.last.id,
        lastProcessedSmsTime: batch.last.timestamp,
        lastError: e.toString(),
      );
      await _expenseRepository.saveBackfillProgress(nextProgress);
      onProgress?.call(nextProgress);
      return nextProgress;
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
