import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'src/app.dart';
import 'src/data/data.dart';
import 'src/domain/entities/expense_entities.dart';
import 'src/domain/expense/backfill_pipeline.dart';
import 'src/domain/expense/money_sms_cloud_sync.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final isDemoPlatform =
      kIsWeb || defaultTargetPlatform != TargetPlatform.android;
  final database = isDemoPlatform ? null : AppDatabase.openAppDatabase();
  final smsSource = isDemoPlatform ? FakeSmsSource() : PlatformSmsSource();

  final smsRepository = SmsRepositoryImpl(
    source: smsSource,
    database: database,
  );
  final expenseRepository = ExpenseRepositoryImpl(database: database);
  final settingsRepository = SettingsRepositoryImpl(
    inMemoryOnly: isDemoPlatform,
    // iOS/web/desktop are demo-only: fake inbox + canned extractor, no cloud.
    initialSettings: isDemoPlatform
        ? const AppSettings(isDemoMode: kIsWeb, aiEngine: AiEngineType.demo)
        : null,
  );
  final backfillPipeline = BackfillPipeline(
    smsRepository: smsRepository,
    expenseRepository: expenseRepository,
    settingsRepository: settingsRepository,
  );

  // Demo platforms never upload anything.
  final cloudSync = isDemoPlatform
      ? null
      : MoneySmsCloudSync(
          expenseRepository: expenseRepository,
          settingsRepository: settingsRepository,
        );

  runApp(
    ScrollApp(
      smsRepository: smsRepository,
      expenseRepository: expenseRepository,
      settingsRepository: settingsRepository,
      backfillPipeline: backfillPipeline,
      cloudSync: cloudSync,
    ),
  );
}
