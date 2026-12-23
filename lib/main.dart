import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'src/app.dart';
import 'src/data/data.dart';
import 'src/domain/expense/backfill_pipeline.dart';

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
  );
  final backfillPipeline = BackfillPipeline(
    smsRepository: smsRepository,
    expenseRepository: expenseRepository,
    settingsRepository: settingsRepository,
  );

  runApp(
    ScrollApp(
      smsRepository: smsRepository,
      expenseRepository: expenseRepository,
      settingsRepository: settingsRepository,
      backfillPipeline: backfillPipeline,
    ),
  );
}
