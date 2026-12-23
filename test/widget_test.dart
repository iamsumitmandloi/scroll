// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scroll/src/app.dart';
import 'package:scroll/src/bloc/app_role_cubit.dart';
import 'package:scroll/src/data/data.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';
import 'package:scroll/src/domain/expense/backfill_pipeline.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final String demoJson;

  setUpAll(() async {
    demoJson = await rootBundle.loadString('assets/demo_sms.json');
  });

  testWidgets('ScrollApp end-to-end smoke test across Messages, Expenses, and Settings',
      (tester) async {
    final anchor = DateTime(2026, 12, 22, 12, 0);
    final source = FakeSmsSource.fromJsonString(demoJson, clock: () => anchor);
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
    final roleCubit = AppRoleCubit(smsRepo, isWebOrNonAndroidOverride: true);

    await tester.pumpWidget(
      ScrollApp(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        settingsRepository: settingsRepo,
        backfillPipeline: pipeline,
        appRoleCubit: roleCubit,
      ),
    );
    await tester.pumpAndSettle();

    // Verify Demo mode banner and Messages inbox tabs
    expect(find.textContaining('Demo Mode'), findsOneWidget);
    expect(find.text('Messages'), findsWidgets);
    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('Swiggy'), findsOneWidget);

    // Filter to Transactions tab
    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    expect(find.text('HDFC Bank'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsNothing);

    // Navigate to Expenses tab and verify spend overview excludes CC bill transfers
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('monthly_spend_card')), findsOneWidget);
    expect(find.textContaining('Monthly spend (transfers excluded)'), findsOneWidget);

    // Navigate to Settings tab and test live PII masking sandbox
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    final sandboxInput = find.byKey(const Key('pii_sandbox_input'));
    await tester.scrollUntilVisible(
      sandboxInput,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      sandboxInput,
      'Paid Rs.500 to swiggy@icici by +919876543210',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('PHONE_1'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(() async {
      await roleCubit.close();
      await settingsRepo.dispose();
      await expenseRepo.dispose();
      await smsRepo.dispose();
      await source.dispose();
    });
  });
}
