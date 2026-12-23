import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scroll/src/data/db/app_database.dart';
import 'package:scroll/src/domain/entities/expense_entities.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    // Trigger database open/migration/seeding.
    await db.select(db.categories).get();
  });

  tearDown(() async {
    await db.close();
  });

  test('creates all required Drift tables, indexes, and FTS5 virtual table',
      () async {
    final tablesRows = await db.customSelect(
      "SELECT name, type FROM sqlite_master WHERE type IN ('table', 'index')",
    ).get();

    final tables = tablesRows
        .where((r) => r.read<String>('type') == 'table')
        .map((r) => r.read<String>('name'))
        .toSet();
    final indexes = tablesRows
        .where((r) => r.read<String>('type') == 'index')
        .map((r) => r.read<String>('name'))
        .toSet();

    expect(
      tables,
      containsAll(<String>[
        'thread_meta',
        'message_meta',
        'labels',
        'blocked_senders',
        'money_sms',
        'transactions',
        'transaction_sources',
        'merchants',
        'categories',
        'known_senders',
        'backfill_state',
        'scheduled_messages',
        'search_index',
      ]),
    );

    expect(
      indexes,
      containsAll(<String>[
        'idx_transactions_ref_id',
        'idx_transactions_amount_time',
        'idx_money_sms_status',
        'idx_scheduled_messages_due',
      ]),
    );
  });

  test('seeds starter categories and Indian bank/UPI known_senders idempotently',
      () async {
    await db.seedStarterData();

    final cats = await db.select(db.categories).get();
    expect(cats.length, StarterCategories.defaults.length);
    expect(
      cats.map((c) => c.name),
      containsAll(<String>[
        'Food',
        'Travel',
        'Bills',
        'Shopping',
        'Transfers',
        'Other',
      ]),
    );

    final senders = await db.select(db.knownSenders).get();
    expect(senders.length, StarterKnownSenders.defaults.length);
    expect(
      senders.map((s) => s.senderPattern),
      containsAll(<String>['HDFCBK', 'ICICIB', 'SBIINB', 'AXISBK', 'PHNEPE']),
    );
  });

  test('FTS5 search_index supports upsert, safe special-char queries, and delete trigger',
      () async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await db.into(db.messageMetas).insert(
          MessageMetasCompanion.insert(
            smsId: const Value(101),
            threadId: 1,
            sender: 'AD-HDFCBK',
            tab: const Value('transactions'),
            updatedAtMs: nowMs,
          ),
        );
    await db.into(db.messageMetas).insert(
          MessageMetasCompanion.insert(
            smsId: const Value(102),
            threadId: 2,
            sender: 'JM-SWIGGY',
            tab: const Value('otp'),
            updatedAtMs: nowMs,
          ),
        );

    await db.upsertSearchIndexBatch([
      (
        smsId: 101,
        body: 'Rs.349.00 debited to VPA swiggy@icici Ref 435612987654',
        sender: 'HDFC Bank AD-HDFCBK',
      ),
      (
        smsId: 102,
        body: '482910 is your Swiggy OTP to login',
        sender: 'Swiggy JM-SWIGGY',
      ),
    ]);

    expect(await db.searchSmsIds('swiggy'), unorderedEquals(<int>[101, 102]));
    expect(await db.searchSmsIds('AD-HDFCBK'), equals(<int>[101]));
    expect(await db.searchSmsIds('swiggy@icici'), equals(<int>[101]));
    expect(await db.searchSmsIds('482910'), equals(<int>[102]));

    // Trigger test: deleting from message_meta removes entry from search_index.
    await (db.delete(db.messageMetas)..where((m) => m.smsId.equals(101))).go();
    expect(await db.searchSmsIds('AD-HDFCBK'), isEmpty);
    expect(await db.searchSmsIds('swiggy'), equals(<int>[102]));

    await db.removeSearchIndex(102);
    expect(await db.searchSmsIds('swiggy'), isEmpty);
  });

  test('query plans use indexes on transactions and money_sms', () async {
    final refPlan = await db.customSelect(
      'EXPLAIN QUERY PLAN SELECT * FROM transactions WHERE ref_id = ?',
      variables: [Variable.withString('435612987654')],
    ).get();
    final refPlanText =
        refPlan.map((r) => r.data.values.join(' ')).join('\n');
    expect(refPlanText, contains('idx_transactions_ref_id'));

    final fuzzyPlan = await db.customSelect(
      'EXPLAIN QUERY PLAN SELECT * FROM transactions WHERE amount_paise = ? AND txn_time BETWEEN ? AND ?',
      variables: [
        Variable.withInt(28500),
        Variable.withInt(1000),
        Variable.withInt(2000),
      ],
    ).get();
    final fuzzyPlanText =
        fuzzyPlan.map((r) => r.data.values.join(' ')).join('\n');
    expect(fuzzyPlanText, contains('idx_transactions_amount_time'));

    final moneyStatusPlan = await db.customSelect(
      'EXPLAIN QUERY PLAN SELECT * FROM money_sms WHERE status = ?',
      variables: [Variable.withString('pending')],
    ).get();
    final moneyStatusText =
        moneyStatusPlan.map((r) => r.data.values.join(' ')).join('\n');
    expect(moneyStatusText, contains('idx_money_sms_status'));
  });
}
