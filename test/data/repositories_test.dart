import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:scroll/src/data/db/app_database.dart';
import 'package:scroll/src/data/repositories/expense_repository_impl.dart';
import 'package:scroll/src/data/repositories/settings_repository_impl.dart';
import 'package:scroll/src/data/repositories/sms_repository_impl.dart';
import 'package:scroll/src/data/sources/fake_sms_source.dart';
import 'package:scroll/src/data/sources/sms_data_source.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';
import 'package:scroll/src/domain/expense/backfill_pipeline.dart';
import 'package:scroll/src/domain/expense/extraction_engine.dart';

class _MockSmsDataSource extends Mock implements SmsDataSource {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SmsRepositoryImpl (Drift + FakeSmsSource)', () {
    late AppDatabase db;
    late FakeSmsSource source;
    late SmsRepositoryImpl repo;
    final anchor = DateTime(2026, 12, 22, 12, 0);

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      source = FakeSmsSource(bundle: rootBundle, clock: () => anchor);
      repo = SmsRepositoryImpl(
        source: source,
        database: db,
        clock: () => anchor,
      );
      await repo.refresh();
    });

    tearDown(() async {
      await repo.dispose();
      await source.dispose();
      await db.close();
    });

    test('filters threads by auto-tabs, pin, archive, label, and block pattern',
        () async {
      final allThreads = await repo.getThreads(tab: SmsTab.all);
      expect(allThreads.length, 14);
      expect(allThreads.take(2).every((t) => t.isPinned), isTrue);

      final otpThreads = await repo.getThreads(tab: SmsTab.otp);
      expect(
        otpThreads.map((t) => t.address),
        containsAll(<String>['JM-SWIGGY', 'AD-HDFOTP', 'AD-UIDAI']),
      );

      final txnThreads = await repo.getThreads(tab: SmsTab.transactions);
      expect(
        txnThreads.map((t) => t.address),
        containsAll(<String>['AD-HDFCBK', 'VM-ICICIB', 'AX-SBIINB', 'JD-AXISBK']),
      );

      // Archive thread 13 and verify exclusion unless includeArchived: true.
      await repo.setThreadArchived(13, true);
      final activeAfterArchive = await repo.getThreads();
      expect(activeAfterArchive.any((t) => t.threadId == 13), isFalse);
      final withArchived = await repo.getThreads(includeArchived: true);
      expect(withArchived.any((t) => t.threadId == 13 && t.isArchived), isTrue);

      // Block AD-BAJAJF via wildcard pattern and verify it disappears.
      await repo.blockSender(
        BlockedSenderPattern.fromWildcard(
          id: 'blk_bajaj',
          wildcardPattern: 'AD-BAJAJ*',
          createdAt: anchor,
        ),
      );
      final afterBlock = await repo.getThreads(includeArchived: true);
      expect(afterBlock.any((t) => t.address == 'AD-BAJAJF'), isFalse);

      // Labels CRUD + assignment + delete cleanup.
      final label = MessageLabel(
        id: 'lbl_receipts',
        name: 'Receipts',
        colorValue: 0xFF1E88E5,
        createdAt: anchor,
      );
      await repo.saveLabel(label);
      await repo.assignLabelToThread(4, label.id);
      final labeledThreads = await repo.getThreads(labelId: label.id);
      expect(labeledThreads.map((t) => t.threadId), equals(<int>[4]));

      await repo.setMessageStarred(406, true);
      final starredSearch = await repo.searchMessages(
        const SmsSearchQuery(starredOnly: true),
      );
      expect(starredSearch.map((m) => m.id), equals(<int>[406]));

      await repo.deleteLabel(label.id);
      expect(await repo.getThreads(labelId: label.id), isEmpty);
    });

    test('performs FTS5 search with sender, tab, and OTP filters', () async {
      final swiggyResults = await repo.searchMessages(
        const SmsSearchQuery(query: 'swiggy'),
      );
      expect(swiggyResults, isNotEmpty);

      final otpSwiggy = await repo.searchMessages(
        const SmsSearchQuery(query: 'swiggy', hasOtpOnly: true),
      );
      expect(otpSwiggy.length, 1);
      expect(otpSwiggy.first.otpCode, '482910');

      final senderFiltered = await repo.searchMessages(
        const SmsSearchQuery(sender: 'HDFCBK'),
      );
      expect(senderFiltered, isNotEmpty);
      expect(
        senderFiltered.every((m) => m.address.contains('HDFCBK')),
        isTrue,
      );
    });

    test(
        'persists scheduled SMS across repo/DB reload, reflects in existing threads, and dispatches overdue messages',
        () async {
      final scheduledTime = anchor.add(const Duration(minutes: 30));
      final scheduled = await repo.sendSms(
        address: '+919820112233',
        body: 'See you tomorrow!',
        subscriptionId: 1,
        scheduledAt: scheduledTime,
      );
      expect(scheduled.status, SmsStatus.scheduled);
      expect(scheduled.threadId, 1);

      final threads1 = await repo.getThreads();
      final thread1 = threads1.firstWhere((t) => t.threadId == 1);
      expect(thread1.snippet, 'See you tomorrow!');
      expect(thread1.lastMessageAt, scheduledTime);
      expect(thread1.messageCount, 5);

      final rows = await db.select(db.scheduledMessages).get();
      expect(rows, hasLength(1));

      // Dispose repo without closing DB, then reload repo2 still before due time.
      await repo.dispose();
      final repo2 = SmsRepositoryImpl(
        source: source,
        database: db,
        clock: () => anchor.add(const Duration(minutes: 10)),
      );

      final restoredMsgs = await repo2.getMessages(1);
      expect(
        restoredMsgs.any(
          (m) => m.id == scheduled.id && m.status == SmsStatus.scheduled,
        ),
        isTrue,
      );
      final threads2 = await repo2.getThreads();
      expect(
        threads2.firstWhere((t) => t.threadId == 1).snippet,
        'See you tomorrow!',
      );

      // Schedule a second SMS then delete it; verify DB cleanup.
      final toCancel = await repo2.sendSms(
        address: '+919820112233',
        body: 'Cancel me',
        scheduledAt: anchor.add(const Duration(minutes: 45)),
      );
      expect((await db.select(db.scheduledMessages).get()), hasLength(2));
      await repo2.deleteMessage(toCancel.id);
      expect((await db.select(db.scheduledMessages).get()), hasLength(1));

      await repo2.dispose();

      // Reopen repo3 after scheduledTime has elapsed -> overdue message dispatches.
      final repo3 = SmsRepositoryImpl(
        source: source,
        database: db,
        clock: () => anchor.add(const Duration(minutes: 35)),
      );
      await repo3.refresh();
      expect(await db.select(db.scheduledMessages).get(), isEmpty);

      final afterDispatch = await repo3.getMessages(1);
      expect(
        afterDispatch.any(
          (m) =>
              m.body == 'See you tomorrow!' && m.status == SmsStatus.sent,
        ),
        isTrue,
      );
      await repo3.dispose();
    });

    test(
        'forwards watchRoleChanged() and uses _messageCache without redundant source.getMessageById during FTS5 search',
        () async {
      final mockDb = AppDatabase(NativeDatabase.memory());
      final mockSource = _MockSmsDataSource();
      final incomingCtrl = StreamController<SmsMessage>.broadcast();
      final statusCtrl = StreamController<SmsSendStatusUpdate>.broadcast();
      final roleCtrl = StreamController<bool>.broadcast();
      final composeCtrl = StreamController<ComposeTarget>.broadcast();

      when(() => mockSource.watchIncomingSms())
          .thenAnswer((_) => incomingCtrl.stream);
      when(() => mockSource.watchSendStatus())
          .thenAnswer((_) => statusCtrl.stream);
      when(() => mockSource.watchRoleChanged())
          .thenAnswer((_) => roleCtrl.stream);
      when(() => mockSource.watchComposeRequests())
          .thenAnswer((_) => composeCtrl.stream);
      when(
        () => mockSource.getThreads(
          page: any(named: 'page'),
          pageSize: any(named: 'pageSize'),
        ),
      ).thenAnswer((inv) async {
        final page = inv.namedArguments[#page] as int;
        if (page > 0) return const <SmsThread>[];
        return <SmsThread>[
          SmsThread(
            threadId: 10,
            address: 'AD-HDFCBK',
            snippet: 'Rs.500 spent at Starbucks',
            lastMessageAt: anchor,
          ),
        ];
      });
      when(
        () => mockSource.getMessages(
          10,
          page: any(named: 'page'),
          pageSize: any(named: 'pageSize'),
        ),
      ).thenAnswer(
        (_) async => <SmsMessage>[
          SmsMessage(
            id: 9001,
            threadId: 10,
            address: 'AD-HDFCBK',
            body: 'Rs.500 spent at Starbucks Ref 112233',
            timestamp: anchor,
            isIncoming: false,
            status: SmsStatus.sending,
          ),
        ],
      );

      final mockRepo = SmsRepositoryImpl(
        source: mockSource,
        database: mockDb,
        clock: () => anchor,
      );

      final roleEvents = <bool>[];
      final roleSub = mockRepo.watchRoleChanged().listen(roleEvents.add);
      roleCtrl.add(false);
      roleCtrl.add(true);
      await pumpEventQueue();
      expect(roleEvents, equals(<bool>[false, true]));

      await mockRepo.refresh();
      statusCtrl.add(
        SmsSendStatusUpdate(
          messageId: 9001,
          threadId: 10,
          status: SmsStatus.delivered,
          timestamp: anchor,
        ),
      );
      await pumpEventQueue();

      final hits = await mockRepo.searchMessages(
        const SmsSearchQuery(query: 'Starbucks'),
      );
      expect(hits, hasLength(1));
      expect(hits.first.id, 9001);
      expect(hits.first.status, SmsStatus.delivered);
      verifyNever(() => mockSource.getMessageById(any()));

      await roleSub.cancel();
      await mockRepo.dispose();
      await incomingCtrl.close();
      await statusCtrl.close();
      await roleCtrl.close();
      await composeCtrl.close();
      await mockDb.close();
    });
  });

  group('SmsRepositoryImpl (Web pure in-memory mode)', () {
    test('works completely in-memory with database == null', () async {
      final anchor = DateTime(2026, 12, 22, 12, 0);
      final source = FakeSmsSource(bundle: rootBundle, clock: () => anchor);
      final repo = SmsRepositoryImpl(source: source, clock: () => anchor);

      final threads = await repo.getThreads(tab: SmsTab.promos);
      expect(
        threads.map((t) => t.address),
        containsAll(<String>['AX-MYNTRA', 'AD-BAJAJF']),
      );

      final search = await repo.searchMessages(
        const SmsSearchQuery(query: 'Zomato', tab: SmsTab.transactions),
      );
      expect(search.length, greaterThanOrEqualTo(2));

      await repo.dispose();
      await source.dispose();
    });
  });

  group('ExpenseRepositoryImpl (Drift & In-Memory) + BackfillPipeline', () {
    test('persists integer-paise transactions, indexes, links/splits, and runs backfill on demo data',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      final anchor = DateTime(2026, 12, 22, 12, 0);
      final source = FakeSmsSource(bundle: rootBundle, clock: () => anchor);
      final smsRepo = SmsRepositoryImpl(
        source: source,
        database: db,
        clock: () => anchor,
      );
      final expenseRepo = ExpenseRepositoryImpl(
        database: db,
        clock: () => anchor,
      );
      final settingsRepo = SettingsRepositoryImpl(
        inMemoryOnly: true,
        initialSettings: const AppSettings(aiEngine: AiEngineType.demo),
      );

      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
        engineResolver: (_) => const CannedExtractionEngine(),
      );

      final progress = await pipeline.runBackfill();
      expect(progress.isCompleted, isTrue);
      expect(progress.extractedCount, greaterThan(0));
      expect(progress.filteredOutCount, greaterThan(0));

      final txns = await expenseRepo.getTransactions();
      expect(txns, isNotEmpty);

      // Verify Rule 1 exact ref_id dedupe merged HDFC #406 + PhonePe #803 (₹349 Swiggy).
      final swiggyMerged = await expenseRepo.findTransactionsByRefId('435612987654');
      expect(swiggyMerged, hasLength(1));
      expect(swiggyMerged.first.amountPaise, 34900);
      expect(swiggyMerged.first.sourceSmsIds, unorderedEquals(<int>[406, 803]));

      // Verify Rule 2 fuzzy 10-min window dedupe merged HDFC #404 + PhonePe #801 (₹285 Uber).
      final uberTxns = txns.where((t) => t.amountPaise == 28500).toList();
      expect(uberTxns, hasLength(1));
      expect(uberTxns.first.sourceSmsIds, unorderedEquals(<int>[404, 801]));

      // Verify CC bill payments (₹12,450 and ₹4,500) are tagged transfer & excluded from spend!
      final summary = ExpenseSpendCalculator.summarize(txns);
      expect(summary.totalTransfersPaise, greaterThanOrEqualTo(1695000));
      for (final transferTxn in txns.where(
        (t) => t.direction == TransactionDirection.transfer,
      )) {
        expect(transferTxn.countsAsSpend, isFalse);
      }

      // Verify unlinkSmsFromTransaction & linkSmsToTransaction.
      await expenseRepo.unlinkSmsFromTransaction(swiggyMerged.first.id, 803);
      final afterUnlink = await expenseRepo.getTransactionById(swiggyMerged.first.id);
      expect(afterUnlink?.sourceSmsIds, equals(<int>[406]));

      await expenseRepo.linkSmsToTransaction(swiggyMerged.first.id, 803);
      final afterLink = await expenseRepo.getTransactionById(swiggyMerged.first.id);
      expect(afterLink?.sourceSmsIds, unorderedEquals(<int>[406, 803]));

      // Verify money_sms filteredOut includes Bajaj Finserv promos and manual override.
      final filteredOut = await expenseRepo.getMoneySms(
        status: MoneySmsStatus.filteredOut,
      );
      expect(filteredOut.any((r) => r.smsId == 1404), isTrue);
      await expenseRepo.markSmsManuallyIncluded(1404);
      final updated1404 = await expenseRepo.getMoneySmsById(1404);
      expect(updated1404?.manuallyIncluded, isTrue);
      expect(updated1404?.status, MoneySmsStatus.pending);

      // Verify reset preserves starter categories & known_senders.
      await expenseRepo.resetAllExpenseData();
      expect(await expenseRepo.getTransactions(), isEmpty);
      expect(
        (await expenseRepo.getCategories()).length,
        StarterCategories.defaults.length,
      );

      await smsRepo.dispose();
      await source.dispose();
      await expenseRepo.dispose();
      await settingsRepo.dispose();
      await db.close();
    });

    test('pure in-memory ExpenseRepositoryImpl works on Web mode (database == null)',
        () async {
      final anchor = DateTime(2026, 12, 22, 12, 0);
      final expenseRepo = ExpenseRepositoryImpl(clock: () => anchor);
      expect((await expenseRepo.getCategories()).length, 6);
      expect(
        (await expenseRepo.getKnownSenders()).length,
        StarterKnownSenders.defaults.length,
      );

      final txn = MoneyTransaction(
        id: 'txn_1',
        kind: TransactionKind.debit,
        direction: TransactionDirection.debit,
        amountPaise: 25000,
        merchantDisplay: 'Swiggy',
        categoryId: 'food',
        refId: '998877665544',
        txnTime: anchor,
        sourceSmsIds: const <int>[10],
        createdAt: anchor,
        updatedAt: anchor,
      );
      await expenseRepo.saveTransaction(txn);

      final fuzzy = await expenseRepo.findCandidateTransactionsForFuzzyMatch(
        amountPaise: 25000,
        direction: TransactionDirection.debit,
        windowStart: anchor.subtract(const Duration(minutes: 10)),
        windowEnd: anchor.add(const Duration(minutes: 10)),
      );
      expect(fuzzy.map((t) => t.id), equals(<String>['txn_1']));

      await expenseRepo.dispose();
    });
  });

  group('SettingsRepositoryImpl', () {
    test('persists preferences on IO via SharedPreferences and supports Web in-memory mode',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ioSettings = SettingsRepositoryImpl(inMemoryOnly: false);

      final emitted = <AppSettings>[];
      final sub = ioSettings.watchSettings().listen(emitted.add);
      await pumpEventQueue();

      await ioSettings.updateAiEngine(AiEngineType.cloudflareWorkersAi);
      await ioSettings.updateBackfillDepth(BackfillDepth.last12Months);
      await ioSettings.updateUiDensity(UiDensity.compact);
      await ioSettings.updateCloudflareCredentials(
        accountId: 'acc_123',
        apiToken: 'tok_secret',
        model: '@cf/meta/llama-3.1-8b-instruct',
      );
      await pumpEventQueue();

      final loaded = await ioSettings.getSettings();
      expect(loaded.aiEngine, AiEngineType.cloudflareWorkersAi);
      expect(loaded.backfillDepth, BackfillDepth.last12Months);
      expect(loaded.uiDensity, UiDensity.compact);
      expect(loaded.cloudflareAccountId, 'acc_123');
      expect(loaded.hasCloudflareCredentials, isTrue);

      await ioSettings.clearCloudflareCredentials();
      expect((await ioSettings.getSettings()).hasCloudflareCredentials, isFalse);

      await sub.cancel();
      await ioSettings.dispose();

      // Web in-memory mode stores nothing to SharedPreferences.
      final memSettings = SettingsRepositoryImpl(
        inMemoryOnly: true,
        initialSettings: const AppSettings(aiEngine: AiEngineType.demo),
      );
      await memSettings.updateUiDensity(UiDensity.cozy);
      expect((await memSettings.getSettings()).uiDensity, UiDensity.cozy);
      await memSettings.dispose();
    });
  });
}
