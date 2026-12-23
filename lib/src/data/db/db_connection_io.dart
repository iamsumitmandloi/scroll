import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Creates an on-disk SQLite Drift connection for Android/IO platforms.
QueryExecutor? createDatabaseConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final dbFile = File(p.join(dir.path, 'scroll_sms.sqlite'));
    return NativeDatabase.createInBackground(dbFile);
  });
}
