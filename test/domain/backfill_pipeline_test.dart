import 'package:flutter_test/flutter_test.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';
import 'package:scroll/src/domain/expense/backfill_pipeline.dart';
import 'package:scroll/src/domain/expense/extraction_engine.dart';
import 'package:scroll/src/domain/repositories/expense_repository.dart';
import 'package:scroll/src/domain/repositories/settings_repository.dart';
import 'package:scroll/src/domain/repositories/sms_repository.dart';

class _InMemorySmsRepo implements SmsRepository {
  _InMemorySmsRepo(this.messages);

  final List<SmsMessage> messages;
  final List<DateTime?> sinceSeen = <DateTime?>[];

  @override
  Future<List<SmsMessage>> queryMessagesForBackfill({
    DateTime? since,
    int page = 0,
    int pageSize = 100,
  }) async {
    if (page == 0) sinceSeen.add(since);
    final filtered = messages
        .where((m) => m.isIncoming && (since == null || !m.timestamp.isBefore(since)))
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final start = page * pageSize;
    if (start >= filtered.length) return const <SmsMessage>[];
    final end = (start + pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryExpenseRepo implements ExpenseRepository {
  final Map<String, MoneyTransaction> transactions = <String, MoneyTransaction>{};
  final Map<int, MoneySmsRecord> moneySms = <int, MoneySmsRecord>{};
  final List<Merchant> merchants = <Merchant>[];
  final List<ExpenseCategory> categories = List<ExpenseCategory>.from(
    StarterCategories.defaults,
  );
  final List<KnownSender> knownSenders = List<KnownSender>.from(
    StarterKnownSenders.defaults,
  );
  BackfillProgress progress = const BackfillProgress();

  @override
  Future<MoneyTransaction?> getTransactionById(String id) async =>
      transactions[id];

  @override
  Future<List<MoneyTransaction>> getTransactions({
    DateTime? from,
    DateTime? to,
    String? categoryId,
    TransactionDirection? direction,
    TransactionKind? kind,
    int limit = 200,
    int offset = 0,
  }) async {
    return transactions.values.toList();
  }

  @override
  Future<List<MoneyTransaction>> findTransactionsByRefId(String refId) async {
    final norm = refId.trim().toUpperCase();
    return transactions.values
        .where((t) => t.refId?.trim().toUpperCase() == norm)
        .toList();
  }

  @override
  Future<List<MoneyTransaction>> findCandidateTransactionsForFuzzyMatch({
    required int amountPaise,
    required TransactionDirection direction,
    required DateTime windowStart,
    required DateTime windowEnd,
  }) async {
    return transactions.values
        .where(
          (t) =>
              t.amountPaise == amountPaise &&
              t.direction == direction &&
              !t.txnTime.isBefore(windowStart) &&
              !t.txnTime.isAfter(windowEnd),
        )
        .toList();
  }

  @override
  Future<MoneyTransaction> saveTransaction(MoneyTransaction transaction) async {
    transactions[transaction.id] = transaction;
    return transaction;
  }

  @override
  Future<void> saveTransactions(List<MoneyTransaction> list) async {
    for (final t in list) {
      transactions[t.id] = t;
    }
  }

  @override
  Future<void> linkSmsToTransaction(String transactionId, int smsId) async {
    final existing = transactions[transactionId];
    if (existing != null && !existing.sourceSmsIds.contains(smsId)) {
      transactions[transactionId] = existing.copyWith(
        sourceSmsIds: <int>[...existing.sourceSmsIds, smsId]..sort(),
      );
    }
  }

  @override
  Future<List<MoneySmsRecord>> getMoneySms({
    MoneySmsStatus? status,
    int limit = 500,
    int offset = 0,
  }) async {
    final list = moneySms.values
        .where((r) => status == null || r.status == status)
        .toList();
    return list;
  }

  @override
  Future<MoneySmsRecord?> getMoneySmsById(int smsId) async => moneySms[smsId];

  @override
  Future<void> saveMoneySms(MoneySmsRecord record) async {
    moneySms[record.smsId] = record;
  }

  @override
  Future<void> saveMoneySmsBatch(List<MoneySmsRecord> records) async {
    for (final r in records) {
      moneySms[r.smsId] = r;
    }
  }

  @override
  Future<void> markSmsManuallyIncluded(int smsId) async {
    final existing = moneySms[smsId];
    if (existing != null) {
      moneySms[smsId] = existing.copyWith(manuallyIncluded: true);
    }
  }

  @override
  Future<List<ExpenseCategory>> getCategories() async => categories;

  @override
  Future<List<Merchant>> getMerchants() async => merchants;

  @override
  Future<List<KnownSender>> getKnownSenders() async => knownSenders;

  @override
  Future<KnownSender> saveKnownSender(KnownSender sender) async {
    knownSenders.removeWhere((s) => s.id == sender.id);
    knownSenders.add(sender);
    return sender;
  }

  @override
  Future<BackfillProgress> getBackfillProgress() async => progress;

  @override
  Future<Map<int, MoneySmsIndexEntry>> getMoneySmsIndex() async =>
      <int, MoneySmsIndexEntry>{
        for (final r in moneySms.values)
          r.smsId: MoneySmsIndexEntry(
            smsId: r.smsId,
            status: r.status,
            manuallyIncluded: r.manuallyIncluded,
            attemptCount: r.attemptCount,
          ),
      };

  @override
  Future<void> saveBackfillProgress(BackfillProgress p) async {
    progress = p;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemorySettingsRepo implements SettingsRepository {
  _InMemorySettingsRepo(this._settings);
  AppSettings _settings;

  @override
  Future<AppSettings> getSettings() async => _settings;

  @override
  Future<void> updateSettings(AppSettings settings) async {
    _settings = settings;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CountingExtractionEngine implements ExtractionEngine {
  _CountingExtractionEngine(this._inner);
  final ExtractionEngine _inner;
  final List<int> batchSizes = <int>[];
  int totalCalls = 0;

  @override
  AiEngineType get engineType => _inner.engineType;

  @override
  Future<List<ExtractionResult>> extractBatch(
    List<SmsMessage> batch, {
    AppSettings? settings,
  }) {
    totalCalls++;
    batchSizes.add(batch.length);
    return _inner.extractBatch(batch, settings: settings);
  }

  @override
  Future<ExtractionResult> extractSingle(
    SmsMessage sms, {
    AppSettings? settings,
  }) {
    totalCalls++;
    batchSizes.add(1);
    return _inner.extractSingle(sms, settings: settings);
  }
}

/// Engine whose behaviour per call is scripted by [onBatch].
class _ScriptedEngine implements ExtractionEngine {
  _ScriptedEngine(this.onBatch);
  final Future<List<ExtractionResult>> Function(List<SmsMessage> batch, int call)
      onBatch;
  final List<int> batchSizes = <int>[];
  int calls = 0;

  @override
  AiEngineType get engineType => AiEngineType.cloudflareWorkersAi;

  @override
  Future<List<ExtractionResult>> extractBatch(
    List<SmsMessage> batch, {
    AppSettings? settings,
  }) {
    calls++;
    batchSizes.add(batch.length);
    return onBatch(batch, calls);
  }

  @override
  Future<ExtractionResult> extractSingle(
    SmsMessage sms, {
    AppSettings? settings,
  }) async =>
      (await extractBatch(<SmsMessage>[sms], settings: settings)).single;
}

List<SmsMessage> _upiBatch(int count, DateTime base, {int startId = 1}) =>
    <SmsMessage>[
      for (var i = startId; i < startId + count; i++)
        _msg(
          i,
          'AD-HDFCBK',
          'Rs.${100 + i}.00 debited from A/C XX1234 to VPA swiggy@icici (UPI Ref No 4356${i.toString().padLeft(8, '0')}).',
          base.add(Duration(minutes: i)),
        ),
    ];

SmsMessage _msg(
  int id,
  String address,
  String body,
  DateTime ts,
) {
  return SmsMessage(
    id: id,
    threadId: id,
    address: address,
    body: body,
    timestamp: ts,
    isIncoming: true,
    status: SmsStatus.received,
  );
}

void main() {
  group('MerchantNormalizer & Notification Summary & SpendCalculator', () {
    test('normalizes SWIGGY*BLR and swiggy@icici to Swiggy (food)', () {
      const normalizer = MerchantNormalizer();

      final n1 = normalizer.normalize('SWIGGY*BLR');
      final n2 = normalizer.normalize('swiggy@icici');
      final n3 = normalizer.normalize('Uber India Systems');

      expect(n1.merchantId, 'swiggy');
      expect(n1.displayName, 'Swiggy');
      expect(n1.defaultCategoryId, 'food');

      expect(n2.merchantId, 'swiggy');
      expect(n2.displayName, 'Swiggy');
      expect(n2.defaultCategoryId, 'food');

      expect(n3.merchantId, 'uber');
      expect(n3.displayName, 'Uber');
      expect(n3.defaultCategoryId, 'travel');
    });

    test('formats live notification summary cleanly in Indian Rupees', () {
      final now = DateTime.utc(2026, 12, 22, 10, 0);
      final swiggyTxn = MoneyTransaction(
        id: 't1',
        kind: TransactionKind.debit,
        direction: TransactionDirection.debit,
        amountPaise: 25000,
        merchantDisplay: 'Swiggy',
        txnTime: now,
        createdAt: now,
        updatedAt: now,
      );
      expect(
        BackfillPipeline.formatNotificationSummary(swiggyTxn),
        '₹250 paid to Swiggy',
      );
      expect(MoneyFormat.formatPaise(1245000), '₹12,450');
      expect(MoneyFormat.formatPaise(25050), '₹250.50');
    });

    test('excludes TransactionDirection.transfer (CC bill payments) from spend totals',
        () {
      final now = DateTime.utc(2026, 12, 22);
      final txns = <MoneyTransaction>[
        MoneyTransaction(
          id: 'cc_spend',
          kind: TransactionKind.debit,
          direction: TransactionDirection.debit,
          amountPaise: 189900, // ₹1,899
          categoryId: 'shopping',
          txnTime: now,
          createdAt: now,
          updatedAt: now,
        ),
        MoneyTransaction(
          id: 'cc_bill_payment',
          kind: TransactionKind.debit,
          direction: TransactionDirection.transfer,
          amountPaise: 1245000, // ₹12,450 CC bill payment MUST NOT double count
          categoryId: 'transfers',
          txnTime: now,
          createdAt: now,
          updatedAt: now,
        ),
        MoneyTransaction(
          id: 'failed_txn',
          kind: TransactionKind.failed,
          direction: TransactionDirection.none,
          amountPaise: 349900,
          txnTime: now,
          createdAt: now,
          updatedAt: now,
        ),
        MoneyTransaction(
          id: 'refund_txn',
          kind: TransactionKind.refund,
          direction: TransactionDirection.credit,
          amountPaise: 64900,
          txnTime: now,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      final summary = ExpenseSpendCalculator.summarize(txns);
      expect(summary.totalSpendPaise, 189900);
      expect(summary.totalTransfersPaise, 1245000);
      expect(summary.totalRefundsPaise, 64900);
      expect(summary.netSpendPaise, 125000);
      expect(summary.spendByCategoryPaise, <String, int>{'shopping': 189900});
    });
  });

  group('BackfillPipeline orchestration', () {
    test(
        'runs full pipeline with dedupe, CC bill transfer exclusion, OTP/promo drop, and idempotent re-run',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10, 0);
      final messages = <SmsMessage>[
        // Personal chat (filtered out)
        _msg(
          101,
          '+919845098450',
          'Sent Rs 2,000 on UPI for society maintenance.',
          base.subtract(const Duration(hours: 4)),
        ),
        // Pure OTP with amount (filtered out)
        _msg(
          1101,
          'AD-HDFOTP',
          '618492 is the OTP for transaction of Rs.1,899.00 on HDFC Credit Card XX9087 at AMAZON PAY INDIA. Do not share OTP.',
          base.subtract(const Duration(hours: 3, minutes: 2)),
        ),
        // CC Spend: ₹1,899
        _msg(
          403,
          'AD-HDFCBK',
          'Alert: Spent Rs.1,899.00 on HDFC Bank Credit Card XX9087 at AMAZON PAY INDIA on 20-12-26. Avl Lmt Rs.1,42,101.00.',
          base.subtract(const Duration(hours: 3)),
        ),
        // CC Bill Payment: ₹12,450 (must be TransactionDirection.transfer, excluded from spend)
        _msg(
          402,
          'AD-HDFCBK',
          'Thank you! Payment of Rs.12,450.00 towards HDFC Credit Card XX9087 received on 19-12-26 via NetBanking from A/C XX1234. Ref NB88441200.',
          base.subtract(const Duration(hours: 2)),
        ),
        // Rule 1 pair: Swiggy ₹349 (HDFC + PhonePe sharing ref 435612987654)
        _msg(
          406,
          'AD-HDFCBK',
          'Rs.349.00 debited from A/C XX1234 on 22-12-26 to VPA swiggy@icici (UPI Ref No 435612987654). Avl Bal Rs.48,250.50 -HDFC Bank',
          base.subtract(const Duration(minutes: 60)),
        ),
        _msg(
          803,
          'AD-PHNEPE',
          'Paid ₹349.00 to Swiggy via PhonePe from HDFC Bank XX1234. UPI Transaction ID: 435612987654.',
          base.subtract(const Duration(minutes: 59)),
        ),
        // Rule 2 pair: Uber ₹285 (no ref, same account & merchant, 4 min apart)
        _msg(
          404,
          'AD-HDFCBK',
          'Amt of Rs 285.00 debited from HDFC Bank A/c XX1234 towards Uber India Systems on 21-12-26. Avl bal: Rs 46,599.50.',
          base.subtract(const Duration(minutes: 30)),
        ),
        _msg(
          801,
          'AD-PHNEPE',
          'Paid Rs 285 to Uber India Systems via PhonePe UPI from HDFC XX1234.',
          base.subtract(const Duration(minutes: 26)),
        ),
        // Bajaj loan promo & bill reminder (filtered out)
        _msg(
          1403,
          'AD-BAJAJF',
          'Reminder: Your Bajaj Finserv EMI Bill of Rs.4,200.00 is due on 28-12-26. Pay before due date to avoid late fee.',
          base.subtract(const Duration(minutes: 15)),
        ),
        _msg(
          1404,
          'AD-BAJAJF',
          'Congrats! Pre-approved Personal Loan of Rs.5,00,000 ready at 10.99% p.a.',
          base.subtract(const Duration(minutes: 10)),
        ),
      ];

      final smsRepo = _InMemorySmsRepo(messages);
      final expenseRepo = _InMemoryExpenseRepo();
      final settingsRepo = _InMemorySettingsRepo(
        const AppSettings(
          aiEngine: AiEngineType.demo,
          backfillDepth: BackfillDepth.allHistory,
          backfillBatchSize: 15,
        ),
      );
      final countingEngine =
          _CountingExtractionEngine(const CannedExtractionEngine());

      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
        engineResolver: (_) => countingEngine,
      );

      final progress = await pipeline.runBackfill();
      expect(progress.isCompleted, isTrue);
      expect(progress.isRunning, isFalse);
      expect(progress.extractedCount, 6);
      expect(progress.filteredOutCount, 4);
      expect(progress.mergedCount, 2);

      // Expected unique transactions: Amazon (1899), CC Bill (12450 transfer), Swiggy (349), Uber (285).
      final txns = expenseRepo.transactions.values.toList();
      expect(txns, hasLength(4));

      // Spend MUST exclude CC bill payment transfer (₹12,450):
      // 1899 + 349 + 285 = ₹2,533 -> 253300 paise.
      final totalSpend = ExpenseSpendCalculator.computeTotalSpendPaise(txns);
      expect(totalSpend, 253300);

      final swiggy = txns.firstWhere((t) => t.merchantId == 'swiggy');
      expect(swiggy.merchantDisplay, 'Swiggy');
      expect(swiggy.categoryId, 'food');
      expect(swiggy.sourceSmsIds, <int>[406, 803]);

      final uber = txns.firstWhere((t) => t.merchantId == 'uber');
      expect(uber.merchantDisplay, 'Uber');
      expect(uber.categoryId, 'travel');
      expect(uber.sourceSmsIds, <int>[404, 801]);

      final ccBill =
          txns.firstWhere((t) => t.direction == TransactionDirection.transfer);
      expect(ccBill.amountPaise, 1245000);
      expect(ccBill.categoryId, 'transfers');

      // Re-running backfill must be completely idempotent (0 new AI calls, same 4 txns).
      final callsBefore = countingEngine.totalCalls;
      final secondProgress = await pipeline.runBackfill();
      expect(secondProgress.isCompleted, isTrue);
      expect(countingEngine.totalCalls, callsBefore);
      expect(expenseRepo.transactions.length, 4);
    });

    test('pauses cleanly mid-backfill and resumes remaining batches without duplicates',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10, 0);
      // 15 candidate money SMS, batchSize=5 -> 3 batches (max allowed is 8).
      final messages = <SmsMessage>[
        for (var i = 1; i <= 15; i++)
          _msg(
            i,
            'AD-HDFCBK',
            'Rs.${100 + i}.00 debited from A/C XX1234 to VPA swiggy@icici (UPI Ref No 4356000000${i.toString().padLeft(2, '0')}).',
            base.add(Duration(minutes: i)),
          ),
      ];

      final smsRepo = _InMemorySmsRepo(messages);
      final expenseRepo = _InMemoryExpenseRepo();
      final settingsRepo = _InMemorySettingsRepo(
        const AppSettings(
          aiEngine: AiEngineType.demo,
          backfillBatchSize: 5,
        ),
      );
      final countingEngine =
          _CountingExtractionEngine(const CannedExtractionEngine());

      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
        engineResolver: (_) => countingEngine,
      );

      // Cancel right after the first batch completes.
      final pausedProgress = await pipeline.runBackfill(
        onProgress: (p) {
          if (p.extractedCount >= 5) {
            pipeline.cancel();
          }
        },
      );

      expect(pausedProgress.isCompleted, isFalse);
      expect(pausedProgress.extractedCount, 5);
      expect(expenseRepo.transactions.length, 5);

      // Resume: should extract only the remaining 10 SMS.
      final resumedProgress = await pipeline.runBackfill();
      expect(resumedProgress.isCompleted, isTrue);
      expect(resumedProgress.extractedCount, 15);
      expect(expenseRepo.transactions.length, 15);
      expect(countingEngine.batchSizes, <int>[5, 5, 5]);
    });

    test('processLiveSms uses batch size 1 and addMissedSms overrides personal filter',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10, 0);
      final smsRepo = _InMemorySmsRepo(const <SmsMessage>[]);
      final expenseRepo = _InMemoryExpenseRepo();
      final settingsRepo = _InMemorySettingsRepo(
        const AppSettings(aiEngine: AiEngineType.demo),
      );
      final countingEngine =
          _CountingExtractionEngine(const CannedExtractionEngine());

      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
        engineResolver: (_) => countingEngine,
      );

      final liveSms = _msg(
        9001,
        'AD-HDFCBK',
        'Rs.250.00 debited from A/C XX1234 to VPA swiggy@icici (UPI Ref No 998877665544).',
        base,
      );
      final liveOutcome = await pipeline.processLiveSms(liveSms);
      expect(liveOutcome.transaction, isNotNull);
      expect(liveOutcome.notificationSummary, '₹250 paid to Swiggy');
      expect(countingEngine.batchSizes, <int>[1]);

      // Personal SMS filtered automatically, then added via "Missed one? Add it".
      final missedPersonal = _msg(
        9002,
        '+919820112233',
        'Paid Rs 420.00 to Uber for airport cab',
        base.add(const Duration(minutes: 5)),
      );
      final autoSkipped = await pipeline.processLiveSms(missedPersonal);
      expect(autoSkipped.smsRecord.status, MoneySmsStatus.filteredOut);
      expect(autoSkipped.transaction, isNull);

      final manualOutcome = await pipeline.addMissedSms(missedPersonal);
      expect(manualOutcome.smsRecord.status, MoneySmsStatus.extracted);
      expect(manualOutcome.smsRecord.manuallyIncluded, isTrue);
      expect(manualOutcome.transaction, isNotNull);
      expect(manualOutcome.transaction!.amountPaise, 42000);
      expect(manualOutcome.transaction!.merchantDisplay, 'Uber');
    });

    test('respects BackfillDepth.last12Months filter while defaulting to allHistory',
        () async {
      final now = DateTime.now().toUtc();
      final recentSms = _msg(
        1,
        'AD-HDFCBK',
        'Rs.500.00 debited from A/C XX1234 to VPA swiggy@icici (UPI Ref No 111122223333).',
        now.subtract(const Duration(days: 10)),
      );
      final oldSms = _msg(
        2,
        'AD-HDFCBK',
        'Rs.900.00 debited from A/C XX1234 to VPA zomato@hdfcbank (UPI Ref No 444455556666).',
        now.subtract(const Duration(days: 500)),
      );

      final smsRepo = _InMemorySmsRepo(<SmsMessage>[recentSms, oldSms]);
      final expenseRepo = _InMemoryExpenseRepo();
      final settingsRepo = _InMemorySettingsRepo(
        const AppSettings(
          aiEngine: AiEngineType.demo,
          backfillDepth: BackfillDepth.last12Months,
        ),
      );

      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
      );

      expect(const AppSettings().backfillDepth, BackfillDepth.allHistory);

      final progress = await pipeline.runBackfill();
      expect(progress.extractedCount, 1);
      expect(expenseRepo.transactions.length, 1);
      expect(expenseRepo.transactions.values.single.amountPaise, 50000);
    });

    test(
        'extractStandaloneForSplit splits secondary and primary SMS without re-merging or overwriting parent',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10, 0);
      final hdfcSms = _msg(
        406,
        'AD-HDFCBK',
        'Rs.349.00 debited from A/C XX1234 on 22-12-26 to VPA swiggy@icici (UPI Ref No 435612987654). Avl Bal Rs.48,250.50 -HDFC Bank',
        base,
      );
      final phonePeSms = _msg(
        803,
        'AD-PHNEPE',
        'Paid ₹349.00 to Swiggy via PhonePe from HDFC Bank XX1234. UPI Transaction ID: 435612987654.',
        base.add(const Duration(minutes: 1)),
      );

      final smsRepo = _InMemorySmsRepo(<SmsMessage>[hdfcSms, phonePeSms]);
      final expenseRepo = _InMemoryExpenseRepo();
      final settingsRepo = _InMemorySettingsRepo(
        const AppSettings(aiEngine: AiEngineType.demo),
      );

      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
      );

