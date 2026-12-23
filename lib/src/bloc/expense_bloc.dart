import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/expense_entities.dart';
import '../domain/entities/sms_entities.dart';
import '../domain/expense/deduper.dart';
import '../domain/repositories/expense_repository.dart';
import '../domain/repositories/sms_repository.dart';

/// Spend breakdown row for an expense category (in integer paise).
class CategorySpendBreakdown extends Equatable {
  const CategorySpendBreakdown({
    required this.category,
    required this.amountPaise,
    required this.transactionCount,
  });

  final ExpenseCategory category;
  final int amountPaise;
  final int transactionCount;

  @override
  List<Object?> get props => <Object?>[category, amountPaise, transactionCount];
}

/// Spend breakdown row for a merchant/counterparty (in integer paise).
class MerchantSpendBreakdown extends Equatable {
  const MerchantSpendBreakdown({
    required this.merchantName,
    required this.amountPaise,
    required this.transactionCount,
    required this.categoryId,
  });

  final String merchantName;
  final int amountPaise;
  final int transactionCount;
  final String categoryId;

  @override
  List<Object?> get props => <Object?>[
        merchantName,
        amountPaise,
        transactionCount,
        categoryId,
      ];
}

sealed class ExpenseEvent extends Equatable {
  const ExpenseEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ExpenseStarted extends ExpenseEvent {
  const ExpenseStarted();
}

final class _ExpenseTransactionsUpdated extends ExpenseEvent {
  const _ExpenseTransactionsUpdated(this.transactions);
  final List<MoneyTransaction> transactions;

  @override
  List<Object?> get props => <Object?>[transactions];
}

final class _ExpenseCategoriesUpdated extends ExpenseEvent {
  const _ExpenseCategoriesUpdated(this.categories);
  final List<ExpenseCategory> categories;

  @override
  List<Object?> get props => <Object?>[categories];
}

final class _ExpenseBackfillUpdated extends ExpenseEvent {
  const _ExpenseBackfillUpdated(this.progress);
  final BackfillProgress progress;

  @override
  List<Object?> get props => <Object?>[progress];
}

final class _ExpenseError extends ExpenseEvent {
  const _ExpenseError(this.error);
  final String error;

  @override
  List<Object?> get props => <Object?>[error];
}

final class ExpenseMonthChanged extends ExpenseEvent {
  const ExpenseMonthChanged(this.month);
  final DateTime? month;

  @override
  List<Object?> get props => <Object?>[month];
}

final class ExpenseCategoryFilterChanged extends ExpenseEvent {
  const ExpenseCategoryFilterChanged(this.categoryId);
  final String? categoryId;

  @override
  List<Object?> get props => <Object?>[categoryId];
}

final class ExpenseBackfillRequested extends ExpenseEvent {
  const ExpenseBackfillRequested();
}

final class ExpenseTransactionSaved extends ExpenseEvent {
  const ExpenseTransactionSaved(this.transaction);
  final MoneyTransaction transaction;

  @override
  List<Object?> get props => <Object?>[transaction];
}

final class ExpenseTransactionDeleted extends ExpenseEvent {
  const ExpenseTransactionDeleted(this.transactionId);
  final String transactionId;

  @override
  List<Object?> get props => <Object?>[transactionId];
}

final class ExpenseSourceSmsSplitRequested extends ExpenseEvent {
  const ExpenseSourceSmsSplitRequested({
    required this.transaction,
    required this.smsId,
  });

  final MoneyTransaction transaction;
  final int smsId;

  @override
  List<Object?> get props => <Object?>[transaction, smsId];
}

final class ExpenseSourceSmsUnlinked extends ExpenseEvent {
  const ExpenseSourceSmsUnlinked({
    required this.transactionId,
    required this.smsId,
  });

  final String transactionId;
  final int smsId;

