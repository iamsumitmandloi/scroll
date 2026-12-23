import 'package:equatable/equatable.dart';

/// Semantic classification of a financial SMS event.
enum TransactionKind {
  debit,
  credit,
  refund,
  reversal,
  failed,
  upcoming,
  balanceInfo,
  notTxn,
}

/// Cashflow direction used to compute spend without double-counting transfers.
enum TransactionDirection {
  debit,
  credit,
  transfer,
  none,
}

/// Payment rail / instrument detected from the SMS.
enum Instrument {
  upi,
  card,
  netbanking,
  atm,
  wallet,
  unknown,
}

/// Processing state of a candidate money SMS inside the extraction pipeline.
enum MoneySmsStatus {
  pending,
  filteredOut,
  extracted,
  failed,
}

/// Extraction backend selected by the user.
enum AiEngineType {
  demo,
  cloudflareWorkersAi,
  onDevice,
  off,
}

/// Historical SMS backfill depth.
enum BackfillDepth {
  allHistory,
  last12Months,
}

/// Visual density preference for inbox and ledger lists.
enum UiDensity {
  compact,
  comfortable,
  cozy,
}

/// Audit record linking an incoming/historical SMS to the money extraction pipeline.
class MoneySmsRecord extends Equatable {
  const MoneySmsRecord({
    required this.smsId,
    required this.threadId,
    required this.sender,
    required this.body,
    required this.smsTime,
    required this.status,
    this.dropReason,
    this.manuallyIncluded = false,
    this.errorMessage,
    this.extractedTransactionId,
    this.attemptCount = 0,
    this.cloudSyncedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final int smsId;
  final int threadId;
  final String sender;
  final String body;
  final DateTime smsTime;
  final MoneySmsStatus status;
  final String? dropReason;
  final bool manuallyIncluded;
  final String? errorMessage;
  final String? extractedTransactionId;

  /// How many times extraction has been tried and failed for this SMS.
  /// Retry-later stops (quota, network, missing credentials) never count.
  final int attemptCount;

  /// When this record was uploaded to the money-SMS cloud sync, if ever.
  /// Only written by the sync service; normal saves leave it untouched.
  final DateTime? cloudSyncedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  MoneySmsRecord copyWith({
    int? smsId,
    int? threadId,
    String? sender,
    String? body,
    DateTime? smsTime,
    MoneySmsStatus? status,
    String? dropReason,
    bool clearDropReason = false,
    bool? manuallyIncluded,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? extractedTransactionId,
    bool clearExtractedTransactionId = false,
    int? attemptCount,
    DateTime? cloudSyncedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MoneySmsRecord(
      smsId: smsId ?? this.smsId,
      threadId: threadId ?? this.threadId,
      sender: sender ?? this.sender,
      body: body ?? this.body,
      smsTime: smsTime ?? this.smsTime,
      status: status ?? this.status,
      dropReason: clearDropReason ? null : (dropReason ?? this.dropReason),
      manuallyIncluded: manuallyIncluded ?? this.manuallyIncluded,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      extractedTransactionId: clearExtractedTransactionId
          ? null
          : (extractedTransactionId ?? this.extractedTransactionId),
      attemptCount: attemptCount ?? this.attemptCount,
      cloudSyncedAt: cloudSyncedAt ?? this.cloudSyncedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        smsId,
        threadId,
        sender,
        body,
        smsTime,
        status,
        dropReason,
        manuallyIncluded,
        errorMessage,
        extractedTransactionId,
        attemptCount,
        cloudSyncedAt,
        createdAt,
        updatedAt,
      ];
}

/// Lightweight view of a `money_sms` row (no body) used by backfill to decide
/// what still needs work without loading every SMS body into memory.
class MoneySmsIndexEntry extends Equatable {
  const MoneySmsIndexEntry({
    required this.smsId,
    required this.status,
    this.manuallyIncluded = false,
    this.attemptCount = 0,
  });

  final int smsId;
  final MoneySmsStatus status;
  final bool manuallyIncluded;
  final int attemptCount;

  @override
  List<Object?> get props =>
      <Object?>[smsId, status, manuallyIncluded, attemptCount];
}

/// Canonical deduplicated financial transaction stored strictly in integer paise.
class MoneyTransaction extends Equatable {
  const MoneyTransaction({
    required this.id,
    required this.kind,
    required this.direction,
    required this.amountPaise,
    this.currency = 'INR',
    this.instrument = Instrument.unknown,
    this.accountLast4,
    this.bankName,
    this.merchantId,
    this.merchantRaw,
    this.merchantDisplay,
    this.counterparty,
    this.categoryId = 'other',
    this.refId,
    required this.txnTime,
    this.balanceAfterPaise,
    this.sourceSmsIds = const <int>[],
    this.confidence = 1.0,
    this.notes,
    this.isUserEdited = false,
    this.isVerified = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final TransactionKind kind;
  final TransactionDirection direction;

  /// Monetary amount in integer paise (₹1 = 100 paise). Never double.
  final int amountPaise;
  final String currency;
  final Instrument instrument;
  final String? accountLast4;
  final String? bankName;
  final String? merchantId;
  final String? merchantRaw;
  final String? merchantDisplay;
  final String? counterparty;
  final String categoryId;
  final String? refId;
  final DateTime txnTime;

  /// Account/card balance after the transaction in integer paise. Never double.
  final int? balanceAfterPaise;
  final List<int> sourceSmsIds;

  /// Model confidence in [0.0, 1.0] (not a monetary amount).
  final double confidence;
  final String? notes;
  final bool isUserEdited;
  final bool isVerified;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Only true outgoing debits count toward spend totals.
  /// Transfers (e.g. credit card bill payments), failed attempts, upcoming reminders,
  /// balance checks, credits, and refunds/reversals are excluded.
  bool get countsAsSpend =>
      direction == TransactionDirection.debit && kind == TransactionKind.debit;

  /// Human-friendly display title for ledger rows and notifications.
  String get displayParty {
    if (merchantDisplay != null && merchantDisplay!.trim().isNotEmpty) {
      return merchantDisplay!.trim();
    }
    if (counterparty != null && counterparty!.trim().isNotEmpty) {
      return counterparty!.trim();
    }
    if (merchantRaw != null && merchantRaw!.trim().isNotEmpty) {
      return merchantRaw!.trim();
    }
    if (bankName != null && bankName!.trim().isNotEmpty) {
      return bankName!.trim();
    }
    return 'Unknown';
  }

  MoneyTransaction copyWith({
    String? id,
    TransactionKind? kind,
    TransactionDirection? direction,
    int? amountPaise,
    String? currency,
    Instrument? instrument,
    String? accountLast4,
    bool clearAccountLast4 = false,
    String? bankName,
    bool clearBankName = false,
    String? merchantId,
    bool clearMerchantId = false,
    String? merchantRaw,
    bool clearMerchantRaw = false,
    String? merchantDisplay,
    bool clearMerchantDisplay = false,
    String? counterparty,
    bool clearCounterparty = false,
    String? categoryId,
    String? refId,
    bool clearRefId = false,
    DateTime? txnTime,
    int? balanceAfterPaise,
    bool clearBalanceAfterPaise = false,
    List<int>? sourceSmsIds,
    double? confidence,
    String? notes,
    bool clearNotes = false,
    bool? isUserEdited,
    bool? isVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MoneyTransaction(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      direction: direction ?? this.direction,
      amountPaise: amountPaise ?? this.amountPaise,
      currency: currency ?? this.currency,
      instrument: instrument ?? this.instrument,
      accountLast4:
          clearAccountLast4 ? null : (accountLast4 ?? this.accountLast4),
      bankName: clearBankName ? null : (bankName ?? this.bankName),
      merchantId: clearMerchantId ? null : (merchantId ?? this.merchantId),
      merchantRaw: clearMerchantRaw ? null : (merchantRaw ?? this.merchantRaw),
      merchantDisplay: clearMerchantDisplay
          ? null
          : (merchantDisplay ?? this.merchantDisplay),
      counterparty:
          clearCounterparty ? null : (counterparty ?? this.counterparty),
      categoryId: categoryId ?? this.categoryId,
      refId: clearRefId ? null : (refId ?? this.refId),
      txnTime: txnTime ?? this.txnTime,
      balanceAfterPaise: clearBalanceAfterPaise
          ? null
          : (balanceAfterPaise ?? this.balanceAfterPaise),
      sourceSmsIds: sourceSmsIds ?? this.sourceSmsIds,
      confidence: confidence ?? this.confidence,
      notes: clearNotes ? null : (notes ?? this.notes),
      isUserEdited: isUserEdited ?? this.isUserEdited,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        kind,
        direction,
        amountPaise,
        currency,
        instrument,
        accountLast4,
        bankName,
        merchantId,
        merchantRaw,
        merchantDisplay,
        counterparty,
        categoryId,
        refId,
        txnTime,
        balanceAfterPaise,
        sourceSmsIds,
        confidence,
        notes,
        isUserEdited,
        isVerified,
        createdAt,
        updatedAt,
      ];
}

/// Normalized merchant dictionary entry with raw SMS aliases and default category.
class Merchant extends Equatable {
  const Merchant({
    required this.id,
    required this.displayName,
    required this.defaultCategoryId,
    this.aliases = const <String>[],
    this.isUserCustomized = false,
  });

  final String id;
  final String displayName;
  final String defaultCategoryId;
  final List<String> aliases;
  final bool isUserCustomized;

  Merchant copyWith({
    String? id,
    String? displayName,
    String? defaultCategoryId,
    List<String>? aliases,
    bool? isUserCustomized,
  }) {
    return Merchant(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      defaultCategoryId: defaultCategoryId ?? this.defaultCategoryId,
      aliases: aliases ?? this.aliases,
      isUserCustomized: isUserCustomized ?? this.isUserCustomized,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        displayName,
        defaultCategoryId,
        aliases,
        isUserCustomized,
      ];
}

/// Expense category with optional monthly budget in integer paise.
class ExpenseCategory extends Equatable {
  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.iconName,
    required this.colorValue,
    this.budgetPaise,
    this.sortOrder = 0,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final String iconName;
  final int colorValue;

  /// Optional budget threshold in integer paise. Never double.
  final int? budgetPaise;
  final int sortOrder;
  final bool isDefault;

  ExpenseCategory copyWith({
    String? id,
    String? name,
    String? iconName,
    int? colorValue,
    int? budgetPaise,
    bool clearBudgetPaise = false,
    int? sortOrder,
    bool? isDefault,
  }) {
    return ExpenseCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      iconName: iconName ?? this.iconName,
      colorValue: colorValue ?? this.colorValue,
      budgetPaise: clearBudgetPaise ? null : (budgetPaise ?? this.budgetPaise),
      sortOrder: sortOrder ?? this.sortOrder,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        name,
        iconName,
        colorValue,
        budgetPaise,
        sortOrder,
        isDefault,
      ];
}

/// Known bank, card, wallet, or UPI sender ID rule used by the SMS pre-filter.
class KnownSender extends Equatable {
  const KnownSender({
    required this.id,
    required this.senderPattern,
    required this.bankOrBrandName,
    this.defaultInstrument,
    this.isEnabled = true,
    this.isUserAdded = false,
  });

  final String id;
  final String senderPattern;
  final String bankOrBrandName;
  final Instrument? defaultInstrument;
  final bool isEnabled;
  final bool isUserAdded;

  KnownSender copyWith({
    String? id,
    String? senderPattern,
    String? bankOrBrandName,
    Instrument? defaultInstrument,
    bool? isEnabled,
    bool? isUserAdded,
  }) {
    return KnownSender(
      id: id ?? this.id,
      senderPattern: senderPattern ?? this.senderPattern,
      bankOrBrandName: bankOrBrandName ?? this.bankOrBrandName,
      defaultInstrument: defaultInstrument ?? this.defaultInstrument,
      isEnabled: isEnabled ?? this.isEnabled,
      isUserAdded: isUserAdded ?? this.isUserAdded,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        senderPattern,
        bankOrBrandName,
        defaultInstrument,
        isEnabled,
        isUserAdded,
      ];
}

/// Resumable progress snapshot for historical SMS backfill.
class BackfillProgress extends Equatable {
  const BackfillProgress({
    this.isRunning = false,
    this.isCompleted = false,
    this.totalCandidateSms = 0,
    this.processedSms = 0,
    this.extractedCount = 0,
    this.filteredOutCount = 0,
    this.failedCount = 0,
    this.mergedCount = 0,
    this.lastProcessedSmsId,
    this.lastProcessedSmsTime,
    this.startedAt,
    this.completedAt,
    this.currentBatchInfo,
    this.lastError,
    this.scanWatermark,
    this.scanFloor,
    this.pausedUntil,
  });

  final bool isRunning;
  final bool isCompleted;
  final int totalCandidateSms;
  final int processedSms;
  final int extractedCount;
  final int filteredOutCount;
  final int failedCount;
  final int mergedCount;
  final int? lastProcessedSmsId;
  final DateTime? lastProcessedSmsTime;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? currentBatchInfo;
  final String? lastError;

  /// Newest SMS timestamp seen by the last *fully completed* scan. Later runs
  /// only re-scan the inbox from here (minus an overlap), instead of every SMS.
  final DateTime? scanWatermark;

  /// Oldest bound used by the full scan that set [scanWatermark]
  /// (`null` = all history). The watermark is only trusted when the current
  /// run asks for the same or a narrower range.
  final DateTime? scanFloor;

  /// Set when the AI backend said "come back later" (daily quota). Backfill
  /// does not call the AI again before this time.
  final DateTime? pausedUntil;

  double get progressFraction {
    if (totalCandidateSms <= 0) return isCompleted ? 1.0 : 0.0;
    return (processedSms / totalCandidateSms).clamp(0.0, 1.0);
  }

  BackfillProgress copyWith({
    bool? isRunning,
    bool? isCompleted,
    int? totalCandidateSms,
    int? processedSms,
    int? extractedCount,
    int? filteredOutCount,
    int? failedCount,
    int? mergedCount,
    int? lastProcessedSmsId,
    DateTime? lastProcessedSmsTime,
    DateTime? startedAt,
    DateTime? completedAt,
    String? currentBatchInfo,
    bool clearCurrentBatchInfo = false,
    String? lastError,
    bool clearLastError = false,
    DateTime? scanWatermark,
    DateTime? scanFloor,
    bool clearScanFloor = false,
    DateTime? pausedUntil,
    bool clearPausedUntil = false,
  }) {
    return BackfillProgress(
      isRunning: isRunning ?? this.isRunning,
      isCompleted: isCompleted ?? this.isCompleted,
      totalCandidateSms: totalCandidateSms ?? this.totalCandidateSms,
      processedSms: processedSms ?? this.processedSms,
      extractedCount: extractedCount ?? this.extractedCount,
      filteredOutCount: filteredOutCount ?? this.filteredOutCount,
      failedCount: failedCount ?? this.failedCount,
      mergedCount: mergedCount ?? this.mergedCount,
      lastProcessedSmsId: lastProcessedSmsId ?? this.lastProcessedSmsId,
      lastProcessedSmsTime: lastProcessedSmsTime ?? this.lastProcessedSmsTime,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      currentBatchInfo: clearCurrentBatchInfo
          ? null
          : (currentBatchInfo ?? this.currentBatchInfo),
      lastError: clearLastError ? null : (lastError ?? this.lastError),
      scanWatermark: scanWatermark ?? this.scanWatermark,
      scanFloor: clearScanFloor ? null : (scanFloor ?? this.scanFloor),
      pausedUntil:
          clearPausedUntil ? null : (pausedUntil ?? this.pausedUntil),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isRunning,
        isCompleted,
        totalCandidateSms,
        processedSms,
        extractedCount,
        filteredOutCount,
        failedCount,
        mergedCount,
        lastProcessedSmsId,
        lastProcessedSmsTime,
        startedAt,
        completedAt,
        currentBatchInfo,
        lastError,
        scanWatermark,
        scanFloor,
        pausedUntil,
      ];
}

/// Structured output produced by an [ExtractionEngine] for a single SMS.
class ExtractionResult extends Equatable {
  const ExtractionResult({
    required this.smsId,
    required this.isTransaction,
    required this.kind,
    required this.direction,
    this.amountPaise,
    this.currency = 'INR',
    this.instrument = Instrument.unknown,
    this.accountLast4,
    this.bankName,
    this.merchantRaw,
    this.merchantNormalized,
    this.counterparty,
    this.categoryHint,
    this.refId,
    this.txnTime,
    this.balanceAfterPaise,
    this.isCreditCardBillPayment = false,
    this.confidence = 0.0,
    this.rawJson,
    this.rejectionReason,
    this.isValid = true,
  });

  final int smsId;
  final bool isTransaction;
  final TransactionKind kind;
  final TransactionDirection direction;

  /// Extracted amount in integer paise. Never double.
  final int? amountPaise;
  final String currency;
  final Instrument instrument;
  final String? accountLast4;
  final String? bankName;
  final String? merchantRaw;
  final String? merchantNormalized;
  final String? counterparty;
  final String? categoryHint;
  final String? refId;
  final DateTime? txnTime;

  /// Extracted balance after transaction in integer paise. Never double.
  final int? balanceAfterPaise;
  final bool isCreditCardBillPayment;
  final double confidence;
  final String? rawJson;
  final String? rejectionReason;
  final bool isValid;

  ExtractionResult copyWith({
    int? smsId,
    bool? isTransaction,
    TransactionKind? kind,
    TransactionDirection? direction,
    int? amountPaise,
    String? currency,
    Instrument? instrument,
    String? accountLast4,
    String? bankName,
    String? merchantRaw,
    String? merchantNormalized,
    String? counterparty,
    String? categoryHint,
    String? refId,
    DateTime? txnTime,
    int? balanceAfterPaise,
    bool? isCreditCardBillPayment,
    double? confidence,
    String? rawJson,
    String? rejectionReason,
    bool? isValid,
  }) {
    return ExtractionResult(
      smsId: smsId ?? this.smsId,
      isTransaction: isTransaction ?? this.isTransaction,
      kind: kind ?? this.kind,
      direction: direction ?? this.direction,
      amountPaise: amountPaise ?? this.amountPaise,
      currency: currency ?? this.currency,
      instrument: instrument ?? this.instrument,
      accountLast4: accountLast4 ?? this.accountLast4,
      bankName: bankName ?? this.bankName,
      merchantRaw: merchantRaw ?? this.merchantRaw,
      merchantNormalized: merchantNormalized ?? this.merchantNormalized,
      counterparty: counterparty ?? this.counterparty,
      categoryHint: categoryHint ?? this.categoryHint,
      refId: refId ?? this.refId,
      txnTime: txnTime ?? this.txnTime,
      balanceAfterPaise: balanceAfterPaise ?? this.balanceAfterPaise,
      isCreditCardBillPayment:
          isCreditCardBillPayment ?? this.isCreditCardBillPayment,
      confidence: confidence ?? this.confidence,
      rawJson: rawJson ?? this.rawJson,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      isValid: isValid ?? this.isValid,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        smsId,
        isTransaction,
        kind,
        direction,
        amountPaise,
        currency,
        instrument,
        accountLast4,
        bankName,
        merchantRaw,
        merchantNormalized,
        counterparty,
        categoryHint,
        refId,
        txnTime,
        balanceAfterPaise,
        isCreditCardBillPayment,
        confidence,
        rawJson,
        rejectionReason,
        isValid,
      ];
}

/// Persisted user configuration for SMS, AI extraction, backfill, and UI density.
class AppSettings extends Equatable {
  const AppSettings({
    this.aiEngine = AiEngineType.cloudflareWorkersAi,
    this.backfillDepth = BackfillDepth.allHistory,
    this.uiDensity = UiDensity.comfortable,
    this.cloudflareAccountId,
    this.cloudflareApiToken,
    this.cloudflareModel = '@cf/meta/llama-3.1-8b-instruct',
    this.autoExtractIncomingSms = true,
    this.showExpenseNotifications = true,
    this.maskPiiBeforeCloudAi = true,
    this.dedupeWindowMinutes = 10,
    this.backfillBatchSize = defaultBackfillBatchSize,
    this.isDemoMode = false,
    this.hasCompletedOnboarding = false,
    this.defaultSimSubscriptionId,
    this.themeMode = 'system',
    this.useDynamicColor = true,
    this.cloudSyncEnabled = false,
    this.cloudSyncUrl,
    this.cloudSyncToken,
  });

  /// SMS per AI call. Small on purpose: an 8B model writing ~17 fields per
  /// SMS truncates its JSON when asked for 15-20 at once.
  static const int defaultBackfillBatchSize = 6;
  static const int minBackfillBatchSize = 1;
  static const int maxBackfillBatchSize = 8;

  final AiEngineType aiEngine;
  final BackfillDepth backfillDepth;
  final UiDensity uiDensity;
  final String? cloudflareAccountId;
  final String? cloudflareApiToken;
  final String cloudflareModel;
  final bool autoExtractIncomingSms;
  final bool showExpenseNotifications;
  final bool maskPiiBeforeCloudAi;
  final int dedupeWindowMinutes;
  final int backfillBatchSize;
  final bool isDemoMode;
  final bool hasCompletedOnboarding;
  final int? defaultSimSubscriptionId;
  final String themeMode;
  final bool useDynamicColor;

  /// Opt-in: upload money SMS (bank/UPI only, never OTPs or personal chats)
  /// to the user's own sync worker so an agent can review them over MCP.
  final bool cloudSyncEnabled;

  /// Base URL of the user's sync worker, e.g. `https://scroll-sync.x.workers.dev`.
  final String? cloudSyncUrl;

  /// Device upload token for the sync worker (sent as a Bearer header).
  final String? cloudSyncToken;

  bool get hasCloudSyncConfig =>
      cloudSyncUrl != null &&
      cloudSyncUrl!.trim().isNotEmpty &&
      cloudSyncToken != null &&
      cloudSyncToken!.trim().isNotEmpty;

  bool get hasCloudflareCredentials =>
      cloudflareAccountId != null &&
      cloudflareAccountId!.trim().isNotEmpty &&
      cloudflareApiToken != null &&
      cloudflareApiToken!.trim().isNotEmpty;

  AppSettings copyWith({
    AiEngineType? aiEngine,
    BackfillDepth? backfillDepth,
    UiDensity? uiDensity,
    String? cloudflareAccountId,
    bool clearCloudflareAccountId = false,
    String? cloudflareApiToken,
    bool clearCloudflareApiToken = false,
    String? cloudflareModel,
    bool? autoExtractIncomingSms,
    bool? showExpenseNotifications,
    bool? maskPiiBeforeCloudAi,
    int? dedupeWindowMinutes,
    int? backfillBatchSize,
    bool? isDemoMode,
    bool? hasCompletedOnboarding,
    int? defaultSimSubscriptionId,
    bool clearDefaultSimSubscriptionId = false,
    String? themeMode,
    bool? useDynamicColor,
    bool? cloudSyncEnabled,
    String? cloudSyncUrl,
    bool clearCloudSyncUrl = false,
    String? cloudSyncToken,
    bool clearCloudSyncToken = false,
  }) {
    return AppSettings(
      aiEngine: aiEngine ?? this.aiEngine,
      backfillDepth: backfillDepth ?? this.backfillDepth,
      uiDensity: uiDensity ?? this.uiDensity,
      cloudflareAccountId: clearCloudflareAccountId
          ? null
          : (cloudflareAccountId ?? this.cloudflareAccountId),
      cloudflareApiToken: clearCloudflareApiToken
          ? null
          : (cloudflareApiToken ?? this.cloudflareApiToken),
      cloudflareModel: cloudflareModel ?? this.cloudflareModel,
      autoExtractIncomingSms:
          autoExtractIncomingSms ?? this.autoExtractIncomingSms,
      showExpenseNotifications:
          showExpenseNotifications ?? this.showExpenseNotifications,
      maskPiiBeforeCloudAi: maskPiiBeforeCloudAi ?? this.maskPiiBeforeCloudAi,
      dedupeWindowMinutes: dedupeWindowMinutes ?? this.dedupeWindowMinutes,
      backfillBatchSize: backfillBatchSize ?? this.backfillBatchSize,
      isDemoMode: isDemoMode ?? this.isDemoMode,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      defaultSimSubscriptionId: clearDefaultSimSubscriptionId
          ? null
          : (defaultSimSubscriptionId ?? this.defaultSimSubscriptionId),
      themeMode: themeMode ?? this.themeMode,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      cloudSyncEnabled: cloudSyncEnabled ?? this.cloudSyncEnabled,
      cloudSyncUrl:
          clearCloudSyncUrl ? null : (cloudSyncUrl ?? this.cloudSyncUrl),
      cloudSyncToken: clearCloudSyncToken
          ? null
          : (cloudSyncToken ?? this.cloudSyncToken),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        aiEngine,
        backfillDepth,
        uiDensity,
        cloudflareAccountId,
        cloudflareApiToken,
        cloudflareModel,
        autoExtractIncomingSms,
        showExpenseNotifications,
        maskPiiBeforeCloudAi,
        dedupeWindowMinutes,
        backfillBatchSize,
        isDemoMode,
        hasCompletedOnboarding,
        defaultSimSubscriptionId,
        themeMode,
        useDynamicColor,
        cloudSyncEnabled,
        cloudSyncUrl,
        cloudSyncToken,
      ];
}

/// Aggregated integer-paise cashflow totals for a set of transactions.
class ExpenseSummary extends Equatable {
  const ExpenseSummary({
    required this.totalSpendPaise,
    required this.totalCreditPaise,
    required this.totalRefundsPaise,
    required this.totalTransfersPaise,
    required this.netSpendPaise,
    required this.spendTransactionCount,
    required this.spendByCategoryPaise,
  });

  final int totalSpendPaise;
  final int totalCreditPaise;
  final int totalRefundsPaise;
  final int totalTransfersPaise;
  final int netSpendPaise;
  final int spendTransactionCount;
  final Map<String, int> spendByCategoryPaise;

  @override
  List<Object?> get props => <Object?>[
        totalSpendPaise,
        totalCreditPaise,
        totalRefundsPaise,
        totalTransfersPaise,
        netSpendPaise,
        spendTransactionCount,
        spendByCategoryPaise,
      ];
}

/// Pure integer-paise spend and cashflow calculators.
///
/// Always excludes [TransactionDirection.transfer] (such as credit card bill
/// payments) from spend totals so spend is never double-counted.
abstract final class ExpenseSpendCalculator {
  /// Returns total debit spend in integer paise, excluding transfers,
  /// credits, refunds/reversals, failed attempts, upcoming reminders, and
  /// balance info alerts.
  static int computeTotalSpendPaise(Iterable<MoneyTransaction> transactions) {
    var total = 0;
    for (final txn in transactions) {
      if (txn.countsAsSpend) {
        total += txn.amountPaise;
      }
    }
    return total;
  }

  /// Returns total incoming credits (salary, P2P received, etc.) in paise.
  static int computeTotalCreditPaise(Iterable<MoneyTransaction> transactions) {
    var total = 0;
    for (final txn in transactions) {
      if (txn.direction == TransactionDirection.credit &&
          txn.kind == TransactionKind.credit) {
        total += txn.amountPaise;
      }
    }
    return total;
  }

  /// Returns total refunds and reversals in integer paise.
  static int computeTotalRefundsPaise(Iterable<MoneyTransaction> transactions) {
    var total = 0;
    for (final txn in transactions) {
      if (txn.kind == TransactionKind.refund ||
          txn.kind == TransactionKind.reversal) {
        total += txn.amountPaise;
      }
    }
    return total;
  }

  /// Returns total transfers (e.g. credit card bill payments, self-transfers)
  /// in integer paise, excluding failed/notTxn entries.
  static int computeTotalTransfersPaise(
      Iterable<MoneyTransaction> transactions) {
    var total = 0;
    for (final txn in transactions) {
      if (txn.direction == TransactionDirection.transfer &&
          txn.kind != TransactionKind.failed &&
          txn.kind != TransactionKind.notTxn &&
          txn.kind != TransactionKind.upcoming &&
          txn.kind != TransactionKind.balanceInfo) {
        total += txn.amountPaise;
      }
    }
    return total;
  }

  /// Returns net spend (gross debit spend minus refunds/reversals) in paise.
  static int computeNetSpendPaise(Iterable<MoneyTransaction> transactions) {
    return computeTotalSpendPaise(transactions) -
        computeTotalRefundsPaise(transactions);
  }

  /// Groups debit spend by `categoryId`, excluding transfers and non-spend entries.
  static Map<String, int> computeSpendByCategoryPaise(
    Iterable<MoneyTransaction> transactions,
  ) {
    final byCategory = <String, int>{};
    for (final txn in transactions) {
      if (!txn.countsAsSpend) continue;
      byCategory[txn.categoryId] =
          (byCategory[txn.categoryId] ?? 0) + txn.amountPaise;
    }
    return Map<String, int>.unmodifiable(byCategory);
  }

  /// Computes a full [ExpenseSummary] in one pass.
  static ExpenseSummary summarize(Iterable<MoneyTransaction> transactions) {
    var spend = 0;
    var credit = 0;
    var refunds = 0;
    var transfers = 0;
    var spendCount = 0;
    final byCategory = <String, int>{};

    for (final txn in transactions) {
      if (txn.countsAsSpend) {
        spend += txn.amountPaise;
        spendCount++;
        byCategory[txn.categoryId] =
            (byCategory[txn.categoryId] ?? 0) + txn.amountPaise;
      } else if (txn.direction == TransactionDirection.credit &&
          txn.kind == TransactionKind.credit) {
        credit += txn.amountPaise;
      } else if (txn.kind == TransactionKind.refund ||
          txn.kind == TransactionKind.reversal) {
        refunds += txn.amountPaise;
      } else if (txn.direction == TransactionDirection.transfer &&
          txn.kind != TransactionKind.failed &&
          txn.kind != TransactionKind.notTxn &&
          txn.kind != TransactionKind.upcoming &&
          txn.kind != TransactionKind.balanceInfo) {
        transfers += txn.amountPaise;
      }
    }

    return ExpenseSummary(
      totalSpendPaise: spend,
      totalCreditPaise: credit,
      totalRefundsPaise: refunds,
      totalTransfersPaise: transfers,
      netSpendPaise: spend - refunds,
      spendTransactionCount: spendCount,
      spendByCategoryPaise: Map<String, int>.unmodifiable(byCategory),
    );
  }
}

/// Integer-safe Indian Rupee formatting and decimal parsing utilities.
abstract final class MoneyFormat {
  /// Formats integer paise into Indian-grouped rupee string (e.g. `₹250`, `₹1,25,000.50`).
  static String formatPaise(
    int paise, {
    String symbol = '₹',
    bool showZeroDecimals = false,
  }) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final remPaise = absPaise % 100;

    final grouped = _formatIndianInt(rupees);
    final sign = isNegative ? '-' : '';
    if (remPaise == 0 && !showZeroDecimals) {
      return '$sign$symbol$grouped';
    }
    final decimals = remPaise.toString().padLeft(2, '0');
    return '$sign$symbol$grouped.$decimals';
  }

  /// Parses an amount string like `"1,250.50"` or `"250"` into exact integer paise.
  /// Returns `null` if [raw] is not a valid non-negative decimal number.
  static int? parseRupeesToPaise(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'[₹,\s]'), '')
        .replaceAll(RegExp(r'^(?:INR|Rs\.?)\s*', caseSensitive: false), '')
        .trim();
    if (cleaned.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2})\d*)?$').firstMatch(cleaned);
    if (match == null) return null;
    final whole = int.tryParse(match.group(1)!);
    if (whole == null) return null;
    final fracGroup = match.group(2);
    var frac = 0;
    if (fracGroup != null) {
      frac = int.parse(fracGroup.padRight(2, '0'));
    }
    return whole * 100 + frac;
  }

  static String _formatIndianInt(int value) {
    final s = value.toString();
    if (s.length <= 3) return s;
    final lastThree = s.substring(s.length - 3);
    var remaining = s.substring(0, s.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.add(remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.add(remaining);
    }
    return '${groups.reversed.join(',')},$lastThree';
  }
}

/// Canonical starter expense categories aligned across domain, data, and UI.
abstract final class StarterCategories {
  static const List<ExpenseCategory> defaults = <ExpenseCategory>[
    ExpenseCategory(
      id: 'food',
      name: 'Food',
      iconName: 'restaurant',
      colorValue: 0xFFE67E22,
      sortOrder: 0,
      isDefault: true,
    ),
    ExpenseCategory(
      id: 'travel',
      name: 'Travel',
      iconName: 'directions_car',
      colorValue: 0xFF2980B9,
      sortOrder: 1,
      isDefault: true,
    ),
    ExpenseCategory(
      id: 'bills',
      name: 'Bills',
      iconName: 'receipt_long',
      colorValue: 0xFF8E44AD,
      sortOrder: 2,
      isDefault: true,
    ),
    ExpenseCategory(
      id: 'shopping',
      name: 'Shopping',
      iconName: 'shopping_bag',
      colorValue: 0xFFD35400,
      sortOrder: 3,
      isDefault: true,
    ),
    ExpenseCategory(
      id: 'transfers',
      name: 'Transfers',
      iconName: 'swap_horiz',
      colorValue: 0xFF16A085,
      sortOrder: 4,
      isDefault: true,
    ),
    ExpenseCategory(
      id: 'other',
      name: 'Other',
      iconName: 'category',
      colorValue: 0xFF607D8B,
      sortOrder: 5,
      isDefault: true,
    ),
  ];
}

/// Canonical Indian bank, card, and UPI sender IDs for pre-filtering.
abstract final class StarterKnownSenders {
  static const List<KnownSender> defaults = <KnownSender>[
    KnownSender(
      id: 'hdfc',
      senderPattern: 'HDFCBK',
      bankOrBrandName: 'HDFC Bank',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'hdfc_card',
      senderPattern: 'HDFCCC',
      bankOrBrandName: 'HDFC Bank',
      defaultInstrument: Instrument.card,
    ),
    KnownSender(
      id: 'icici',
      senderPattern: 'ICICIB',
      bankOrBrandName: 'ICICI Bank',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'sbi',
      senderPattern: 'SBIINB',
      bankOrBrandName: 'SBI',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'sbi_upi',
      senderPattern: 'SBIUPI',
      bankOrBrandName: 'SBI',
      defaultInstrument: Instrument.upi,
    ),
    KnownSender(
      id: 'sbi_card',
      senderPattern: 'SBICRD',
      bankOrBrandName: 'SBI Card',
      defaultInstrument: Instrument.card,
    ),
    KnownSender(
      id: 'axis',
      senderPattern: 'AXISBK',
      bankOrBrandName: 'Axis Bank',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'kotak',
      senderPattern: 'KOTAKB',
      bankOrBrandName: 'Kotak Bank',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'yesbank',
      senderPattern: 'YESBNK',
      bankOrBrandName: 'Yes Bank',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'idfc',
      senderPattern: 'IDFCFB',
      bankOrBrandName: 'IDFC FIRST Bank',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'indusind',
      senderPattern: 'INDUSB',
      bankOrBrandName: 'IndusInd Bank',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'pnb',
      senderPattern: 'PNBSMS',
      bankOrBrandName: 'Punjab National Bank',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'bob',
      senderPattern: 'BOBSMS',
      bankOrBrandName: 'Bank of Baroda',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'federal',
      senderPattern: 'FEDBNK',
      bankOrBrandName: 'Federal Bank',
      defaultInstrument: Instrument.netbanking,
    ),
    KnownSender(
      id: 'rbl',
      senderPattern: 'RBLBNK',
      bankOrBrandName: 'RBL Bank',
      defaultInstrument: Instrument.card,
    ),
    KnownSender(
      id: 'amex',
      senderPattern: 'AMEXIN',
      bankOrBrandName: 'American Express',
      defaultInstrument: Instrument.card,
    ),
    KnownSender(
      id: 'paytm',
      senderPattern: 'PAYTMB',
      bankOrBrandName: 'Paytm',
      defaultInstrument: Instrument.upi,
    ),
    KnownSender(
      id: 'phonepe',
      senderPattern: 'PHONPE',
      bankOrBrandName: 'PhonePe',
      defaultInstrument: Instrument.upi,
    ),
    KnownSender(
      id: 'phonepe_alt',
      senderPattern: 'PHNEPE',
      bankOrBrandName: 'PhonePe',
      defaultInstrument: Instrument.upi,
    ),
    KnownSender(
      id: 'gpay',
      senderPattern: 'GPAY',
      bankOrBrandName: 'Google Pay',
      defaultInstrument: Instrument.upi,
    ),
    KnownSender(
      id: 'gpay_in',
      senderPattern: 'GPAYIN',
      bankOrBrandName: 'Google Pay',
      defaultInstrument: Instrument.upi,
    ),
    KnownSender(
      id: 'amazonpay',
      senderPattern: 'AMZPAY',
      bankOrBrandName: 'Amazon Pay',
      defaultInstrument: Instrument.wallet,
    ),
    KnownSender(
      id: 'cred',
      senderPattern: 'CREDIN',
      bankOrBrandName: 'CRED',
      defaultInstrument: Instrument.card,
    ),
  ];
}
