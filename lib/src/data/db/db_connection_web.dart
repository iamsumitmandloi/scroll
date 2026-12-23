import 'package:drift/drift.dart';

/// Web demo mode uses a strictly in-memory store with zero browser persistence
/// and never imports `dart:ffi`, `sqlite3`, or SQLite WASM.
QueryExecutor? createDatabaseConnection() => null;