  @override
  List<Object?> get props => <Object?>[transactionId, smsId];
}

final class ExpenseStatusCleared extends ExpenseEvent {
  const ExpenseStatusCleared();
}

class ExpenseState extends Equatable {
  const ExpenseState({
    this.allTransactions = const <MoneyTransaction>[],
    this.periodTransactions = const <MoneyTransaction>[],
    this.visibleTransactions = const <MoneyTransaction>[],
    this.categories = StarterCategories.defaults,
    this.summary = const ExpenseSummary(
      totalSpendPaise: 0,
      totalCreditPaise: 0,
      totalRefundsPaise: 0,
      totalTransfersPaise: 0,
      netSpendPaise: 0,
      spendTransactionCount: 0,
      spendByCategoryPaise: <String, int>{},
    ),
    this.categoryBreakdowns = const <CategorySpendBreakdown>[],
    this.merchantBreakdowns = const <MerchantSpendBreakdown>[],
    this.backfillProgress = const BackfillProgress(),
    this.selectedMonth,
    this.selectedCategoryId,
    this.isLoading = true,
    this.error,
    this.statusMessage,
  });

  final List<MoneyTransaction> allTransactions;
  final List<MoneyTransaction> periodTransactions;
  final List<MoneyTransaction> visibleTransactions;
  final List<ExpenseCategory> categories;
  final ExpenseSummary summary;
  final List<CategorySpendBreakdown> categoryBreakdowns;
  final List<MerchantSpendBreakdown> merchantBreakdowns;
  final BackfillProgress backfillProgress;
  final DateTime? selectedMonth;
  final String? selectedCategoryId;
  final bool isLoading;
  final String? error;
  final String? statusMessage;

  String get backfillStatusText =>
      'Reading ${backfillProgress.processedSms} messages, found ${backfillProgress.extractedCount} payments';

  ExpenseCategory categoryForId(String categoryId) {
    for (final cat in categories) {
      if (cat.id == categoryId) return cat;
    }
    return StarterCategories.defaults.last;
  }

