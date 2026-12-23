import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/entities/expense_entities.dart';
import '../../domain/repositories/expense_repository.dart';
import '../db/app_database.dart';

/// Implements [ExpenseRepository] backed by [AppDatabase] (Drift/SQLite) on
/// Android/IO, or a strictly in-memory store when [database] is `null` (Web/demo).
class ExpenseRepositoryImpl implements ExpenseRepository {
  ExpenseRepositoryImpl({
    AppDatabase? database,
    DateTime Function()? clock,
  })  : _db = database,
        _clock = clock ?? DateTime.now {
    if (_db == null) {
      for (final category in StarterCategories.defaults) {
        _memCategories[category.id] = category;
      }
      for (final sender in StarterKnownSenders.defaults) {
        _memKnownSenders[sender.id] = sender;
      }
    }
  }

  final AppDatabase? _db;
  final DateTime Function() _clock;

  // Strictly in-memory stores for Web/demo mode (zero browser persistence).
  final Map<String, MoneyTransaction> _memTransactions =
      <String, MoneyTransaction>{};
  final Map<int, MoneySmsRecord> _memMoneySms = <int, MoneySmsRecord>{};
  final Map<String, ExpenseCategory> _memCategories =
      <String, ExpenseCategory>{};
  final Map<String, Merchant> _memMerchants = <String, Merchant>{};
  final Map<String, KnownSender> _memKnownSenders = <String, KnownSender>{};
  BackfillProgress _memBackfillProgress = const BackfillProgress();

  final StreamController<void> _memTxnTicks =
      StreamController<void>.broadcast();
  final StreamController<void> _memMoneySmsTicks =
      StreamController<void>.broadcast();
  final StreamController<void> _memCategoryTicks =
      StreamController<void>.broadcast();
  final StreamController<BackfillProgress> _memBackfillController =
      StreamController<BackfillProgress>.broadcast();

  void _notifyMemTxn() {
    if (!_memTxnTicks.isClosed) _memTxnTicks.add(null);
  }

  void _notifyMemMoneySms() {
    if (!_memMoneySmsTicks.isClosed) _memMoneySmsTicks.add(null);
  }

  void _notifyMemCategories() {
    if (!_memCategoryTicks.isClosed) _memCategoryTicks.add(null);
  }

  @override
  Stream<List<MoneyTransaction>> watchTransactions({
    DateTime? from,
    DateTime? to,
    String? categoryId,
    TransactionDirection? direction,
    TransactionKind? kind,
  }) async* {
    final db = _db;
    if (db == null) {
      yield await getTransactions(
        from: from,
        to: to,
        categoryId: categoryId,
        direction: direction,
        kind: kind,
      );
      await for (final _ in _memTxnTicks.stream) {
        yield await getTransactions(
          from: from,
          to: to,
          categoryId: categoryId,
          direction: direction,
          kind: kind,
        );
      }
      return;
    }

    await for (final _ in db.select(db.transactions).watch()) {
      yield await getTransactions(
        from: from,
        to: to,
        categoryId: categoryId,
        direction: direction,
        kind: kind,
      );
    }
  }

  @override
  Future<List<MoneyTransaction>> getTransactions({
    DateTime? from,
    DateTime? to,
    String? categoryId,
    TransactionDirection? direction,
    TransactionKind? kind,
    int limit = 200,
    int offset = 0,
  }) async {
    final db = _db;
    if (db == null) {
      final filtered = _memTransactions.values.where((txn) {
        if (from != null && txn.txnTime.isBefore(from)) return false;
        if (to != null && txn.txnTime.isAfter(to)) return false;
        if (categoryId != null && txn.categoryId != categoryId) return false;
        if (direction != null && txn.direction != direction) return false;
        if (kind != null && txn.kind != kind) return false;
        return true;
      }).toList(growable: false)
        ..sort((a, b) => b.txnTime.compareTo(a.txnTime));
      if (offset >= filtered.length) return const <MoneyTransaction>[];
      final end = (offset + limit).clamp(0, filtered.length);
      return filtered.sublist(offset, end);
    }

    final query = db.select(db.transactions)
      ..where(($TransactionsTable t) {
        Expression<bool> pred = const Constant(true);
        if (from != null) {
          pred = pred &
              t.txnTime.isBiggerOrEqualValue(from.millisecondsSinceEpoch);
        }
        if (to != null) {
          pred = pred &
              t.txnTime.isSmallerOrEqualValue(to.millisecondsSinceEpoch);
        }
        if (categoryId != null) {
          pred = pred & t.categoryId.equals(categoryId);
        }
        if (direction != null) {
          pred = pred & t.direction.equals(direction.name);
        }
        if (kind != null) {
          pred = pred & t.kind.equals(kind.name);
        }
        return pred;
      })
      ..orderBy([
        ($TransactionsTable t) => OrderingTerm.desc(t.txnTime),
      ])
      ..limit(limit, offset: offset);

    final rows = await query.get();
    return _hydrateTransactions(db, rows);
  }

