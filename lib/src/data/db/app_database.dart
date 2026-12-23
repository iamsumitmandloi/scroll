import 'package:drift/drift.dart';

import '../../domain/entities/expense_entities.dart';
import 'db_connection.dart';

part 'app_database.g.dart';

/// Per-thread metadata and local inbox flags (pin/archive/mute/labels/cached summary).
@DataClassName('ThreadMetaRow')
class ThreadMetas extends Table {
  @override
  String get tableName => 'thread_meta';

  IntColumn get threadId => integer()();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get contactName => text().nullable()();
  TextColumn get snippet => text().withDefault(const Constant(''))();
  IntColumn get lastMessageAtMs => integer().withDefault(const Constant(0))();
  IntColumn get unreadCount => integer().withDefault(const Constant(0))();
  IntColumn get messageCount => integer().withDefault(const Constant(0))();
  IntColumn get subscriptionId => integer().nullable()();
  TextColumn get primaryTab => text().withDefault(const Constant('personal'))();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  BoolColumn get isMuted => boolean().withDefault(const Constant(false))();
  TextColumn get labelIdsJson => text().withDefault(const Constant('[]'))();
  TextColumn get lastOtpCode => text().nullable()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {threadId};
}

/// Per-message local metadata (classification tab, star, OTP cache, labels, schedule).
@DataClassName('MessageMetaRow')
@TableIndex(name: 'idx_message_meta_thread', columns: {#threadId})
class MessageMetas extends Table {
  @override
  String get tableName => 'message_meta';

  IntColumn get smsId => integer()();
  IntColumn get threadId => integer()();
  TextColumn get sender => text()();
  TextColumn get tab => text().withDefault(const Constant('personal'))();
  TextColumn get otpCode => text().nullable()();
  BoolColumn get isStarred => boolean().withDefault(const Constant(false))();
  TextColumn get labelIdsJson => text().withDefault(const Constant('[]'))();
  IntColumn get scheduledAtMs => integer().nullable()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {smsId};
}

/// User-defined SMS labels.
@DataClassName('LabelRow')
class Labels extends Table {
  @override
  String get tableName => 'labels';

  TextColumn get id => text()();
  TextColumn get name => text().unique()();
  IntColumn get colorValue => integer()();
  TextColumn get iconName => text().nullable()();
  IntColumn get createdAtMs => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// User-defined blocked sender patterns.
@DataClassName('BlockedSenderRow')
class BlockedSenders extends Table {
  @override
  String get tableName => 'blocked_senders';

  TextColumn get id => text()();
  TextColumn get pattern => text()();
  TextColumn get matchType => text().withDefault(const Constant('exact'))();
  TextColumn get reason => text().nullable()();
  IntColumn get createdAtMs => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Financial SMS pre-filter & extraction audit table.
@DataClassName('MoneySmsRow')
@TableIndex(name: 'idx_money_sms_status', columns: {#status})
class MoneySmsRecords extends Table {
  @override
  String get tableName => 'money_sms';

  IntColumn get smsId => integer()();
  IntColumn get threadId => integer()();
  TextColumn get sender => text()();
  TextColumn get body => text()();
  IntColumn get smsTimeMs => integer()();
  TextColumn get status => text()();
  TextColumn get dropReason => text().nullable()();
  BoolColumn get manuallyIncluded =>
      boolean().withDefault(const Constant(false))();
  TextColumn get errorMessage => text().nullable()();
  TextColumn get extractedTransactionId => text().nullable()();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  IntColumn get cloudSyncedAtMs => integer().nullable()();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {smsId};
}

/// Canonical deduplicated transactions stored strictly in integer paise.
@DataClassName('TransactionRow')
@TableIndex(name: 'idx_transactions_ref_id', columns: {#refId})
@TableIndex(
  name: 'idx_transactions_amount_time',
  columns: {#amountPaise, #txnTime},
)
class Transactions extends Table {
  @override
  String get tableName => 'transactions';

  TextColumn get id => text()();
  TextColumn get kind => text()();
  TextColumn get direction => text()();
  IntColumn get amountPaise => integer()();
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  TextColumn get instrument => text().withDefault(const Constant('unknown'))();
  TextColumn get accountLast4 => text().nullable()();
  TextColumn get bankName => text().nullable()();
  TextColumn get merchantId => text().nullable()();
  TextColumn get merchantRaw => text().nullable()();
  TextColumn get merchantDisplay => text().nullable()();
  TextColumn get counterparty => text().nullable()();
  TextColumn get categoryId => text().withDefault(const Constant('other'))();
  TextColumn get refId => text().nullable()();
  IntColumn get txnTime => integer()();
  IntColumn get balanceAfterPaise => integer().nullable()();
  IntColumn get confidenceMilli => integer().withDefault(const Constant(1000))();
  TextColumn get notes => text().nullable()();
  BoolColumn get isUserEdited => boolean().withDefault(const Constant(false))();
  BoolColumn get isVerified => boolean().withDefault(const Constant(false))();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Join table mapping each canonical transaction to its contributing SMS IDs.
@DataClassName('TransactionSourceRow')
@TableIndex(name: 'idx_transaction_sources_sms', columns: {#smsId})
class TransactionSources extends Table {
  @override
  String get tableName => 'transaction_sources';

  TextColumn get transactionId => text().references(
        Transactions,
        #id,
        onDelete: KeyAction.cascade,
      )();
  IntColumn get smsId => integer()();
  IntColumn get linkedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {transactionId, smsId};
}

/// Normalized merchant dictionary and raw alias mappings.
@DataClassName('MerchantRow')
class Merchants extends Table {
  @override
  String get tableName => 'merchants';

  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get defaultCategoryId =>
      text().withDefault(const Constant('other'))();
  TextColumn get aliasesJson => text().withDefault(const Constant('[]'))();
  BoolColumn get isUserCustomized =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Expense categories with optional monthly budget in integer paise.
@DataClassName('CategoryRow')
class Categories extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get iconName => text().withDefault(const Constant('category'))();
  IntColumn get colorValue => integer()();
  IntColumn get budgetPaise => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Known Indian bank, card, wallet, and UPI sender IDs for pre-filtering.
@DataClassName('KnownSenderRow')
class KnownSenders extends Table {
  @override
  String get tableName => 'known_senders';

  TextColumn get id => text()();
  TextColumn get senderPattern => text()();
  TextColumn get bankOrBrandName => text()();
  TextColumn get defaultInstrument => text().nullable()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  BoolColumn get isUserAdded => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Resumable historical backfill checkpoint row (`id = 1`).
@DataClassName('BackfillStateRow')
class BackfillStates extends Table {
  @override
  String get tableName => 'backfill_state';

  IntColumn get id => integer()();
  BoolColumn get isRunning => boolean().withDefault(const Constant(false))();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get totalCandidateSms => integer().withDefault(const Constant(0))();
  IntColumn get processedSms => integer().withDefault(const Constant(0))();
  IntColumn get extractedCount => integer().withDefault(const Constant(0))();
  IntColumn get filteredOutCount => integer().withDefault(const Constant(0))();
  IntColumn get failedCount => integer().withDefault(const Constant(0))();
  IntColumn get mergedCount => integer().withDefault(const Constant(0))();
  IntColumn get lastProcessedSmsId => integer().nullable()();
  IntColumn get lastProcessedSmsTimeMs => integer().nullable()();
  IntColumn get startedAtMs => integer().nullable()();
  IntColumn get completedAtMs => integer().nullable()();
  TextColumn get currentBatchInfo => text().nullable()();
  TextColumn get lastError => text().nullable()();
  IntColumn get scanWatermarkMs => integer().nullable()();
  IntColumn get scanFloorMs => integer().nullable()();
  IntColumn get pausedUntilMs => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Scheduled outbound SMS messages persisted across app restarts on Android/IO.
@DataClassName('ScheduledMessageRow')
@TableIndex(name: 'idx_scheduled_messages_due', columns: {#scheduledAtMs})
class ScheduledMessages extends Table {
  @override
  String get tableName => 'scheduled_messages';

  IntColumn get id => integer()();
  IntColumn get threadId => integer()();
  TextColumn get address => text()();
  TextColumn get contactName => text().nullable()();
  TextColumn get body => text()();
  IntColumn get subscriptionId => integer().nullable()();
  IntColumn get scheduledAtMs => integer()();
  IntColumn get createdAtMs => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local SQLite database powered by Drift for Android/IO platforms.
///
/// On Web, use [openAppDatabase] which returns `null` so zero SQLite/browser
/// storage is ever touched.
@DriftDatabase(
  tables: [
    ThreadMetas,
    MessageMetas,
    Labels,
    BlockedSenders,
    MoneySmsRecords,
    Transactions,
    TransactionSources,
    Merchants,
    Categories,
    KnownSenders,
    BackfillStates,
    ScheduledMessages,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Opens the platform database, returning `null` on Web.
  static AppDatabase? openAppDatabase() {
    final executor = createDatabaseConnection();
    if (executor == null) return null;
    return AppDatabase(executor);
  }

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await _createSearchIndexAndTriggers();
          await seedStarterData();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(scheduledMessages);
          }
          if (from < 3) {
            await m.addColumn(moneySmsRecords, moneySmsRecords.attemptCount);
            await m.addColumn(
              moneySmsRecords,
              moneySmsRecords.cloudSyncedAtMs,
            );
            await m.addColumn(backfillStates, backfillStates.scanWatermarkMs);
            await m.addColumn(backfillStates, backfillStates.scanFloorMs);
            await m.addColumn(backfillStates, backfillStates.pausedUntilMs);
          }
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
          await _createSearchIndexAndTriggers();
          await seedStarterData();
        },
      );

  Future<void> _createSearchIndexAndTriggers() async {
    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS search_index USING fts5(
        sms_id UNINDEXED,
        body,
        sender,
        tokenize='unicode61'
      )
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS trg_message_meta_after_delete
      AFTER DELETE ON message_meta
      BEGIN
        DELETE FROM search_index WHERE sms_id = CAST(OLD.sms_id AS TEXT);
      END
    ''');
  }

  /// Idempotently seeds starter expense categories and Indian bank/UPI senders.
  Future<void> seedStarterData() async {
    await batch((Batch b) {
      b.insertAll(
        categories,
        [
          for (final c in StarterCategories.defaults)
            CategoriesCompanion.insert(
              id: c.id,
              name: c.name,
              iconName: Value(c.iconName),
              colorValue: c.colorValue,
              budgetPaise: Value(c.budgetPaise),
              sortOrder: Value(c.sortOrder),
              isDefault: Value(c.isDefault),
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      b.insertAll(
        knownSenders,
        [
          for (final ks in StarterKnownSenders.defaults)
            KnownSendersCompanion.insert(
              id: ks.id,
              senderPattern: ks.senderPattern,
              bankOrBrandName: ks.bankOrBrandName,
              defaultInstrument: Value(ks.defaultInstrument?.name),
              isEnabled: Value(ks.isEnabled),
              isUserAdded: Value(ks.isUserAdded),
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );
    });
  }

  /// Upserts a single SMS entry into the FTS5 `search_index` virtual table.
  Future<void> upsertSearchIndex({
    required int smsId,
    required String body,
    required String sender,
  }) async {
    await transaction(() async {
      await customStatement(
        'DELETE FROM search_index WHERE sms_id = ?',
        [smsId.toString()],
      );
      await customStatement(
        'INSERT INTO search_index (sms_id, body, sender) VALUES (?, ?, ?)',
        [smsId.toString(), body, sender],
      );
    });
  }

  /// Upserts a batch of SMS entries into the FTS5 `search_index` virtual table.
  Future<void> upsertSearchIndexBatch(
    List<({int smsId, String body, String sender})> entries,
  ) async {
    if (entries.isEmpty) return;
    await transaction(() async {
      for (final entry in entries) {
        await customStatement(
          'DELETE FROM search_index WHERE sms_id = ?',
          [entry.smsId.toString()],
        );
        await customStatement(
          'INSERT INTO search_index (sms_id, body, sender) VALUES (?, ?, ?)',
          [entry.smsId.toString(), entry.body, entry.sender],
        );
      }
    });
  }

  /// Removes a single SMS entry from the FTS5 `search_index`.
  Future<void> removeSearchIndex(int smsId) async {
    await customStatement(
      'DELETE FROM search_index WHERE sms_id = ?',
      [smsId.toString()],
    );
  }

  /// Removes all indexed SMS entries belonging to [threadId] via `message_meta`.
  Future<void> removeSearchIndexForThread(int threadId) async {
    await customStatement(
      '''
      DELETE FROM search_index
      WHERE sms_id IN (
        SELECT CAST(sms_id AS TEXT) FROM message_meta WHERE thread_id = ?
      )
      ''',
      [threadId],
    );
  }

  /// Clears all entries from the FTS5 `search_index`.
  Future<void> clearSearchIndex() async {
    await customStatement('DELETE FROM search_index');
  }

  /// Searches `search_index` using sanitized FTS5 prefix tokens and returns
  /// matching `sms_id` values ordered by FTS5 BM25 relevance.
  Future<List<int>> searchSmsIds(
    String rawQuery, {
    int limit = 50,
    int offset = 0,
  }) async {
    final ftsQuery = buildSafeFtsQuery(rawQuery);
    if (ftsQuery.isEmpty) return const <int>[];

    final rows = await customSelect(
      '''
      SELECT CAST(sms_id AS INTEGER) AS sms_id
      FROM search_index
      WHERE search_index MATCH ?
      ORDER BY rank
      LIMIT ? OFFSET ?
      ''',
      variables: [
        Variable.withString(ftsQuery),
        Variable.withInt(limit),
        Variable.withInt(offset),
      ],
    ).get();

    return rows
        .map((row) => row.read<int>('sms_id'))
        .toList(growable: false);
  }

  /// Converts arbitrary user text into a safe FTS5 query string with quoted
  /// prefix tokens (safely handling `-`, `@`, `.`, `₹`, etc.).
  static String buildSafeFtsQuery(String rawQuery) {
    final tokens = rawQuery
        .trim()
        .split(RegExp(r'\s+'))
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) return '';

    final escapedTokens = tokens.map((token) {
      final escaped = token.replaceAll('"', '""');
      return '"$escaped"*';
    });
    return escapedTokens.join(' ');
  }
}