  ExpenseState copyWith({
    List<MoneyTransaction>? allTransactions,
    List<MoneyTransaction>? periodTransactions,
    List<MoneyTransaction>? visibleTransactions,
    List<ExpenseCategory>? categories,
    ExpenseSummary? summary,
    List<CategorySpendBreakdown>? categoryBreakdowns,
    List<MerchantSpendBreakdown>? merchantBreakdowns,
    BackfillProgress? backfillProgress,
    DateTime? selectedMonth,
    bool clearSelectedMonth = false,
    String? selectedCategoryId,
    bool clearSelectedCategoryId = false,
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return ExpenseState(
      allTransactions: allTransactions ?? this.allTransactions,
      periodTransactions: periodTransactions ?? this.periodTransactions,
      visibleTransactions: visibleTransactions ?? this.visibleTransactions,
      categories: categories ?? this.categories,
      summary: summary ?? this.summary,
      categoryBreakdowns: categoryBreakdowns ?? this.categoryBreakdowns,
      merchantBreakdowns: merchantBreakdowns ?? this.merchantBreakdowns,
      backfillProgress: backfillProgress ?? this.backfillProgress,
      selectedMonth:
          clearSelectedMonth ? null : (selectedMonth ?? this.selectedMonth),
      selectedCategoryId: clearSelectedCategoryId
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        allTransactions,
        periodTransactions,
        visibleTransactions,
        categories,
        summary,
        categoryBreakdowns,
        merchantBreakdowns,
        backfillProgress,
        selectedMonth,
        selectedCategoryId,
        isLoading,
        error,
        statusMessage,
      ];
}

/// Manages expense ledger, monthly spend summaries (excluding transfers),
/// category/merchant breakdowns, backfill progress, transaction editing, and
/// merged-source SMS splitting.
class ExpenseBloc extends Bloc<ExpenseEvent, ExpenseState> {
  ExpenseBloc({
    required ExpenseRepository expenseRepository,
    required SmsRepository smsRepository,
    Future<void> Function()? onRunBackfill,
    Future<MoneyTransaction?> Function(
      SmsMessage sms, {
      required String parentTransactionId,
    })? onExtractStandaloneForSplit,
  })  : _expenseRepository = expenseRepository,
        _smsRepository = smsRepository,
        _onRunBackfill = onRunBackfill,
        _onExtractStandaloneForSplit = onExtractStandaloneForSplit,
        super(
          ExpenseState(
            selectedMonth: DateTime(DateTime.now().year, DateTime.now().month),
          ),
        ) {
    on<ExpenseStarted>(_onStarted);
    on<_ExpenseTransactionsUpdated>(_onTransactionsUpdated);
    on<_ExpenseCategoriesUpdated>(_onCategoriesUpdated);
    on<_ExpenseBackfillUpdated>(_onBackfillUpdated);
    on<_ExpenseError>(_onError);
    on<ExpenseMonthChanged>(_onMonthChanged);
    on<ExpenseCategoryFilterChanged>(_onCategoryFilterChanged);
    on<ExpenseBackfillRequested>(_onBackfillRequested);
    on<ExpenseTransactionSaved>(_onTransactionSaved);
    on<ExpenseTransactionDeleted>(_onTransactionDeleted);
    on<ExpenseSourceSmsSplitRequested>(_onSourceSmsSplit);
    on<ExpenseSourceSmsUnlinked>(_onSourceSmsUnlinked);
    on<ExpenseStatusCleared>(
      (event, emit) => emit(state.copyWith(clearStatusMessage: true)),
    );
  }

  final ExpenseRepository _expenseRepository;
  final SmsRepository _smsRepository;
  final Future<void> Function()? _onRunBackfill;
  final Future<MoneyTransaction?> Function(
    SmsMessage sms, {
    required String parentTransactionId,
  })? _onExtractStandaloneForSplit;

  StreamSubscription<List<MoneyTransaction>>? _txSub;
  StreamSubscription<List<ExpenseCategory>>? _catSub;
  StreamSubscription<BackfillProgress>? _backfillSub;
  bool _hasAutoAdjustedInitialMonth = false;

  Future<void> _onStarted(
    ExpenseStarted event,
    Emitter<ExpenseState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));

    unawaited(_txSub?.cancel());
    unawaited(_catSub?.cancel());
    unawaited(_backfillSub?.cancel());

    _txSub = _expenseRepository.watchTransactions().listen(
      (txs) {
        if (!isClosed) add(_ExpenseTransactionsUpdated(txs));
      },
      onError: (Object error) {
        if (!isClosed) add(_ExpenseError(error.toString()));
      },
    );

    _catSub = _expenseRepository.watchCategories().listen(
      (cats) {
        if (!isClosed) add(_ExpenseCategoriesUpdated(cats));
      },
      onError: (Object error) {
        if (!isClosed) add(_ExpenseError(error.toString()));
      },
    );

    _backfillSub = _expenseRepository.watchBackfillProgress().listen(
      (progress) {
        if (!isClosed) add(_ExpenseBackfillUpdated(progress));
      },
      onError: (Object error) {
        if (!isClosed) add(_ExpenseError(error.toString()));
      },
    );

    try {
      final cats = await _expenseRepository.getCategories();
      final progress = await _expenseRepository.getBackfillProgress();
      if (isClosed) return;
      emit(
        _recompute(
          state.copyWith(
            categories: cats.isNotEmpty ? cats : StarterCategories.defaults,
            backfillProgress: progress,
          ),
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, error: 'Failed to load expenses: $e'));
    }
  }

