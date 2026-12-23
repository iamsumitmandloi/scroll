import 'package:drift/drift.dart';

import 'db_connection_web.dart'
    if (dart.library.io) 'db_connection_io.dart' as impl;

/// Creates a platform-appropriate Drift [QueryExecutor].
///
/// Returns `null` on Web so zero SQLite/WASM/IndexedDB code is loaded or
/// persisted in the browser.
QueryExecutor? createDatabaseConnection() => impl.createDatabaseConnection();