  @override
  Future<MoneyTransaction?> getTransactionById(String id) async {
    final db = _db;
    if (db == null) return _memTransactions[id];
    final row = await (db.select(db.transactions)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    final hydrated = await _hydrateTransactions(db, [row]);
    return hydrated.isEmpty ? null : hydrated.first;
  }

  @override
  Future<List<MoneyTransaction>> findTransactionsByRefId(String refId) async {
    final normalized = refId.trim();
    if (normalized.isEmpty) return const <MoneyTransaction>[];
    final db = _db;
    if (db == null) {
      return _memTransactions.values
          .where((t) => t.refId?.trim().toLowerCase() == normalized.toLowerCase())
          .toList(growable: false);
    }
    final rows = await (db.select(db.transactions)
          ..where((t) => t.refId.equals(normalized)))
        .get();
    return _hydrateTransactions(db, rows);
  }

  @override
  Future<List<MoneyTransaction>> findCandidateTransactionsForFuzzyMatch({
    required int amountPaise,
    required TransactionDirection direction,
    required DateTime windowStart,
    required DateTime windowEnd,
  }) async {
    final db = _db;
    if (db == null) {
      return _memTransactions.values.where((t) {
        if (t.amountPaise != amountPaise) return false;
        if (t.direction != direction) return false;
        return !t.txnTime.isBefore(windowStart) && !t.txnTime.isAfter(windowEnd);
      }).toList(growable: false);
    }

    final rows = await (db.select(db.transactions)
          ..where(
            (t) =>
                t.amountPaise.equals(amountPaise) &
                t.direction.equals(direction.name) &
                t.txnTime
                    .isBiggerOrEqualValue(windowStart.millisecondsSinceEpoch) &
                t.txnTime.isSmallerOrEqualValue(windowEnd.millisecondsSinceEpoch),
          ))
        .get();
    return _hydrateTransactions(db, rows);
  }

  @override
  Future<MoneyTransaction> saveTransaction(MoneyTransaction transaction) async {
    await saveTransactions([transaction]);
    return transaction;
  }

  @override
  Future<void> saveTransactions(List<MoneyTransaction> transactions) async {
    if (transactions.isEmpty) return;
    final db = _db;
    if (db == null) {
      for (final txn in transactions) {
        _memTransactions[txn.id] = txn;
      }
      _notifyMemTxn();
      return;
    }

    final nowMs = _clock().millisecondsSinceEpoch;
    await db.transaction(() async {
      for (final txn in transactions) {
        await db.into(db.transactions).insertOnConflictUpdate(
              TransactionsCompanion.insert(
                id: txn.id,
                kind: txn.kind.name,
                direction: txn.direction.name,
                amountPaise: txn.amountPaise,
                currency: Value(txn.currency),
                instrument: Value(txn.instrument.name),
                accountLast4: Value(txn.accountLast4),
                bankName: Value(txn.bankName),
                merchantId: Value(txn.merchantId),
                merchantRaw: Value(txn.merchantRaw),
                merchantDisplay: Value(txn.merchantDisplay),
                counterparty: Value(txn.counterparty),
                categoryId: Value(txn.categoryId),
                refId: Value(txn.refId?.trim()),
                txnTime: txn.txnTime.millisecondsSinceEpoch,
                balanceAfterPaise: Value(txn.balanceAfterPaise),
                confidenceMilli: Value(
                  (txn.confidence * 1000).round().clamp(0, 1000),
                ),
                notes: Value(txn.notes),
                isUserEdited: Value(txn.isUserEdited),
                isVerified: Value(txn.isVerified),
                createdAtMs: txn.createdAt.millisecondsSinceEpoch,
                updatedAtMs: txn.updatedAt.millisecondsSinceEpoch,
              ),
            );

        await (db.delete(db.transactionSources)
              ..where((s) => s.transactionId.equals(txn.id)))
            .go();

        for (final smsId in txn.sourceSmsIds.toSet()) {
          await db.into(db.transactionSources).insertOnConflictUpdate(
                TransactionSourcesCompanion.insert(
                  transactionId: txn.id,
                  smsId: smsId,
                  linkedAtMs: nowMs,
                ),
              );
        }
      }
    });
  }

  @override
  Future<void> deleteTransaction(String transactionId) async {
    final db = _db;
    if (db == null) {
      _memTransactions.remove(transactionId);
      _notifyMemTxn();
      return;
    }
    await db.transaction(() async {
      await (db.delete(db.transactionSources)
            ..where((s) => s.transactionId.equals(transactionId)))
          .go();
      await (db.delete(db.transactions)
            ..where((t) => t.id.equals(transactionId)))
          .go();
    });
  }

  @override
  Future<void> linkSmsToTransaction(String transactionId, int smsId) async {
    final now = _clock();
    final db = _db;
    if (db == null) {
      final existing = _memTransactions[transactionId];
      if (existing != null && !existing.sourceSmsIds.contains(smsId)) {
        _memTransactions[transactionId] = existing.copyWith(
          sourceSmsIds: [...existing.sourceSmsIds, smsId],
          updatedAt: now,
        );
        _notifyMemTxn();
      }
      return;
    }

    await db.transaction(() async {
      await db.into(db.transactionSources).insertOnConflictUpdate(
            TransactionSourcesCompanion.insert(
              transactionId: transactionId,
              smsId: smsId,
              linkedAtMs: now.millisecondsSinceEpoch,
            ),
          );
      await (db.update(db.transactions)
            ..where((t) => t.id.equals(transactionId)))
          .write(
        TransactionsCompanion(
          updatedAtMs: Value(now.millisecondsSinceEpoch),
        ),
      );
    });
  }

  @override
  Future<void> unlinkSmsFromTransaction(String transactionId, int smsId) async {
    final now = _clock();
    final db = _db;
    if (db == null) {
      final existing = _memTransactions[transactionId];
      if (existing != null) {
        _memTransactions[transactionId] = existing.copyWith(
          sourceSmsIds:
              existing.sourceSmsIds.where((id) => id != smsId).toList(),
          updatedAt: now,
        );
        _notifyMemTxn();
      }
      return;
    }

    await db.transaction(() async {
      await (db.delete(db.transactionSources)
            ..where(
              (s) =>
                  s.transactionId.equals(transactionId) & s.smsId.equals(smsId),
            ))
          .go();
      await (db.update(db.transactions)
            ..where((t) => t.id.equals(transactionId)))
          .write(
        TransactionsCompanion(
          updatedAtMs: Value(now.millisecondsSinceEpoch),
        ),
      );
    });
  }

  @override
  Stream<List<MoneySmsRecord>> watchMoneySms({MoneySmsStatus? status}) async* {
    final db = _db;
    if (db == null) {
      yield await getMoneySms(status: status);
      await for (final _ in _memMoneySmsTicks.stream) {
        yield await getMoneySms(status: status);
      }
      return;
    }

    await for (final _ in db.select(db.moneySmsRecords).watch()) {
      yield await getMoneySms(status: status);
    }
  }

  @override
  Future<List<MoneySmsRecord>> getMoneySms({
    MoneySmsStatus? status,
    int limit = 500,
    int offset = 0,
  }) async {
    final db = _db;
    if (db == null) {
      final filtered = _memMoneySms.values.where((r) {
        if (status != null && r.status != status) return false;
        return true;
      }).toList(growable: false)
        ..sort((a, b) => b.smsTime.compareTo(a.smsTime));
      if (offset >= filtered.length) return const <MoneySmsRecord>[];
      final end = (offset + limit).clamp(0, filtered.length);
      return filtered.sublist(offset, end);
    }

    final query = db.select(db.moneySmsRecords)
      ..where((m) {
        if (status == null) return const Constant(true);
        return m.status.equals(status.name);
      })
      ..orderBy([(m) => OrderingTerm.desc(m.smsTimeMs)])
      ..limit(limit, offset: offset);

    final rows = await query.get();
    return rows.map(_moneySmsFromRow).toList(growable: false);
  }

  @override
  Future<Map<int, MoneySmsIndexEntry>> getMoneySmsIndex() async {
    final db = _db;
    if (db == null) {
      return <int, MoneySmsIndexEntry>{
        for (final r in _memMoneySms.values)
          r.smsId: MoneySmsIndexEntry(
            smsId: r.smsId,
            status: r.status,
            manuallyIncluded: r.manuallyIncluded,
            attemptCount: r.attemptCount,
          ),
      };
    }
    final t = db.moneySmsRecords;
    final rows = await (db.selectOnly(t)
          ..addColumns([t.smsId, t.status, t.manuallyIncluded, t.attemptCount]))
        .get();
    return <int, MoneySmsIndexEntry>{
      for (final row in rows)
        row.read(t.smsId)!: MoneySmsIndexEntry(
          smsId: row.read(t.smsId)!,
          status: _parseEnum(
            MoneySmsStatus.values,
            row.read(t.status),
            MoneySmsStatus.pending,
          ),
          manuallyIncluded: row.read(t.manuallyIncluded) ?? false,
          attemptCount: row.read(t.attemptCount) ?? 0,
        ),
    };
  }

  /// AI drop reasons start with `ai_` (e.g. `ai_notTxn`), except this one,
  /// which means AI was off and the sender filter never ran.
  static const String _aiDisabledDropReason = 'ai_extraction_disabled';

  static bool isCloudSyncCandidate(MoneySmsRecord r) {
    if (r.cloudSyncedAt != null) return false;
    switch (r.status) {
      case MoneySmsStatus.extracted:
      case MoneySmsStatus.failed:
      case MoneySmsStatus.pending:
        return true;
      case MoneySmsStatus.filteredOut:
        final reason = r.dropReason ?? '';
        return reason.startsWith('ai_') && reason != _aiDisabledDropReason;
    }
  }

  @override
  Future<List<MoneySmsRecord>> getUnsyncedMoneySms({int limit = 100}) async {
    final db = _db;
    if (db == null) {
      final list = _memMoneySms.values.where(isCloudSyncCandidate).toList()
        ..sort((a, b) => a.smsTime.compareTo(b.smsTime));
      return list.take(limit).toList(growable: false);
    }
    final t = db.moneySmsRecords;
    final rows = await (db.select(t)
          ..where(
            (m) =>
                m.cloudSyncedAtMs.isNull() &
                (m.status.isIn(<String>[
                      MoneySmsStatus.extracted.name,
                      MoneySmsStatus.failed.name,
                      MoneySmsStatus.pending.name,
                    ]) |
                    (m.status.equals(MoneySmsStatus.filteredOut.name) &
                        m.dropReason.like('ai_%') &
                        m.dropReason.equals(_aiDisabledDropReason).not())),
          )
          ..orderBy([(m) => OrderingTerm.asc(m.smsTimeMs)])
          ..limit(limit))
        .get();
    // Re-check in Dart: SQL LIKE treats '_' as a wildcard.
    return rows
        .map(_moneySmsFromRow)
        .where(isCloudSyncCandidate)
        .toList(growable: false);
  }

  @override
  Future<void> markMoneySmsSynced(List<int> smsIds, DateTime syncedAt) async {
    if (smsIds.isEmpty) return;
    final db = _db;
    if (db == null) {
      for (final id in smsIds) {
        final r = _memMoneySms[id];
        if (r != null) _memMoneySms[id] = r.copyWith(cloudSyncedAt: syncedAt);
      }
      _notifyMemMoneySms();
      return;
    }
    await (db.update(db.moneySmsRecords)..where((m) => m.smsId.isIn(smsIds)))
        .write(
      MoneySmsRecordsCompanion(
        cloudSyncedAtMs: Value(syncedAt.millisecondsSinceEpoch),
      ),
    );
  }

  @override
  Future<MoneySmsRecord?> getMoneySmsById(int smsId) async {
    final db = _db;
    if (db == null) return _memMoneySms[smsId];
    final row = await (db.select(db.moneySmsRecords)
          ..where((m) => m.smsId.equals(smsId)))
        .getSingleOrNull();
    return row == null ? null : _moneySmsFromRow(row);
  }

  @override
  Future<void> saveMoneySms(MoneySmsRecord record) async {
    await saveMoneySmsBatch([record]);
  }

  @override
  Future<void> saveMoneySmsBatch(List<MoneySmsRecord> records) async {
    if (records.isEmpty) return;
    final db = _db;
    if (db == null) {
      for (final r in records) {
        final prevSync = _memMoneySms[r.smsId]?.cloudSyncedAt;
        _memMoneySms[r.smsId] = r.cloudSyncedAt == null && prevSync != null
            ? r.copyWith(cloudSyncedAt: prevSync)
            : r;
      }
      _notifyMemMoneySms();
      return;
    }

    // cloudSyncedAtMs is left out on purpose so a re-save never clears it.
    await db.batch((Batch b) {
      b.insertAllOnConflictUpdate(
        db.moneySmsRecords,
        [
          for (final r in records)
            MoneySmsRecordsCompanion.insert(
              smsId: Value(r.smsId),
              threadId: r.threadId,
              sender: r.sender,
              body: r.body,
              smsTimeMs: r.smsTime.millisecondsSinceEpoch,
              status: r.status.name,
              dropReason: Value(r.dropReason),
              manuallyIncluded: Value(r.manuallyIncluded),
              errorMessage: Value(r.errorMessage),
              extractedTransactionId: Value(r.extractedTransactionId),
              attemptCount: Value(r.attemptCount),
              createdAtMs: r.createdAt.millisecondsSinceEpoch,
              updatedAtMs: r.updatedAt.millisecondsSinceEpoch,
            ),
        ],
      );
    });
  }

  @override
  Future<void> markSmsManuallyIncluded(int smsId) async {
    final now = _clock();
    final db = _db;
    if (db == null) {
      final existing = _memMoneySms[smsId];
      if (existing != null) {
        _memMoneySms[smsId] = existing.copyWith(
          manuallyIncluded: true,
          status: MoneySmsStatus.pending,
          clearDropReason: true,
          clearErrorMessage: true,
          updatedAt: now,
        );
        _notifyMemMoneySms();
      }
      return;
    }

    await (db.update(db.moneySmsRecords)..where((m) => m.smsId.equals(smsId)))
        .write(
      MoneySmsRecordsCompanion(
        manuallyIncluded: const Value(true),
        status: Value(MoneySmsStatus.pending.name),
        dropReason: const Value(null),
        errorMessage: const Value(null),
        updatedAtMs: Value(now.millisecondsSinceEpoch),
      ),
    );
  }

  @override
  Stream<List<ExpenseCategory>> watchCategories() async* {
    final db = _db;
    if (db == null) {
      yield await getCategories();
      await for (final _ in _memCategoryTicks.stream) {
        yield await getCategories();
      }
      return;
    }

    await for (final rows in (db.select(db.categories)
          ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]))
        .watch()) {
      yield rows.map(_categoryFromRow).toList(growable: false);
    }
  }

  @override
  Future<List<ExpenseCategory>> getCategories() async {
    final db = _db;
    if (db == null) {
      final list = _memCategories.values.toList(growable: false)
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    }

    final rows = await (db.select(db.categories)
          ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]))
        .get();
    return rows.map(_categoryFromRow).toList(growable: false);
  }

  @override
  Future<ExpenseCategory> saveCategory(ExpenseCategory category) async {
    final db = _db;
    if (db == null) {
      _memCategories[category.id] = category;
      _notifyMemCategories();
      return category;
    }

    await db.into(db.categories).insertOnConflictUpdate(
          CategoriesCompanion.insert(
            id: category.id,
            name: category.name,
            iconName: Value(category.iconName),
            colorValue: category.colorValue,
            budgetPaise: Value(category.budgetPaise),
            sortOrder: Value(category.sortOrder),
            isDefault: Value(category.isDefault),
          ),
        );
    return category;
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    final db = _db;
    if (db == null) {
      _memCategories.remove(categoryId);
      _notifyMemCategories();
      return;
    }
    await (db.delete(db.categories)..where((c) => c.id.equals(categoryId)))
        .go();
  }

  @override
  Future<List<Merchant>> getMerchants() async {
    final db = _db;
    if (db == null) {
      return List<Merchant>.unmodifiable(_memMerchants.values);
    }
    final rows = await db.select(db.merchants).get();
    return rows.map(_merchantFromRow).toList(growable: false);
  }

  @override
  Future<Merchant?> findMerchantByAlias(String rawMerchant) async {
    final needle = rawMerchant.trim().toLowerCase();
    if (needle.isEmpty) return null;
    final merchants = await getMerchants();
    for (final merchant in merchants) {
      if (merchant.id.toLowerCase() == needle ||
          merchant.displayName.toLowerCase() == needle) {
        return merchant;
      }
      for (final alias in merchant.aliases) {
        if (alias.trim().toLowerCase() == needle) {
          return merchant;
        }
      }
    }
    return null;
  }

  @override
  Future<Merchant> saveMerchant(Merchant merchant) async {
    final db = _db;
    if (db == null) {
      _memMerchants[merchant.id] = merchant;
      return merchant;
    }

    await db.into(db.merchants).insertOnConflictUpdate(
          MerchantsCompanion.insert(
            id: merchant.id,
            displayName: merchant.displayName,
            defaultCategoryId: Value(merchant.defaultCategoryId),
            aliasesJson: Value(jsonEncode(merchant.aliases)),
            isUserCustomized: Value(merchant.isUserCustomized),
          ),
        );
    return merchant;
  }

  @override
  Future<List<KnownSender>> getKnownSenders() async {
    final db = _db;
    if (db == null) {
      return List<KnownSender>.unmodifiable(_memKnownSenders.values);
    }
    final rows = await db.select(db.knownSenders).get();
    return rows.map(_knownSenderFromRow).toList(growable: false);
  }

  @override
  Future<KnownSender> saveKnownSender(KnownSender sender) async {
    final db = _db;
    if (db == null) {
      _memKnownSenders[sender.id] = sender;
      return sender;
    }

    await db.into(db.knownSenders).insertOnConflictUpdate(
          KnownSendersCompanion.insert(
            id: sender.id,
            senderPattern: sender.senderPattern,
            bankOrBrandName: sender.bankOrBrandName,
            defaultInstrument: Value(sender.defaultInstrument?.name),
            isEnabled: Value(sender.isEnabled),
            isUserAdded: Value(sender.isUserAdded),
          ),
        );
    return sender;
  }

  @override
  Future<void> deleteKnownSender(String senderId) async {
    final db = _db;
    if (db == null) {
      _memKnownSenders.remove(senderId);
      return;
    }
    await (db.delete(db.knownSenders)..where((k) => k.id.equals(senderId))).go();
  }

  @override
  Future<BackfillProgress> getBackfillProgress() async {
    final db = _db;
    if (db == null) return _memBackfillProgress;
    final row = await (db.select(db.backfillStates)
          ..where((s) => s.id.equals(1)))
        .getSingleOrNull();
    return row == null ? const BackfillProgress() : _backfillFromRow(row);
  }

  @override
  Stream<BackfillProgress> watchBackfillProgress() async* {
    final db = _db;
    if (db == null) {
      yield _memBackfillProgress;
      yield* _memBackfillController.stream;
      return;
    }
    await for (final row in (db.select(db.backfillStates)
          ..where((s) => s.id.equals(1)))
        .watchSingleOrNull()) {
      yield row == null ? const BackfillProgress() : _backfillFromRow(row);
    }
  }

  @override
  Future<void> saveBackfillProgress(BackfillProgress progress) async {
    final db = _db;
    if (db == null) {
      _memBackfillProgress = progress;
      if (!_memBackfillController.isClosed) {
        _memBackfillController.add(progress);
      }
      return;
    }

    await db.into(db.backfillStates).insertOnConflictUpdate(
          BackfillStatesCompanion.insert(
            id: const Value(1),
            isRunning: Value(progress.isRunning),
            isCompleted: Value(progress.isCompleted),
            totalCandidateSms: Value(progress.totalCandidateSms),
            processedSms: Value(progress.processedSms),
            extractedCount: Value(progress.extractedCount),
            filteredOutCount: Value(progress.filteredOutCount),
            failedCount: Value(progress.failedCount),
            mergedCount: Value(progress.mergedCount),
            lastProcessedSmsId: Value(progress.lastProcessedSmsId),
            lastProcessedSmsTimeMs: Value(
              progress.lastProcessedSmsTime?.millisecondsSinceEpoch,
            ),
            startedAtMs: Value(progress.startedAt?.millisecondsSinceEpoch),
            completedAtMs: Value(progress.completedAt?.millisecondsSinceEpoch),
            currentBatchInfo: Value(progress.currentBatchInfo),
            lastError: Value(progress.lastError),
            scanWatermarkMs:
                Value(progress.scanWatermark?.millisecondsSinceEpoch),
            scanFloorMs: Value(progress.scanFloor?.millisecondsSinceEpoch),
            pausedUntilMs: Value(progress.pausedUntil?.millisecondsSinceEpoch),
          ),
        );
  }

  @override
  Future<void> resetAllExpenseData() async {
    final db = _db;
    if (db == null) {
      _memTransactions.clear();
      _memMoneySms.clear();
      _memBackfillProgress = const BackfillProgress();
      _notifyMemTxn();
      _notifyMemMoneySms();
      if (!_memBackfillController.isClosed) {
        _memBackfillController.add(_memBackfillProgress);
      }
      return;
    }

    await db.transaction(() async {
      await db.delete(db.transactionSources).go();
      await db.delete(db.transactions).go();
      await db.delete(db.moneySmsRecords).go();
      await db.delete(db.backfillStates).go();
    });
  }

  Future<void> dispose() async {
    await _memTxnTicks.close();
    await _memMoneySmsTicks.close();
    await _memCategoryTicks.close();
    await _memBackfillController.close();
  }

  Future<List<MoneyTransaction>> _hydrateTransactions(
    AppDatabase db,
    List<TransactionRow> rows,
  ) async {
    if (rows.isEmpty) return const <MoneyTransaction>[];
    final ids = rows.map((r) => r.id).toList(growable: false);
    final sourceRows = await (db.select(db.transactionSources)
          ..where((s) => s.transactionId.isIn(ids)))
        .get();

    final sourcesByTxn = <String, List<int>>{};
    for (final src in sourceRows) {
      sourcesByTxn.putIfAbsent(src.transactionId, () => <int>[]).add(src.smsId);
    }

    return rows.map((row) {
      final smsIds = sourcesByTxn[row.id] ?? const <int>[];
      return MoneyTransaction(
        id: row.id,
        kind: _parseEnum(
          TransactionKind.values,
          row.kind,
          TransactionKind.notTxn,
        ),
        direction: _parseEnum(
          TransactionDirection.values,
          row.direction,
          TransactionDirection.none,
        ),
        amountPaise: row.amountPaise,
        currency: row.currency,
        instrument: _parseEnum(
          Instrument.values,
          row.instrument,
          Instrument.unknown,
        ),
        accountLast4: row.accountLast4,
        bankName: row.bankName,
        merchantId: row.merchantId,
        merchantRaw: row.merchantRaw,
        merchantDisplay: row.merchantDisplay,
        counterparty: row.counterparty,
        categoryId: row.categoryId,
        refId: row.refId,
        txnTime: DateTime.fromMillisecondsSinceEpoch(row.txnTime),
        balanceAfterPaise: row.balanceAfterPaise,
        sourceSmsIds: List<int>.unmodifiable(smsIds),
        confidence: row.confidenceMilli / 1000.0,
        notes: row.notes,
        isUserEdited: row.isUserEdited,
        isVerified: row.isVerified,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAtMs),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAtMs),
      );
    }).toList(growable: false);
  }

  static MoneySmsRecord _moneySmsFromRow(MoneySmsRow row) {
    return MoneySmsRecord(
      smsId: row.smsId,
      threadId: row.threadId,
      sender: row.sender,
      body: row.body,
      smsTime: DateTime.fromMillisecondsSinceEpoch(row.smsTimeMs),
      status: _parseEnum(
        MoneySmsStatus.values,
        row.status,
        MoneySmsStatus.pending,
      ),
      dropReason: row.dropReason,
      manuallyIncluded: row.manuallyIncluded,
      errorMessage: row.errorMessage,
      extractedTransactionId: row.extractedTransactionId,
      attemptCount: row.attemptCount,
      cloudSyncedAt: row.cloudSyncedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.cloudSyncedAtMs!),
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAtMs),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAtMs),
    );
  }

  static ExpenseCategory _categoryFromRow(CategoryRow row) {
    return ExpenseCategory(
      id: row.id,
      name: row.name,
      iconName: row.iconName,
      colorValue: row.colorValue,
      budgetPaise: row.budgetPaise,
      sortOrder: row.sortOrder,
      isDefault: row.isDefault,
    );
  }

  static Merchant _merchantFromRow(MerchantRow row) {
    final decoded = _decodeStringList(row.aliasesJson);
    return Merchant(
      id: row.id,
      displayName: row.displayName,
      defaultCategoryId: row.defaultCategoryId,
      aliases: decoded,
      isUserCustomized: row.isUserCustomized,
    );
  }

  static KnownSender _knownSenderFromRow(KnownSenderRow row) {
    return KnownSender(
      id: row.id,
      senderPattern: row.senderPattern,
      bankOrBrandName: row.bankOrBrandName,
      defaultInstrument: row.defaultInstrument == null
          ? null
          : _parseEnum(
              Instrument.values,
              row.defaultInstrument,
              Instrument.unknown,
            ),
      isEnabled: row.isEnabled,
      isUserAdded: row.isUserAdded,
    );
  }

  static BackfillProgress _backfillFromRow(BackfillStateRow row) {
    return BackfillProgress(
      isRunning: row.isRunning,
      isCompleted: row.isCompleted,
      totalCandidateSms: row.totalCandidateSms,
      processedSms: row.processedSms,
      extractedCount: row.extractedCount,
      filteredOutCount: row.filteredOutCount,
      failedCount: row.failedCount,
      mergedCount: row.mergedCount,
      lastProcessedSmsId: row.lastProcessedSmsId,
      lastProcessedSmsTime: row.lastProcessedSmsTimeMs != null
          ? DateTime.fromMillisecondsSinceEpoch(row.lastProcessedSmsTimeMs!)
          : null,
      startedAt: row.startedAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(row.startedAtMs!)
          : null,
      completedAt: row.completedAtMs != null
          ? DateTime.fromMillisecondsSinceEpoch(row.completedAtMs!)
          : null,
      currentBatchInfo: row.currentBatchInfo,
      lastError: row.lastError,
      scanWatermark: row.scanWatermarkMs != null
          ? DateTime.fromMillisecondsSinceEpoch(row.scanWatermarkMs!)
          : null,
      scanFloor: row.scanFloorMs != null
          ? DateTime.fromMillisecondsSinceEpoch(row.scanFloorMs!)
          : null,
      pausedUntil: row.pausedUntilMs != null
          ? DateTime.fromMillisecondsSinceEpoch(row.pausedUntilMs!)
          : null,
    );
  }

  static List<String> _decodeStringList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList(growable: false);
      }
    } on FormatException {
      // Ignore malformed JSON and fall back to empty list.
    }
    return const <String>[];
  }

  static T _parseEnum<T extends Enum>(
    List<T> values,
    String? name,
    T fallback,
  ) {
    if (name == null || name.isEmpty) return fallback;
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