  void _onTransactionsUpdated(
    _ExpenseTransactionsUpdated event,
    Emitter<ExpenseState> emit,
  ) {
    final sorted = List<MoneyTransaction>.from(event.transactions)
      ..sort((a, b) => b.txnTime.compareTo(a.txnTime));

    var nextMonth = state.selectedMonth;
    if (!_hasAutoAdjustedInitialMonth && sorted.isNotEmpty && nextMonth != null) {
      _hasAutoAdjustedInitialMonth = true;
      final hasInSelectedMonth = sorted.any(
        (t) =>
            t.txnTime.year == nextMonth!.year &&
            t.txnTime.month == nextMonth.month,
      );
      if (!hasInSelectedMonth) {
        final latest = sorted.first.txnTime;
        nextMonth = DateTime(latest.year, latest.month);
      }
    }

    emit(
      _recompute(
        state.copyWith(
          allTransactions: List<MoneyTransaction>.unmodifiable(sorted),
          selectedMonth: nextMonth,
          isLoading: false,
          clearError: true,
        ),
      ),
    );
  }

  void _onCategoriesUpdated(
    _ExpenseCategoriesUpdated event,
    Emitter<ExpenseState> emit,
  ) {
    final cats = event.categories.isNotEmpty
        ? event.categories
        : StarterCategories.defaults;
    emit(_recompute(state.copyWith(categories: cats)));
  }

  void _onBackfillUpdated(
    _ExpenseBackfillUpdated event,
    Emitter<ExpenseState> emit,
  ) {
    emit(state.copyWith(backfillProgress: event.progress));
  }

  void _onError(_ExpenseError event, Emitter<ExpenseState> emit) {
    emit(state.copyWith(isLoading: false, error: event.error));
  }

  void _onMonthChanged(
    ExpenseMonthChanged event,
    Emitter<ExpenseState> emit,
  ) {
    _hasAutoAdjustedInitialMonth = true;
    emit(
      _recompute(
        state.copyWith(
          selectedMonth: event.month,
          clearSelectedMonth: event.month == null,
        ),
      ),
    );
  }

  void _onCategoryFilterChanged(
    ExpenseCategoryFilterChanged event,
    Emitter<ExpenseState> emit,
  ) {
    emit(
      _recompute(
        state.copyWith(
          selectedCategoryId: event.categoryId,
          clearSelectedCategoryId: event.categoryId == null,
        ),
      ),
    );
  }

