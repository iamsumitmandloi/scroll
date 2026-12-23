import '../entities/expense_entities.dart';

/// Domain contract for persisted transactions, money SMS states, merchants,
/// categories, known senders, and resumable backfill progress.
abstract interface class ExpenseRepository {
  /// Watches transactions matching optional filters, newest first.
  Stream<List<MoneyTransaction>> watchTransactions({
    DateTime? from,
    DateTime? to,
    String? categoryId,
    TransactionDirection? direction,
    TransactionKind? kind,
  });

  /// Fetches transactions matching optional filters with pagination, newest first.
  Future<List<MoneyTransaction>> getTransactions({
    DateTime? from,
    DateTime? to,
    String? categoryId,
    TransactionDirection? direction,
    TransactionKind? kind,
    int limit = 200,
    int offset = 0,
  });

  /// Fetches a transaction by its ID, or `null` if not found.
  Future<MoneyTransaction?> getTransactionById(String id);

  /// Looks up existing transactions sharing an exact reference ID (`ref_id`).
  Future<List<MoneyTransaction>> findTransactionsByRefId(String refId);

  /// Looks up transactions with matching [amountPaise] and [direction] within
  /// `[windowStart, windowEnd]` for Rule 2 fuzzy deduplication.
  Future<List<MoneyTransaction>> findCandidateTransactionsForFuzzyMatch({
    required int amountPaise,
    required TransactionDirection direction,
    required DateTime windowStart,
    required DateTime windowEnd,
  });

  /// Inserts or updates a [MoneyTransaction] and its `sourceSmsIds`.
  Future<MoneyTransaction> saveTransaction(MoneyTransaction transaction);

  /// Batch-inserts or updates multiple transactions atomically.
  Future<void> saveTransactions(List<MoneyTransaction> transactions);

  /// Deletes a transaction and its source links.
  Future<void> deleteTransaction(String transactionId);

  /// Associates an additional [smsId] with an existing [transactionId].
  Future<void> linkSmsToTransaction(String transactionId, int smsId);

  /// Removes the association between [smsId] and [transactionId].
  Future<void> unlinkSmsFromTransaction(String transactionId, int smsId);

  /// Watches `money_sms` processing records, optionally filtered by [status].
  Stream<List<MoneySmsRecord>> watchMoneySms({MoneySmsStatus? status});

  /// Lists `money_sms` processing records, optionally filtered by [status].
  Future<List<MoneySmsRecord>> getMoneySms({
    MoneySmsStatus? status,
    int limit = 500,
    int offset = 0,
  });

  /// Returns status info (no bodies) for EVERY `money_sms` row, keyed by SMS id.
  /// Backfill uses this to skip SMS that were already processed.
  Future<Map<int, MoneySmsIndexEntry>> getMoneySmsIndex();

  /// Money SMS eligible for cloud sync that haven't been uploaded yet,
  /// oldest first. Only rows that got past the money filter (extracted, failed,
  /// rejected by the AI, or still queued for it); never rows the filter dropped
  /// (personal chats, OTPs, promos).
  Future<List<MoneySmsRecord>> getUnsyncedMoneySms({int limit = 100});

  /// Marks rows as uploaded to the cloud sync.
  Future<void> markMoneySmsSynced(List<int> smsIds, DateTime syncedAt);

  /// Fetches the `money_sms` record for [smsId], or `null` if unprocessed.
  Future<MoneySmsRecord?> getMoneySmsById(int smsId);

  /// Saves or updates a single `money_sms` record.
  Future<void> saveMoneySms(MoneySmsRecord record);

  /// Batch-saves `money_sms` records.
  Future<void> saveMoneySmsBatch(List<MoneySmsRecord> records);

  /// Marks a previously filtered-out/untracked SMS for manual inclusion ("Missed one? Add it").
  Future<void> markSmsManuallyIncluded(int smsId);

  /// Watches all expense categories ordered by `sortOrder`.
  Stream<List<ExpenseCategory>> watchCategories();

  /// Fetches all expense categories ordered by `sortOrder`.
  Future<List<ExpenseCategory>> getCategories();

  /// Creates or updates a category.
  Future<ExpenseCategory> saveCategory(ExpenseCategory category);

  /// Deletes a category by [categoryId].
  Future<void> deleteCategory(String categoryId);

  /// Fetches all known merchant normalizations.
  Future<List<Merchant>> getMerchants();

  /// Finds a merchant matching [rawMerchant] by ID, display name, or alias.
  Future<Merchant?> findMerchantByAlias(String rawMerchant);

  /// Creates or updates a merchant normalization entry.
  Future<Merchant> saveMerchant(Merchant merchant);

  /// Fetches all configured bank/UPI/card sender rules.
  Future<List<KnownSender>> getKnownSenders();

  /// Creates or updates a known sender rule.
  Future<KnownSender> saveKnownSender(KnownSender sender);

  /// Deletes a known sender rule by [senderId].
  Future<void> deleteKnownSender(String senderId);

  /// Loads the latest persisted backfill checkpoint.
  Future<BackfillProgress> getBackfillProgress();

  /// Watches backfill progress updates.
  Stream<BackfillProgress> watchBackfillProgress();

  /// Persists the backfill checkpoint.
  Future<void> saveBackfillProgress(BackfillProgress progress);

  /// Clears extracted transactions and money SMS audit state (preserving default seeds).
  Future<void> resetAllExpenseData();
}