      await pipeline.runBackfill();
      expect(expenseRepo.transactions.length, 1);
      final merged = expenseRepo.transactions.values.single;
      expect(merged.id, 'txn_sms_406');
      expect(merged.sourceSmsIds, <int>[406, 803]);

      // Split secondary SMS 803: must NOT merge back into txn_sms_406 even though refId matches!
      await expenseRepo.saveTransaction(
        merged.copyWith(sourceSmsIds: <int>[406]),
      );
      final splitSecondary = await pipeline.extractStandaloneForSplit(
        phonePeSms,
        parentTransactionId: merged.id,
      );
      expect(splitSecondary.transaction, isNotNull);
      expect(splitSecondary.wasMerged, isFalse);
      expect(splitSecondary.transaction!.id, 'txn_sms_803');
      expect(splitSecondary.transaction!.sourceSmsIds, <int>[803]);
      expect(expenseRepo.transactions.length, 2);
      expect(expenseRepo.transactions['txn_sms_406']!.sourceSmsIds, <int>[406]);

      // Now verify splitting the primary SMS ID (when parentTransactionId == 'txn_sms_406')
      // does NOT overwrite the remaining parent transaction.
      await expenseRepo.saveTransaction(
        merged.copyWith(sourceSmsIds: <int>[803]),
      );
      final splitPrimary = await pipeline.extractStandaloneForSplit(
        hdfcSms,
        parentTransactionId: merged.id,
      );
      expect(splitPrimary.transaction, isNotNull);
      expect(splitPrimary.transaction!.id, 'txn_sms_406_split_406');
      expect(splitPrimary.transaction!.sourceSmsIds, <int>[406]);
      expect(expenseRepo.transactions['txn_sms_406']!.sourceSmsIds, <int>[803]);
    });

    test(
        'addMissedSms persists user-added KnownSender for unrecognized non-personal headers',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10, 0);
      final smsRepo = _InMemorySmsRepo(const <SmsMessage>[]);
      final expenseRepo = _InMemoryExpenseRepo();
      final settingsRepo = _InMemorySettingsRepo(
        const AppSettings(aiEngine: AiEngineType.demo),
      );

      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
      );

      final customBankSms = _msg(
        9100,
        'AX-NEWBNK',
        'Rs.750.00 debited from A/C XX4321 towards Cafe Coffee Day.',
        base,
      );
      final outcome = await pipeline.addMissedSms(customBankSms);
      expect(outcome.transaction, isNotNull);
      expect(
        expenseRepo.knownSenders.any(
          (s) => s.senderPattern == 'NEWBNK' && s.isUserAdded && s.isEnabled,
        ),
        isTrue,
      );

      // Personal 10-digit numbers must NOT be added to known_senders.
      final countAfterHeader = expenseRepo.knownSenders.length;
      final personalSms = _msg(
        9101,
        '+919820112233',
        'Paid Rs 300.00 to Swiggy',
        base.add(const Duration(minutes: 2)),
      );
      await pipeline.addMissedSms(personalSms);
      expect(expenseRepo.knownSenders.length, countAfterHeader);
    });

    test(
        'coalesces concurrent runBackfill calls and preserves progress totals on empty re-scan',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10, 0);
      final messages = <SmsMessage>[
        _msg(
          1,
          'AD-HDFCBK',
          'Rs.349.00 debited from A/C XX1234 to VPA swiggy@icici (UPI Ref No 435612987654).',
          base,
        ),
        _msg(
          2,
          'AX-MYNTRA',
          'Flat 60% OFF on Roadster! Use code EORS60.',
          base.add(const Duration(minutes: 5)),
        ),
      ];

      final smsRepo = _InMemorySmsRepo(messages);
      final expenseRepo = _InMemoryExpenseRepo();
      final settingsRepo = _InMemorySettingsRepo(
        const AppSettings(aiEngine: AiEngineType.demo),
      );
      final countingEngine =
          _CountingExtractionEngine(const CannedExtractionEngine());

      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
        engineResolver: (_) => countingEngine,
      );

      // Launch two overlapping runBackfill calls concurrently.
      final results = await Future.wait(<Future<BackfillProgress>>[
        pipeline.runBackfill(),
        pipeline.runBackfill(),
      ]);

      expect(countingEngine.totalCalls, 1);
      expect(results[0].processedSms, 2);
      expect(results[0].totalCandidateSms, 2);
      expect(results[1].processedSms, 2);

      // Re-scanning when nothing new is pending must preserve prior totals (not reset to 0).
      final rescan = await pipeline.runBackfill();
      expect(rescan.isCompleted, isTrue);
      expect(rescan.totalCandidateSms, 2);
      expect(rescan.processedSms, 2);
      expect(rescan.extractedCount, 1);
      expect(rescan.filteredOutCount, 1);
      expect(countingEngine.totalCalls, 1);
    });
  });

  group('Backfill fixes: resume, quota, truncation, default engine', () {
    const canned = CannedExtractionEngine();
    const demoSettings = AppSettings(
      aiEngine: AiEngineType.cloudflareWorkersAi,
      backfillBatchSize: 5,
    );

    test('quota stop keeps the batch queued, pauses until reset, then resumes',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10);
      final smsRepo = _InMemorySmsRepo(_upiBatch(10, base));
      final expenseRepo = _InMemoryExpenseRepo();
      final reset = DateTime.now().toUtc().add(const Duration(hours: 3));
      var quotaHit = true;
      final engine = _ScriptedEngine((batch, call) async {
        if (call == 2 && quotaHit) {
          throw ExtractionRetryLaterException(
            'limit',
            reason: RetryLaterReason.quota,
            retryAfter: reset,
          );
        }
        return canned.extractBatch(batch);
      });
      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: _InMemorySettingsRepo(demoSettings),
        engineResolver: (_) => engine,
      );

      final stopped = await pipeline.runBackfill();
      expect(stopped.isCompleted, isFalse);
      expect(stopped.pausedUntil, reset);
      expect(stopped.currentBatchInfo, contains('daily AI limit'));
      expect(expenseRepo.transactions.length, 5);
      // Second batch was NOT marked failed: no record at all, so it's queued.
      expect(
        expenseRepo.moneySms.values.where((r) => r.status == MoneySmsStatus.failed),
        isEmpty,
      );
      expect(expenseRepo.moneySms.length, 5);

      // Launching again before the reset makes zero AI calls.
      final callsBefore = engine.calls;
      await pipeline.runBackfill();
      expect(engine.calls, callsBefore);

      // After the reset it picks up only the remaining 5.
      quotaHit = false;
      expenseRepo.progress = expenseRepo.progress.copyWith(
        pausedUntil: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
      );
      final done = await pipeline.runBackfill();
      expect(done.isCompleted, isTrue);
      expect(done.pausedUntil, isNull);
      expect(expenseRepo.transactions.length, 10);
      expect(engine.batchSizes.last, 5);
    });

    test('truncated JSON splits the batch instead of failing all of it',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10);
      final smsRepo = _InMemorySmsRepo(_upiBatch(8, base));
      final expenseRepo = _InMemoryExpenseRepo();
      final engine = _ScriptedEngine((batch, call) async {
        if (batch.length > 2) {
          throw const ExtractionTruncatedException('cut off');
        }
        return canned.extractBatch(batch);
      });
      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: _InMemorySettingsRepo(
          demoSettings.copyWith(backfillBatchSize: 8),
        ),
        engineResolver: (_) => engine,
      );

      final progress = await pipeline.runBackfill();
      expect(progress.isCompleted, isTrue);
      expect(progress.failedCount, 0);
      expect(expenseRepo.transactions.length, 8);
      // 8 -> 4+4 -> 2+2+2+2
      expect(engine.batchSizes, <int>[8, 4, 2, 2, 4, 2, 2]);
    });

    test('failed SMS retry at most 3 times, then are left alone', () async {
      final base = DateTime.utc(2026, 12, 22, 10);
      final smsRepo = _InMemorySmsRepo(_upiBatch(2, base));
      final expenseRepo = _InMemoryExpenseRepo();
      final engine = _ScriptedEngine((batch, call) async {
        throw const ExtractionException('model said nonsense');
      });
      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: _InMemorySettingsRepo(demoSettings),
        engineResolver: (_) => engine,
      );

      for (var i = 0; i < 5; i++) {
        await pipeline.runBackfill();
      }
      expect(engine.calls, BackfillPipeline.maxExtractionAttempts);
      expect(
        expenseRepo.moneySms.values.map((r) => r.attemptCount).toSet(),
        <int>{BackfillPipeline.maxExtractionAttempts},
      );
    });

    test('later runs scan only from the watermark and never resend old SMS',
        () async {
      final base = DateTime.utc(2026, 12, 1, 10);
      final smsRepo = _InMemorySmsRepo(_upiBatch(12, base));
      final expenseRepo = _InMemoryExpenseRepo();
      final engine = _ScriptedEngine((b, _) => canned.extractBatch(b));
      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: _InMemorySettingsRepo(demoSettings),
        engineResolver: (_) => engine,
      );

      final first = await pipeline.runBackfill();
      expect(first.isCompleted, isTrue);
      expect(smsRepo.sinceSeen.single, isNull); // full scan
      final newest = base.add(const Duration(minutes: 12));
      expect(first.scanWatermark, newest);
      final callsAfterFirst = engine.calls;

      // A new SMS arrives later.
      smsRepo.messages.addAll(
        _upiBatch(1, base.add(const Duration(days: 3)), startId: 50),
      );
      final second = await pipeline.runBackfill();
      expect(second.isCompleted, isTrue);
      expect(
        smsRepo.sinceSeen.last,
        newest.subtract(BackfillPipeline.watermarkOverlap),
      );
      expect(engine.calls, callsAfterFirst + 1);
      expect(engine.batchSizes.last, 1);
      expect(expenseRepo.transactions.length, 13);
      // Counters restart per completed run instead of growing forever.
      expect(second.totalCandidateSms, 1);
    });

    test('AI engine without Cloudflare creds waits instead of using regex',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10);
      final smsRepo = _InMemorySmsRepo(_upiBatch(3, base));
      final expenseRepo = _InMemoryExpenseRepo();
      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: _InMemorySettingsRepo(const AppSettings()),
      );

      final progress = await pipeline.runBackfill();
      expect(progress.isCompleted, isFalse);
      expect(progress.currentBatchInfo, contains('Cloudflare'));
      expect(expenseRepo.transactions, isEmpty);
      expect(
        expenseRepo.moneySms.values.where((r) => r.status == MoneySmsStatus.failed),
        isEmpty,
      );
    });

    test('without Cloudflare creds every money SMS is queued as pending',
        () async {
      final base = DateTime.utc(2026, 12, 22, 10);
      final expenseRepo = _InMemoryExpenseRepo();
      final pipeline = BackfillPipeline(
        smsRepository: _InMemorySmsRepo(_upiBatch(45, base)),
        expenseRepository: expenseRepo,
        settingsRepository: _InMemorySettingsRepo(demoSettings),
      );

      await pipeline.runBackfill();
      expect(expenseRepo.moneySms.length, 45);
      expect(
        expenseRepo.moneySms.values.map((r) => r.status).toSet(),
        <MoneySmsStatus>{MoneySmsStatus.pending},
      );
      expect(expenseRepo.moneySms.values.map((r) => r.attemptCount).toSet(), <int>{0});
    });

    test('live SMS during quota is queued as pending, not failed', () async {
      final base = DateTime.utc(2026, 12, 22, 10);
      final expenseRepo = _InMemoryExpenseRepo();
      final engine = _ScriptedEngine((batch, call) async {
        throw ExtractionRetryLaterException(
          'limit',
          reason: RetryLaterReason.quota,
          retryAfter: DateTime.now().toUtc().add(const Duration(hours: 1)),
        );
      });
      final pipeline = BackfillPipeline(
        smsRepository: _InMemorySmsRepo(const <SmsMessage>[]),
        expenseRepository: expenseRepo,
        settingsRepository: _InMemorySettingsRepo(demoSettings),
        engineResolver: (_) => engine,
      );
      final outcome = await pipeline.processLiveSms(_upiBatch(1, base).single);
      expect(outcome.smsRecord.status, MoneySmsStatus.pending);
      expect(outcome.smsRecord.attemptCount, 0);
      expect(expenseRepo.progress.pausedUntil, isNotNull);
    });
  });
}
