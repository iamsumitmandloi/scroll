// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scroll/src/bloc/app_role_cubit.dart';
import 'package:scroll/src/bloc/expense_bloc.dart';
import 'package:scroll/src/bloc/organize_cubit.dart';
import 'package:scroll/src/bloc/thread_detail_bloc.dart';
import 'package:scroll/src/bloc/threads_bloc.dart';
import 'package:scroll/src/data/data.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/entities/sms_entities.dart';
import 'package:scroll/src/domain/expense/backfill_pipeline.dart';
import 'package:scroll/src/domain/repositories/expense_repository.dart';
import 'package:scroll/src/domain/repositories/sms_repository.dart';
import 'package:scroll/src/theme/app_theme.dart';
import 'package:scroll/src/ui/screens/compose_screen.dart';
import 'package:scroll/src/ui/screens/search_screen.dart';
import 'package:scroll/src/ui/screens/spend_screen.dart';
import 'package:scroll/src/ui/screens/thread_detail_screen.dart';
import 'package:scroll/src/ui/screens/threads_screen.dart';
import 'package:scroll/src/ui/widgets/role_status_banner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final String demoJson;

  setUpAll(() async {
    demoJson = await rootBundle.loadString('assets/demo_sms.json');
  });

  final anchor = DateTime(2026, 12, 22, 12, 0);

  Future<({FakeSmsSource source, SmsRepositoryImpl smsRepo})> createDemoSms() async {
    final source = FakeSmsSource.fromJsonString(demoJson, clock: () => anchor);
    final smsRepo = SmsRepositoryImpl(source: source, clock: () => anchor);
    await smsRepo.refresh();
    return (source: source, smsRepo: smsRepo);
  }

  testWidgets('ThreadsScreen filters auto-tabs and performs bulk actions',
      (tester) async {
    final deps = await createDemoSms();
    final threadsBloc = ThreadsBloc(deps.smsRepo)..add(const ThreadsStarted());
    final organizeCubit = OrganizeCubit(deps.smsRepo)..startWatching();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<ThreadsBloc>.value(value: threadsBloc),
            BlocProvider<OrganizeCubit>.value(value: organizeCubit),
          ],
          child: ThreadsScreen(
            smsRepository: deps.smsRepo,
            threadsBloc: threadsBloc,
            organizeCubit: organizeCubit,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Pinned section visible in All tab
    expect(find.text('PINNED'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('Swiggy'), findsOneWidget);

    // Switch to OTP tab
    await tester.tap(find.text('OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Swiggy'), findsOneWidget);
    expect(find.text('HDFC Alerts'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsNothing);

    // Switch to Transactions tab
    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    expect(find.text('HDFC Bank'), findsOneWidget);

    // Switch to Promos tab and enter bulk selection mode
    await tester.tap(find.text('Promos'));
    await tester.pumpAndSettle();
    expect(find.text('Myntra'), findsOneWidget);

    await tester.longPress(find.text('Myntra'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bulk_selection_appbar')), findsOneWidget);
    expect(find.text('1 selected'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bulk_archive_button')));
    await tester.pumpAndSettle();
    expect(find.text('Myntra'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await threadsBloc.close();
      await organizeCubit.close();
      await deps.smsRepo.dispose();
      await deps.source.dispose();
    });
  });

  testWidgets('ThreadDetailScreen supports 1-tap OTP copy and 5s undo-send cancel',
      (tester) async {
    final deps = await createDemoSms();
    String? copiedText;

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall methodCall) async {
        if (methodCall.method == 'Clipboard.setData') {
          final args = methodCall.arguments as Map<dynamic, dynamic>;
          copiedText = args['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final detailBloc = ThreadDetailBloc(
      smsRepository: deps.smsRepo,
      undoSendDuration: const Duration(seconds: 5),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ThreadDetailScreen(
          threadId: 10, // Swiggy thread with OTP 482910
          smsRepository: deps.smsRepo,
          threadDetailBloc: detailBloc,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify 1-tap OTP copy
    final copyOtpBtn = find.byKey(const Key('copy_otp_1002'));
    expect(copyOtpBtn, findsOneWidget);
    await tester.tap(copyOtpBtn);
    await tester.pumpAndSettle();
    expect(copiedText, '482910');
    expect(find.text('OTP 482910 copied to clipboard'), findsOneWidget);

    // Queue a reply, verify 5s undo bar appears, then cancel via Undo
    await tester.enterText(
      find.byKey(const Key('composer_text_field')),
      'Testing undo send window',
    );
    await tester.tap(find.byKey(const Key('send_message_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byKey(const Key('undo_send_bar')), findsOneWidget);
    expect(find.textContaining('Sending in 5s'), findsOneWidget);

    await tester.tap(find.byKey(const Key('undo_send_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('undo_send_bar')), findsNothing);
    final field = tester.widget<TextField>(
      find.byKey(const Key('composer_text_field')),
    );
    expect(field.controller?.text, 'Testing undo send window');
    expect(find.text('Testing undo send window'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await detailBloc.close();
      await deps.smsRepo.dispose();
      await deps.source.dispose();
    });
  });

  testWidgets('SearchScreen filters by query, OTP-only, and Starred-only',
      (tester) async {
    final deps = await createDemoSms();
    await deps.smsRepo.setMessageStarred(406, true);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: SearchScreen(smsRepository: deps.smsRepo),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('search_input')), 'swiggy');
    await tester.pumpAndSettle();
    expect(find.textContaining('482910 is your Swiggy OTP'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter_starred_chip')));
    await tester.pumpAndSettle();
    expect(find.textContaining('482910 is your Swiggy OTP'), findsNothing);
    expect(find.textContaining('VPA swiggy@icici'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await deps.smsRepo.dispose();
      await deps.source.dispose();
    });
  });

  testWidgets('SpendScreen renders monthly spend excluding transfers and split sheet',
      (tester) async {
    final deps = await createDemoSms();
    final expenseRepo = ExpenseRepositoryImpl(clock: () => anchor);
    final settingsRepo = SettingsRepositoryImpl(
        inMemoryOnly: true,
        initialSettings: const AppSettings(aiEngine: AiEngineType.demo),
      );
    final pipeline = BackfillPipeline(
      smsRepository: deps.smsRepo,
      expenseRepository: expenseRepo,
      settingsRepository: settingsRepo,
    );
    await pipeline.runBackfill();

    final expenseBloc = ExpenseBloc(
      expenseRepository: expenseRepo,
      smsRepository: deps.smsRepo,
    )..add(const ExpenseStarted());

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: SpendScreen(expenseBloc: expenseBloc),
      ),
    );
    await tester.pumpAndSettle();

    // Monthly spend card + backfill progress card visible
    expect(find.byKey(const Key('monthly_spend_card')), findsOneWidget);
    expect(find.byKey(const Key('backfill_progress_card')), findsOneWidget);
    expect(find.textContaining('CC Bills / Transfers'), findsOneWidget);
    expect(find.textContaining('₹16,950'), findsOneWidget);

    // Merged SMS badge exists and opens Split bottom sheet
    final splitChip = find.textContaining('2 SMS merged · Split');
    await tester.scrollUntilVisible(
      splitChip,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(splitChip.first);
    await tester.pumpAndSettle();
    await tester.tap(splitChip.first);
    await tester.pumpAndSettle();

    expect(find.text('Split into separate transaction'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await expenseBloc.close();
      await settingsRepo.dispose();
      await expenseRepo.dispose();
      await deps.smsRepo.dispose();
      await deps.source.dispose();
    });
  });

  testWidgets('ComposeScreen prefills ComposeTarget from SENDTO sms: link',
      (tester) async {
    final deps = await createDemoSms();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ComposeScreen(
          smsRepository: deps.smsRepo,
          initialTarget: const ComposeTarget(
            recipients: <String>['+919820112233'],
            initialBody: 'Pre-filled from sms: link',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('+919820112233'), findsOneWidget);
    final bodyField = tester.widget<TextField>(
      find.byKey(const Key('compose_body_field')),
    );
    expect(bodyField.controller?.text, 'Pre-filled from sms: link');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await deps.smsRepo.dispose();
      await deps.source.dispose();
    });
  });

  testWidgets('RoleStatusBanner prompts Android user to set default SMS app',
      (tester) async {
    final deps = await createDemoSms();
    final roleCubit = AppRoleCubit(
      deps.smsRepo,
      isWebOrNonAndroidOverride: false,
    );
    roleCubit.emit(
      const AppRoleState(
        isDefaultSmsApp: false,
        hasSmsPermissions: false,
        isWebOrNonAndroid: false,
        isLoading: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: BlocProvider<AppRoleCubit>.value(
          value: roleCubit,
          child: const Scaffold(
            body: Column(
              children: <Widget>[RoleStatusBanner()],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Set as default SMS app'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await roleCubit.close();
      await deps.smsRepo.dispose();
      await deps.source.dispose();
    });
  });

  testWidgets('ThreadsScreen updates reactively when OrganizeCubit adds a label',
      (tester) async {
    final deps = await createDemoSms();
    final threadsBloc = ThreadsBloc(deps.smsRepo)..add(const ThreadsStarted());
    final organizeCubit = OrganizeCubit(deps.smsRepo)..startWatching();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<ThreadsBloc>.value(value: threadsBloc),
            BlocProvider<OrganizeCubit>.value(value: organizeCubit),
          ],
          child: ThreadsScreen(
            smsRepository: deps.smsRepo,
            threadsBloc: threadsBloc,
            organizeCubit: organizeCubit,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.label_outline_rounded), findsNothing);

    await tester.runAsync(() async {
      await organizeCubit.saveLabel(name: 'Tax', colorValue: 0xFF00677F);
    });
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.label_outline_rounded), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await threadsBloc.close();
      await organizeCubit.close();
      await deps.smsRepo.dispose();
      await deps.source.dispose();
    });
  });

  testWidgets('ThreadDetailScreen triggers BackfillPipeline.addMissedSms from context when navigated from Search/Compose',
      (tester) async {
    final deps = await createDemoSms();
    final expenseRepo = ExpenseRepositoryImpl(clock: () => anchor);
    final settingsRepo = SettingsRepositoryImpl(
        inMemoryOnly: true,
        initialSettings: const AppSettings(aiEngine: AiEngineType.demo),
      );
    final pipeline = BackfillPipeline(
      smsRepository: deps.smsRepo,
      expenseRepository: expenseRepo,
      settingsRepository: settingsRepo,
    );

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: <RepositoryProvider<dynamic>>[
          RepositoryProvider<SmsRepository>.value(value: deps.smsRepo),
          RepositoryProvider<ExpenseRepository>.value(value: expenseRepo),
          RepositoryProvider<BackfillPipeline>.value(value: pipeline),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const ThreadDetailScreen(threadId: 14), // Bajaj Finserv #1403/#1404
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open action sheet on message #1403 ("Reminder: Your Bajaj Finserv EMI Bill of Rs.4,200.00...")
    final actionBtn = find.byKey(const Key('msg_actions_1403'));
    await tester.ensureVisible(actionBtn);
    await tester.tap(actionBtn);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Missed transaction? Add it'));
    await tester.pumpAndSettle();

    expect(find.text('Added message to Expenses review queue'), findsOneWidget);
    final moneyRecord = await expenseRepo.getMoneySmsById(1403);
    expect(moneyRecord?.manuallyIncluded, isTrue);
    final senders = await expenseRepo.getKnownSenders();
    expect(senders.any((s) => s.senderPattern == 'BAJAJF'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await settingsRepo.dispose();
      await expenseRepo.dispose();
      await deps.smsRepo.dispose();
      await deps.source.dispose();
    });
  });
}