  Future<void> _onBackfillRequested(
    ExpenseBackfillRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    if (_onRunBackfill == null) return;
    try {
      await _onRunBackfill();
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: 'Backfill failed: $e'));
    }
  }

  Future<void> _onTransactionSaved(
    ExpenseTransactionSaved event,
    Emitter<ExpenseState> emit,
  ) async {
    try {
      await _expenseRepository.saveTransaction(
        event.transaction.copyWith(
          isUserEdited: true,
          updatedAt: DateTime.now(),
        ),
      );
      if (isClosed) return;
      emit(state.copyWith(statusMessage: 'Transaction updated'));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: 'Could not update transaction: $e'));
    }
  }

  Future<void> _onTransactionDeleted(
    ExpenseTransactionDeleted event,
    Emitter<ExpenseState> emit,
  ) async {
    try {
      await _expenseRepository.deleteTransaction(event.transactionId);
      if (isClosed) return;
      emit(state.copyWith(statusMessage: 'Transaction deleted'));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: 'Could not delete transaction: $e'));
    }
  }

  Future<void> _onSourceSmsSplit(
    ExpenseSourceSmsSplitRequested event,
    Emitter<ExpenseState> emit,
  ) async {
    final tx = event.transaction;
    if (tx.sourceSmsIds.length <= 1) return;
    try {
      await _expenseRepository.unlinkSmsFromTransaction(tx.id, event.smsId);
      final sms = await _smsRepository.getMessageById(event.smsId);
      MoneyTransaction? splitTx;
      if (sms != null && _onExtractStandaloneForSplit != null) {
        splitTx = await _onExtractStandaloneForSplit(
          sms,
          parentTransactionId: tx.id,
        );
      }
      if (splitTx == null) {
        final splitResult = const Deduper().splitTransaction(
          merged: tx,
          smsIdToSplitOut: event.smsId,
        );
        if (splitResult.splitTransactions.isNotEmpty) {
          splitTx = splitResult.splitTransactions.first;
          await _expenseRepository.saveTransaction(splitTx);
        }
      }
      if (isClosed) return;
      emit(
        state.copyWith(
          statusMessage: 'Split SMS #${event.smsId} into separate transaction',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: 'Could not split source SMS: $e'));
    }
  }

  Future<void> _onSourceSmsUnlinked(
    ExpenseSourceSmsUnlinked event,
    Emitter<ExpenseState> emit,
  ) async {
    try {
      await _expenseRepository.unlinkSmsFromTransaction(
        event.transactionId,
        event.smsId,
      );
      if (isClosed) return;
      emit(state.copyWith(statusMessage: 'Source SMS unlinked'));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: 'Could not unlink source SMS: $e'));
    }
  }

  /// Fetches the original [SmsMessage] records linked to a transaction.
  Future<List<SmsMessage>> loadSourceMessages(List<int> smsIds) async {
    final list = <SmsMessage>[];
    for (final id in smsIds) {
      final msg = await _smsRepository.getMessageById(id);
      if (msg != null) list.add(msg);
    }
    return list;
  }

  ExpenseState _recompute(ExpenseState base) {
    final month = base.selectedMonth;
    final periodTxs = month == null
        ? base.allTransactions
        : base.allTransactions
            .where(
              (t) =>
                  t.txnTime.year == month.year &&
                  t.txnTime.month == month.month,
            )
            .toList(growable: false);

    // ExpenseSpendCalculator strictly excludes TransactionDirection.transfer
    // (such as credit card bill payments) from spend totals.
    final summary = ExpenseSpendCalculator.summarize(periodTxs);

    final visible = base.selectedCategoryId == null
        ? periodTxs
        : periodTxs
            .where((t) => t.categoryId == base.selectedCategoryId)
            .toList(growable: false);

    final catCounts = <String, int>{};
    final merchantPaise = <String, int>{};
    final merchantCounts = <String, int>{};
    final merchantCat = <String, String>{};

    for (final txn in periodTxs) {
      if (!txn.countsAsSpend) continue;
      catCounts[txn.categoryId] = (catCounts[txn.categoryId] ?? 0) + 1;

      final merchantName = txn.displayParty;
      merchantPaise[merchantName] =
          (merchantPaise[merchantName] ?? 0) + txn.amountPaise;
      merchantCounts[merchantName] = (merchantCounts[merchantName] ?? 0) + 1;
      merchantCat.putIfAbsent(merchantName, () => txn.categoryId);
    }

    final catBreakdowns = summary.spendByCategoryPaise.entries
        .map(
          (entry) => CategorySpendBreakdown(
            category: base.categoryForId(entry.key),
            amountPaise: entry.value,
            transactionCount: catCounts[entry.key] ?? 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.amountPaise.compareTo(a.amountPaise));

    final merchBreakdowns = merchantPaise.entries
        .map(
          (entry) => MerchantSpendBreakdown(
            merchantName: entry.key,
            amountPaise: entry.value,
            transactionCount: merchantCounts[entry.key] ?? 0,
            categoryId: merchantCat[entry.key] ?? 'other',
          ),
        )
        .toList()
      ..sort((a, b) => b.amountPaise.compareTo(a.amountPaise));

    return base.copyWith(
      periodTransactions: List<MoneyTransaction>.unmodifiable(periodTxs),
      visibleTransactions: List<MoneyTransaction>.unmodifiable(visible),
      summary: summary,
      categoryBreakdowns: List<CategorySpendBreakdown>.unmodifiable(catBreakdowns),
      merchantBreakdowns: List<MerchantSpendBreakdown>.unmodifiable(merchBreakdowns),
    );
  }

  @override
  Future<void> close() async {
    unawaited(_txSub?.cancel());
    unawaited(_catSub?.cancel());
    unawaited(_backfillSub?.cancel());
    return super.close();
  }
}
