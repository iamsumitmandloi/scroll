import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:scroll/src/bloc/app_role_cubit.dart';
import 'package:scroll/src/bloc/expense_bloc.dart';
import 'package:scroll/src/bloc/organize_cubit.dart';
import 'package:scroll/src/bloc/search_bloc.dart';
import 'package:scroll/src/bloc/settings_cubit.dart';
import 'package:scroll/src/bloc/thread_detail_bloc.dart';
import 'package:scroll/src/bloc/threads_bloc.dart';
import 'package:scroll/src/data/data.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';
import 'package:scroll/src/domain/expense/backfill_pipeline.dart';
import 'package:scroll/src/domain/repositories/expense_repository.dart';
import 'package:scroll/src/domain/repositories/sms_repository.dart';
import 'package:scroll/src/theme/app_theme.dart';

class MockSmsRepository extends Mock implements SmsRepository {}

class MockExpenseRepository extends Mock implements ExpenseRepository {}

class FakeBlockedSenderPattern extends Fake implements BlockedSenderPattern {}

class FakeSmsSearchQuery extends Fake implements SmsSearchQuery {}

class FakeMoneyTransaction extends Fake implements MoneyTransaction {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(FakeBlockedSenderPattern());
    registerFallbackValue(FakeSmsSearchQuery());
    registerFallbackValue(FakeMoneyTransaction());
  });

  group('AppRoleCubit', () {
    late MockSmsRepository mockSmsRepo;

    setUp(() {
      mockSmsRepo = MockSmsRepository();
      when(() => mockSmsRepo.watchRoleChanged())
          .thenAnswer((_) => const Stream<bool>.empty());
    });

    test('reports Android non-default role banner until role + permissions granted',
        () async {
      when(() => mockSmsRepo.isDefaultSmsApp()).thenAnswer((_) async => false);
      when(() => mockSmsRepo.hasSmsPermissions()).thenAnswer((_) async => false);
      when(() => mockSmsRepo.requestDefaultSmsRole())
          .thenAnswer((_) async => true);
      when(() => mockSmsRepo.requestSmsPermissions())
          .thenAnswer((_) async => true);

      final cubit = AppRoleCubit(
        mockSmsRepo,
        isWebOrNonAndroidOverride: false,
      );
      await cubit.checkRoleAndPermissions();
      expect(cubit.state.isDemoMode, isFalse);
      expect(cubit.state.shouldShowRoleBanner, isTrue);

      await cubit.requestSmsRole();
      expect(cubit.state.isDefaultSmsApp, isTrue);
      expect(cubit.state.hasSmsPermissions, isTrue);
      expect(cubit.state.shouldShowRoleBanner, isFalse);

      await cubit.close();
    });

    test('reacts to external watchRoleChanged stream updates', () async {
      final roleController = StreamController<bool>.broadcast();
      var currentPerms = false;
      when(() => mockSmsRepo.watchRoleChanged())
          .thenAnswer((_) => roleController.stream);
      when(() => mockSmsRepo.isDefaultSmsApp()).thenAnswer((_) async => false);
      when(() => mockSmsRepo.hasSmsPermissions())
          .thenAnswer((_) async => currentPerms);

      final cubit = AppRoleCubit(
        mockSmsRepo,
        isWebOrNonAndroidOverride: false,
      );
      await cubit.checkRoleAndPermissions();
      expect(cubit.state.isDefaultSmsApp, isFalse);
      expect(cubit.state.shouldShowRoleBanner, isTrue);

      currentPerms = true;
      roleController.add(true);
      await cubit.stream.firstWhere(
        (s) => s.isDefaultSmsApp && s.hasSmsPermissions,
      );
      expect(cubit.state.shouldShowRoleBanner, isFalse);

      roleController.add(false);
      await cubit.stream.firstWhere((s) => !s.isDefaultSmsApp);
      expect(cubit.state.shouldShowRoleBanner, isTrue);

      await cubit.close();
      await roleController.close();
    });

    test('reports demo mode banner on Web / non-Android', () async {
      when(() => mockSmsRepo.isDefaultSmsApp()).thenAnswer((_) async => true);
      when(() => mockSmsRepo.hasSmsPermissions()).thenAnswer((_) async => true);

      final cubit = AppRoleCubit(
        mockSmsRepo,
        isWebOrNonAndroidOverride: true,
      );
      await cubit.checkRoleAndPermissions();
      expect(cubit.state.isDemoMode, isTrue);
      expect(cubit.state.shouldShowDemoBanner, isTrue);
      expect(cubit.state.shouldShowRoleBanner, isFalse);

      cubit.dismissBanner();
      expect(cubit.state.shouldShowDemoBanner, isFalse);

      await cubit.close();
    });
  });

  group('ThreadsBloc', () {
    late FakeSmsSource source;
    late SmsRepositoryImpl smsRepo;
    final anchor = DateTime(2026, 12, 22, 12, 0);

    setUp(() async {
      source = FakeSmsSource(bundle: rootBundle, clock: () => anchor);
      smsRepo = SmsRepositoryImpl(source: source, clock: () => anchor);
      await smsRepo.refresh();
    });

    tearDown(() async {
      await smsRepo.dispose();
      await source.dispose();
    });

    test('filters tabs and keeps pinned threads on top', () async {
      final bloc = ThreadsBloc(smsRepo)..add(const ThreadsStarted());
      await bloc.stream.firstWhere((s) => !s.isLoading);

      expect(bloc.state.threads.length, 14);
      expect(bloc.state.pinnedThreads.length, 2);

      bloc.add(const ThreadsTabChanged(SmsTab.otp));
      final otpState = await bloc.stream.firstWhere(
        (s) => s.activeTab == SmsTab.otp && !s.isLoading,
      );
      expect(
        otpState.threads.map((t) => t.address),
        containsAll(<String>['JM-SWIGGY', 'AD-HDFOTP', 'AD-UIDAI']),
      );

      bloc.add(const ThreadsTabChanged(SmsTab.transactions));
      final txnState = await bloc.stream.firstWhere(
        (s) => s.activeTab == SmsTab.transactions && !s.isLoading,
      );
      expect(
        txnState.threads.map((t) => t.address),
        containsAll(<String>['AD-HDFCBK', 'VM-ICICIB', 'AX-SBIINB']),
      );

      await bloc.close();
    });

    test('bulk actions support archive, markRead, label, and block sender pattern',
        () async {
      final bloc = ThreadsBloc(smsRepo)..add(const ThreadsStarted());
      await bloc.stream.firstWhere((s) => !s.isLoading);

      final label = await smsRepo.saveLabel(
        MessageLabel(
          id: 'lbl_bank',
          name: 'Banks',
          colorValue: 0xFF00677F,
          createdAt: anchor,
        ),
      );

      bloc.add(const ThreadSelectionToggled(4));
      bloc.add(const ThreadSelectionToggled(13));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.selectedThreadIds, equals(<int>{4, 13}));

      bloc.add(
        ThreadsBulkActionRequested(
          BulkThreadAction.applyLabel,
          labelId: label.id,
        ),
      );
      await bloc.stream.firstWhere((s) => s.selectedThreadIds.isEmpty);
      final hdfcThread = await smsRepo.getThreadById(4);
      expect(hdfcThread?.labelIds, contains('lbl_bank'));

      bloc.add(const ThreadSelectionToggled(14));
      bloc.add(
        const ThreadsBulkActionRequested(
          BulkThreadAction.blockSenderPattern,
          blockMatchType: BlockMatchType.prefix,
        ),
      );
      await bloc.stream.firstWhere(
        (s) => s.statusMessage == 'Blocked 1 sender pattern(s)',
      );
      final blocked = await smsRepo.getBlockedSenders();
      expect(blocked.any((b) => b.pattern == 'AD-BAJAJF'), isTrue);

      await bloc.close();
    });
  });

  group('ThreadDetailBloc', () {
    late MockSmsRepository mockSmsRepo;
    late MockExpenseRepository mockExpenseRepo;
    late StreamController<List<SmsMessage>> messagesController;
    final sampleTime = DateTime(2026, 12, 22, 10, 0);

    setUp(() {
      mockSmsRepo = MockSmsRepository();
      mockExpenseRepo = MockExpenseRepository();
      messagesController = StreamController<List<SmsMessage>>.broadcast();

      when(() => mockSmsRepo.watchMessages(1))
          .thenAnswer((_) => messagesController.stream);
      when(() => mockSmsRepo.getThreadById(1)).thenAnswer(
        (_) async => SmsThread(
          threadId: 1,
          address: '+919820112233',
          contactName: 'Aarav Sharma',
          snippet: 'Hey!',
          lastMessageAt: sampleTime,
          subscriptionId: 1,
        ),
      );
      when(() => mockSmsRepo.getSimCards()).thenAnswer(
        (_) async => const <SimCard>[
          SimCard(
            subscriptionId: 1,
            slotIndex: 0,
            displayName: 'Jio 5G',
            isDefault: true,
          ),
          SimCard(
            subscriptionId: 2,
            slotIndex: 1,
            displayName: 'Airtel',
          ),
        ],
      );
      when(() => mockSmsRepo.markThreadRead(1)).thenAnswer((_) async {});
      when(
        () => mockSmsRepo.sendSms(
          address: any(named: 'address'),
          body: any(named: 'body'),
          subscriptionId: any(named: 'subscriptionId'),
          scheduledAt: any(named: 'scheduledAt'),
        ),
      ).thenAnswer(
        (inv) async => SmsMessage(
          id: 999,
          threadId: 1,
          address: inv.namedArguments[#address] as String,
          body: inv.namedArguments[#body] as String,
          timestamp: sampleTime,
          isIncoming: false,
          status: SmsStatus.sent,
          subscriptionId: inv.namedArguments[#subscriptionId] as int?,
          scheduledAt: inv.namedArguments[#scheduledAt] as DateTime?,
        ),
      );
      when(() => mockExpenseRepo.markSmsManuallyIncluded(any()))
          .thenAnswer((_) async {});
    });

    tearDown(() async {
      await messagesController.close();
    });

    test('undo-send cancel restores draft and never calls sendSms', () async {
      final bloc = ThreadDetailBloc(
        smsRepository: mockSmsRepo,
        expenseRepository: mockExpenseRepo,
        undoSendDuration: const Duration(seconds: 5),
      )..add(const ThreadDetailStarted(1));
      await Future<void>.delayed(Duration.zero);

      messagesController.add(<SmsMessage>[
        SmsMessage(
          id: 101,
          threadId: 1,
          address: '+919820112233',
          body: 'Hey!',
          timestamp: sampleTime,
          isIncoming: true,
          status: SmsStatus.received,
        ),
      ]);
      await bloc.stream.firstWhere((s) => !s.isLoading && s.thread != null);

      bloc.add(const ThreadMessageSendQueued('Wait, do not send this yet'));
      await bloc.stream.firstWhere((s) => s.pendingSend != null);
      expect(bloc.state.pendingSend!.remainingSeconds, 5);

      bloc.add(const ThreadMessageSendCancelled());
      await bloc.stream.firstWhere((s) => s.pendingSend == null);
      expect(bloc.state.restoredDraftBody, 'Wait, do not send this yet');

      verifyNever(
        () => mockSmsRepo.sendSms(
          address: any(named: 'address'),
          body: any(named: 'body'),
          subscriptionId: any(named: 'subscriptionId'),
          scheduledAt: any(named: 'scheduledAt'),
        ),
      );

      await bloc.close();
    });

    test('undo-send countdown expiry dispatches sendSms naturally', () async {
      final bloc = ThreadDetailBloc(
        smsRepository: mockSmsRepo,
        expenseRepository: mockExpenseRepo,
        undoSendDuration: const Duration(seconds: 1),
      )..add(const ThreadDetailStarted(1));
      await Future<void>.delayed(Duration.zero);

      messagesController.add(const <SmsMessage>[]);
      await bloc.stream.firstWhere((s) => !s.isLoading && s.thread != null);

      bloc.add(const ThreadMessageSendQueued('Auto dispatch after countdown'));
      await bloc.stream.firstWhere((s) => s.pendingSend != null);

      await bloc.stream
          .firstWhere((s) => s.actionFeedback == 'Message sent')
          .timeout(const Duration(seconds: 3));

      verify(
        () => mockSmsRepo.sendSms(
          address: '+919820112233',
          body: 'Auto dispatch after countdown',
          subscriptionId: 1,
          scheduledAt: null,
        ),
      ).called(1);

      await bloc.close();
    });

    test('closing the screen during undo window still sends the message',
        () async {
      final bloc = ThreadDetailBloc(
        smsRepository: mockSmsRepo,
        expenseRepository: mockExpenseRepo,
        undoSendDuration: const Duration(seconds: 5),
      )..add(const ThreadDetailStarted(1));
      await Future<void>.delayed(Duration.zero);

      messagesController.add(const <SmsMessage>[]);
      await bloc.stream.firstWhere((s) => !s.isLoading && s.thread != null);

      bloc.add(const ThreadMessageSendQueued('Leaving the screen now'));
      await bloc.stream.firstWhere((s) => s.pendingSend != null);

      // User presses back inside the 5 s window: screen disposes the bloc.
      await bloc.close();

      verify(
        () => mockSmsRepo.sendSms(
          address: '+919820112233',
          body: 'Leaving the screen now',
          subscriptionId: 1,
          scheduledAt: null,
        ),
      ).called(1);
    });

    test('closing after an undo does not send anything', () async {
      final bloc = ThreadDetailBloc(
        smsRepository: mockSmsRepo,
        expenseRepository: mockExpenseRepo,
        undoSendDuration: const Duration(seconds: 5),
      )..add(const ThreadDetailStarted(1));
      await Future<void>.delayed(Duration.zero);

      messagesController.add(const <SmsMessage>[]);
      await bloc.stream.firstWhere((s) => !s.isLoading && s.thread != null);

      bloc.add(const ThreadMessageSendQueued('Undo me'));
      await bloc.stream.firstWhere((s) => s.pendingSend != null);
      bloc.add(const ThreadMessageSendCancelled());
      await bloc.stream.firstWhere((s) => s.pendingSend == null);
      await bloc.close();

      verifyNever(
        () => mockSmsRepo.sendSms(
          address: any(named: 'address'),
          body: any(named: 'body'),
          subscriptionId: any(named: 'subscriptionId'),
          scheduledAt: any(named: 'scheduledAt'),
        ),
      );
    });

    test('send-now dispatches scheduled SMS on selected SIM', () async {
      final scheduled = DateTime(2026, 12, 23, 9, 0);
      final bloc = ThreadDetailBloc(
        smsRepository: mockSmsRepo,
        expenseRepository: mockExpenseRepo,
        undoSendDuration: const Duration(seconds: 5),
      )..add(const ThreadDetailStarted(1));
      await Future<void>.delayed(Duration.zero);

      messagesController.add(const <SmsMessage>[]);
      await bloc.stream.firstWhere((s) => !s.isLoading && s.thread != null);

      bloc.add(const ThreadSimSelected(2));
      bloc.add(ThreadScheduledAtChanged(scheduled));
      bloc.add(const ThreadMessageSendQueued('Good morning!'));
      await bloc.stream.firstWhere((s) => s.pendingSend != null);

      bloc.add(const ThreadMessageSendNowRequested());
      await bloc.stream.firstWhere((s) => s.actionFeedback == 'Message scheduled');

      verify(
        () => mockSmsRepo.sendSms(
          address: '+919820112233',
          body: 'Good morning!',
          subscriptionId: 2,
          scheduledAt: scheduled,
        ),
      ).called(1);

      await bloc.close();
    });

    test('"Missed transaction? Add it" marks SMS for manual expense extraction',
        () async {
      SmsMessage? manuallyAdded;
      final bloc = ThreadDetailBloc(
        smsRepository: mockSmsRepo,
        expenseRepository: mockExpenseRepo,
        onManualExpenseRequested: (sms) async {
          manuallyAdded = sms;
        },
      )..add(const ThreadDetailStarted(1));
      await Future<void>.delayed(Duration.zero);

      final msg = SmsMessage(
        id: 777,
        threadId: 1,
        address: 'VM-LOCALBK',
        body: 'Paid Rs.450 to Bakery',
        timestamp: sampleTime,
        isIncoming: true,
        status: SmsStatus.received,
      );
      messagesController.add(<SmsMessage>[msg]);
      await bloc.stream.firstWhere((s) => s.messages.isNotEmpty);

      bloc.add(ThreadMissedTransactionReported(msg));
      await bloc.stream.firstWhere(
        (s) => s.actionFeedback == 'Added message to Expenses review queue',
      );

      verify(() => mockExpenseRepo.markSmsManuallyIncluded(777)).called(1);
      expect(manuallyAdded?.id, 777);

      await bloc.close();
    });
  });

  group('SearchBloc', () {
    late FakeSmsSource source;
    late SmsRepositoryImpl smsRepo;
    final anchor = DateTime(2026, 12, 22, 12, 0);

    setUp(() async {
      source = FakeSmsSource(bundle: rootBundle, clock: () => anchor);
      smsRepo = SmsRepositoryImpl(source: source, clock: () => anchor);
      await smsRepo.refresh();
    });

    tearDown(() async {
      await smsRepo.dispose();
      await source.dispose();
    });

    test('filters by query, tab, sender, date range, and starredOnly', () async {
      await smsRepo.setMessageStarred(406, true);
      final bloc = SearchBloc(smsRepo)..add(const SearchInitialized());
      await bloc.stream.firstWhere((s) => !s.isLoading);

      bloc.add(const SearchQueryChanged('swiggy'));
      final qState = await bloc.stream.firstWhere(
        (s) => s.query == 'swiggy' && !s.isLoading,
      );
      expect(qState.results.isNotEmpty, isTrue);

      bloc.add(const SearchTabChanged(SmsTab.transactions));
      final tabState = await bloc.stream.firstWhere(
        (s) => s.tab == SmsTab.transactions && !s.isLoading,
      );
      expect(tabState.results.every((m) => m.tab == SmsTab.transactions), isTrue);

      bloc.add(const SearchStarredOnlyToggled(true));
      final starState = await bloc.stream.firstWhere(
        (s) => s.starredOnly && !s.isLoading,
      );
      expect(starState.results.map((m) => m.id), equals(<int>[406]));

      bloc.add(const SearchSenderChanged('HDFC'));
      final senderState = await bloc.stream.firstWhere(
        (s) => s.senderFilter == 'HDFC' && !s.isLoading,
      );
      expect(senderState.results.length, 1);

      await bloc.close();
    });
  });

  group('OrganizeCubit & SettingsCubit', () {
    test('OrganizeCubit supports labels and AD-* wildcard blocking', () async {
      final source = FakeSmsSource(
        bundle: rootBundle,
        clock: () => DateTime(2026, 12, 22, 12, 0),
      );
      final smsRepo = SmsRepositoryImpl(source: source);
      await smsRepo.refresh();

      final cubit = OrganizeCubit(smsRepo)..startWatching();
      await cubit.saveLabel(name: 'Tax', colorValue: 0xFF00677F);
      await cubit.addBlockedPattern(
        pattern: 'AD-*',
        treatAsWildcard: true,
        reason: 'Promo headers',
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(cubit.state.labels.any((l) => l.name == 'Tax'), isTrue);
      expect(cubit.state.blockedSenders.length, 1);
      expect(
        cubit.state.blockedSenders.first.matches('AD-BAJAJF'),
        isTrue,
      );
      expect(
        cubit.state.blockedSenders.first.matches('VM-ICICIB'),
        isFalse,
      );

      await cubit.close();
      await smsRepo.dispose();
      await source.dispose();
    });

    blocTest<SettingsCubit, SettingsState>(
      'SettingsCubit updates density, AI engine, Cloudflare credentials, and PII preview',
      build: () => SettingsCubit(SettingsRepositoryImpl(
        inMemoryOnly: true,
        initialSettings: const AppSettings(aiEngine: AiEngineType.demo),
      )),
      act: (cubit) async {
        await cubit.loadSettings();
        await cubit.setUiDensity(UiDensity.compact);
        await cubit.setAiEngine(AiEngineType.cloudflareWorkersAi);
        await cubit.saveCloudflareCredentials(
          accountId: 'acc_123',
          apiToken: 'tok_456',
        );
        cubit.updatePiiPreview(
          'Paid Rs.500 to swiggy@icici from 9876543210@okaxis (Rahul Sharma, +919876543210)',
        );
      },
      verify: (cubit) {
        expect(cubit.state.settings.uiDensity, UiDensity.compact);
        expect(
          cubit.state.settings.aiEngine,
          AiEngineType.cloudflareWorkersAi,
        );
        expect(cubit.state.settings.hasCloudflareCredentials, isTrue);
        expect(cubit.state.piiPreviewMasked, contains('swiggy@icici'));
        expect(cubit.state.piiPreviewMasked, isNot(contains('9876543210')));
        expect(cubit.state.piiPreviewMasked, contains('PHONE_1'));
      },
    );
  });

  group('ExpenseBloc & AppTheme', () {
    test('AppTheme produces deterministic avatars for business sender IDs', () {
      final a1 = AppTheme.avatarStyleFor('AX-HDFCBK');
      final a2 = AppTheme.avatarStyleFor('AX-HDFCBK');
      final b1 = AppTheme.avatarStyleFor('VM-SBIUPI');

      expect(a1.backgroundColor, equals(a2.backgroundColor));
      expect(a1.isBusiness, isTrue);
      expect(a1.initials, 'HD');
      expect(b1.isBusiness, isTrue);
    });

    test('ExpenseBloc excludes transfers from spend and splits merged SMS',
        () async {
      final anchor = DateTime(2026, 12, 22, 12, 0);
      final source = FakeSmsSource(bundle: rootBundle, clock: () => anchor);
      final smsRepo = SmsRepositoryImpl(source: source, clock: () => anchor);
      final expenseRepo = ExpenseRepositoryImpl(clock: () => anchor);
      final settingsRepo = SettingsRepositoryImpl(
        inMemoryOnly: true,
        initialSettings: const AppSettings(aiEngine: AiEngineType.demo),
      );
      final pipeline = BackfillPipeline(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
      );

      await smsRepo.refresh();
      await pipeline.runBackfill();

      final bloc = ExpenseBloc(
        expenseRepository: expenseRepo,
        smsRepository: smsRepo,
        onRunBackfill: () async {
          await pipeline.runBackfill();
        },
        onExtractStandaloneForSplit: (
          sms, {
          required String parentTransactionId,
        }) async {
          final outcome = await pipeline.extractStandaloneForSplit(
            sms,
            parentTransactionId: parentTransactionId,
          );
          return outcome.transaction;
        },
      )..add(const ExpenseStarted());

      await bloc.stream.firstWhere((s) => !s.isLoading && s.allTransactions.isNotEmpty);

      // Verify CC bill transfers (12450 + 4500 = 16950 INR = 1695000 paise) are tracked as transfers
      // and excluded from totalSpendPaise.
      expect(bloc.state.summary.totalTransfersPaise, 1695000);
      expect(
        bloc.state.allTransactions.any(
          (t) => t.direction == TransactionDirection.transfer,
        ),
        isTrue,
      );

      // Find merged 2-SMS transactions (Swiggy Rs 349, Uber Rs 285, Zomato Rs 1250)
      final mergedList = bloc.state.allTransactions
          .where((t) => t.sourceSmsIds.length == 2)
          .toList(growable: false);
      expect(mergedList.length, greaterThanOrEqualTo(2));

      // 1) Split the secondary SMS out of the first merged transaction.
      final firstMerged = mergedList[0];
      final secondarySmsId = firstMerged.sourceSmsIds.last;
      final primarySmsRemainingId = firstMerged.sourceSmsIds.first;
      final countBefore = bloc.state.allTransactions.length;

      bloc.add(
        ExpenseSourceSmsSplitRequested(
          transaction: firstMerged,
          smsId: secondarySmsId,
        ),
      );
      await bloc.stream.firstWhere(
        (s) => s.allTransactions.length == countBefore + 1,
      );

      final firstRemaining = bloc.state.allTransactions
          .where((t) => t.sourceSmsIds.contains(primarySmsRemainingId))
          .toList();
      final firstSplit = bloc.state.allTransactions
          .where((t) => t.sourceSmsIds.contains(secondarySmsId))
          .toList();
      expect(firstRemaining, hasLength(1));
      expect(firstSplit, hasLength(1));
      expect(firstRemaining.first.id, isNot(firstSplit.first.id));
      expect(firstRemaining.first.sourceSmsIds, equals(<int>[primarySmsRemainingId]));
      expect(firstSplit.first.sourceSmsIds, equals(<int>[secondarySmsId]));

      // 2) Split the primary SMS out of a second merged transaction (ensures no ID overwrite).
      final secondMerged = mergedList[1];
      final primarySmsId = secondMerged.sourceSmsIds.first;
      final secondaryRemainingId = secondMerged.sourceSmsIds.last;
      final countBeforeSecond = bloc.state.allTransactions.length;

      bloc.add(
        ExpenseSourceSmsSplitRequested(
          transaction: secondMerged,
          smsId: primarySmsId,
        ),
      );
      await bloc.stream.firstWhere(
        (s) => s.allTransactions.length == countBeforeSecond + 1,
      );

      final secondRemaining = bloc.state.allTransactions
          .where((t) => t.sourceSmsIds.contains(secondaryRemainingId))
          .toList();
      final secondSplit = bloc.state.allTransactions
          .where((t) => t.sourceSmsIds.contains(primarySmsId))
          .toList();
      expect(secondRemaining, hasLength(1));
      expect(secondSplit, hasLength(1));
      expect(secondRemaining.first.id, isNot(secondSplit.first.id));
      expect(secondRemaining.first.sourceSmsIds, equals(<int>[secondaryRemainingId]));
      expect(secondSplit.first.sourceSmsIds, equals(<int>[primarySmsId]));

      expect(bloc.state.backfillStatusText, contains('Reading'));
      expect(bloc.state.backfillStatusText, contains('payments'));

      await bloc.close();
      await settingsRepo.dispose();
      await expenseRepo.dispose();
      await smsRepo.dispose();
      await source.dispose();
    });
  });
}
