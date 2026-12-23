import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/expense_bloc.dart';
import '../../domain/entities/expense_entities.dart';
import '../../domain/entities/sms_entities.dart';
import '../../theme/app_theme.dart';
import '../widgets/formatters.dart';

/// Monthly Expense overview (excluding transfers / CC bill payments), category &
/// merchant breakdowns, backfill progress card, transaction editing, and
/// merged-source SMS split viewer.
class SpendScreen extends StatelessWidget {
  const SpendScreen({
    super.key,
    this.expenseBloc,
  });

  final ExpenseBloc? expenseBloc;

  ExpenseBloc _bloc(BuildContext context) =>
      expenseBloc ?? context.read<ExpenseBloc>();

  Future<void> _showEditTransactionSheet(
    BuildContext context,
    ExpenseBloc bloc,
    ExpenseState state,
    MoneyTransaction tx,
  ) async {
    final partyCtrl = TextEditingController(text: tx.displayParty);
    final amountCtrl = TextEditingController(
      text: (tx.amountPaise / 100).toStringAsFixed(
        tx.amountPaise % 100 == 0 ? 0 : 2,
      ),
    );
    final notesCtrl = TextEditingController(text: tx.notes ?? '');
    var selectedCat = tx.categoryId;
    var selectedDirection = tx.direction;
    var selectedKind = tx.kind;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 16,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Edit transaction',
                        style: Theme.of(sheetCtx).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('edit_tx_party_field'),
                        controller: partyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Merchant / Party',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('edit_tx_amount_field'),
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Amount (₹)',
                          prefixText: '₹ ',
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        key: const Key('edit_tx_category_dropdown'),
                        initialValue: state.categories.any(
                          (c) => c.id == selectedCat,
                        )
                            ? selectedCat
                            : state.categories.first.id,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: state.categories
                            .map(
                              (c) => DropdownMenuItem<String>(
                                value: c.id,
                                child: Text(c.name),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() => selectedCat = val);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<TransactionDirection>(
                        initialValue: selectedDirection,
                        decoration: const InputDecoration(
                          labelText: 'Cashflow type',
                        ),
                        items: const <DropdownMenuItem<TransactionDirection>>[
                          DropdownMenuItem(
                            value: TransactionDirection.debit,
                            child: Text('Expense (counts in spend)'),
                          ),
                          DropdownMenuItem(
                            value: TransactionDirection.transfer,
                            child: Text('Transfer / CC Bill (excluded)'),
                          ),
                          DropdownMenuItem(
                            value: TransactionDirection.credit,
                            child: Text('Income / Credit / Refund'),
                          ),
                          DropdownMenuItem(
                            value: TransactionDirection.none,
                            child: Text('Ignored / Failed'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setSheetState(() {
                              selectedDirection = val;
                              if (val == TransactionDirection.debit &&
                                  selectedKind != TransactionKind.debit) {
                                selectedKind = TransactionKind.debit;
                              } else if (val == TransactionDirection.credit &&
                                  selectedKind == TransactionKind.debit) {
                                selectedKind = TransactionKind.credit;
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Notes (optional)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          TextButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetCtx);
                              bloc.add(ExpenseTransactionDeleted(tx.id));
                            },
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: Theme.of(sheetCtx).colorScheme.error,
                            ),
                            label: Text(
                              'Delete',
                              style: TextStyle(
                                color: Theme.of(sheetCtx).colorScheme.error,
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.pop(sheetCtx),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            key: const Key('save_tx_button'),
                            onPressed: () {
                              final paise = MoneyFormat.parseRupeesToPaise(
                                amountCtrl.text,
                              );
                              if (paise == null || paise <= 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Enter a valid amount'),
                                  ),
                                );
                                return;
                              }
                              final party = partyCtrl.text.trim();
                              bloc.add(
                                ExpenseTransactionSaved(
                                  tx.copyWith(
                                    merchantDisplay:
                                        party.isEmpty ? tx.merchantDisplay : party,
                                    amountPaise: paise,
                                    categoryId: selectedCat,
                                    direction: selectedDirection,
                                    kind: selectedKind,
                                    notes: notesCtrl.text.trim().isEmpty
                                        ? null
                                        : notesCtrl.text.trim(),
                                    clearNotes: notesCtrl.text.trim().isEmpty,
                                  ),
                                ),
                              );
                              Navigator.pop(sheetCtx);
                            },
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    partyCtrl.dispose();
    amountCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _showSourcesSplitSheet(
    BuildContext context,
    ExpenseBloc bloc,
    MoneyTransaction tx,
  ) async {
    final futureMessages = bloc.loadSourceMessages(tx.sourceSmsIds);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: FutureBuilder<List<SmsMessage>>(
              future: futureMessages,
              builder: (ctx, snapshot) {
                final theme = Theme.of(ctx);
                final msgs = snapshot.data ?? const <SmsMessage>[];
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Source SMS (${tx.sourceSmsIds.length})',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tx.sourceSmsIds.length > 1
                          ? 'Bank & UPI app SMS were deduplicated into this single transaction. Split any SMS if they were separate payments.'
                          : 'Single SMS source for this transaction.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (msgs.isEmpty)
                      ...tx.sourceSmsIds.map(
                        (smsId) => Card(
                          child: ListTile(
                            title: Text('SMS #$smsId'),
                            trailing: tx.sourceSmsIds.length > 1
                                ? TextButton.icon(
                                    onPressed: () {
                                      Navigator.pop(sheetCtx);
                                      bloc.add(
                                        ExpenseSourceSmsSplitRequested(
                                          transaction: tx,
                                          smsId: smsId,
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.call_split_rounded),
                                    label: const Text('Split'),
                                  )
                                : null,
                          ),
                        ),
                      )
                    else
                      ...msgs.map(
                        (sms) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Text(
                                        sms.displayName,
                                        style: theme.textTheme.labelLarge,
                                      ),
                                      const Spacer(),
                                      Text(
                                        AppFormatters.formatCompactDateTime(
                                          sms.timestamp,
                                        ),
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(sms.body, style: theme.textTheme.bodySmall),
                                  if (tx.sourceSmsIds.length > 1) ...<Widget>[
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: OutlinedButton.icon(
                                        key: Key('split_sms_${sms.id}'),
                                        onPressed: () {
                                          Navigator.pop(sheetCtx);
                                          bloc.add(
                                            ExpenseSourceSmsSplitRequested(
                                              transaction: tx,
                                              smsId: sms.id,
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.call_split_rounded,
                                          size: 16,
                                        ),
                                        label: const Text(
                                          'Split into separate transaction',
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = _bloc(context);

    return BlocConsumer<ExpenseBloc, ExpenseState>(
      bloc: bloc,
      listener: (context, state) {
        if (state.statusMessage != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.statusMessage!)));
          bloc.add(const ExpenseStatusCleared());
        }
        if (state.error != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.error!)));
        }
      },
      builder: (context, state) {
        final theme = Theme.of(context);
        final density = context.densityTheme;
        final semantics = context.semanticColors;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Expenses'),
            actions: <Widget>[
              TextButton.icon(
                key: const Key('run_backfill_button'),
                onPressed: state.backfillProgress.isRunning
                    ? null
                    : () => bloc.add(const ExpenseBackfillRequested()),
                icon: state.backfillProgress.isRunning
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded, size: 18),
                label: Text(
                  state.backfillProgress.isRunning ? 'Scanning…' : 'Scan SMS',
                ),
              ),
            ],
          ),
          body: state.isLoading && state.allTransactions.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: EdgeInsets.all(density.listTilePadding.left),
                  children: <Widget>[
                    _MonthSelectorBar(
                      selectedMonth: state.selectedMonth,
                      onSelectMonth: (m) => bloc.add(ExpenseMonthChanged(m)),
                    ),
                    SizedBox(height: density.itemSpacing),
                    if (state.backfillProgress.isRunning ||
                        state.backfillProgress.totalCandidateSms > 0 ||
                        state.backfillProgress.processedSms > 0) ...<Widget>[
                      _BackfillProgressCard(
                        progress: state.backfillProgress,
                        statusText: state.backfillStatusText,
                      ),
                      SizedBox(height: density.itemSpacing),
                    ],
                    _MonthlySummaryCard(
                      summary: state.summary,
                      semantics: semantics,
                    ),
                    SizedBox(height: density.sectionSpacing),
                    if (state.categoryBreakdowns.isNotEmpty) ...<Widget>[
                      Row(
                        children: <Widget>[
                          Text(
                            'By category',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          if (state.selectedCategoryId != null)
                            TextButton(
                              onPressed: () => bloc.add(
                                const ExpenseCategoryFilterChanged(null),
                              ),
                              child: const Text('Show all'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Card(
                        child: Padding(
                          padding: density.cardPadding,
                          child: Column(
                            children: state.categoryBreakdowns.map((item) {
                              final total = state.summary.totalSpendPaise;
                              final fraction = total > 0
                                  ? (item.amountPaise / total).clamp(0.0, 1.0)
                                  : 0.0;
                              final isSelected =
                                  state.selectedCategoryId == item.category.id;
                              return InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => bloc.add(
                                  ExpenseCategoryFilterChanged(
                                    isSelected ? null : item.category.id,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                    horizontal: 4,
                                  ),
                                  child: Column(
                                    children: <Widget>[
                                      Row(
                                        children: <Widget>[
                                          CircleAvatar(
                                            radius: 14,
                                            backgroundColor: Color(
                                              item.category.colorValue,
                                            ).withValues(alpha: 0.16),
                                            child: Icon(
                                              AppFormatters.categoryIcon(
                                                item.category.iconName,
                                              ),
                                              size: 16,
                                              color: Color(
                                                item.category.colorValue,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              '${item.category.name} (${item.transactionCount})',
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                fontWeight: isSelected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            MoneyFormat.formatPaise(
                                              item.amountPaise,
                                            ),
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      LinearProgressIndicator(
                                        value: fraction,
                                        minHeight: 5,
                                        borderRadius: BorderRadius.circular(4),
                                        color: Color(item.category.colorValue),
                                        backgroundColor: theme.colorScheme
                                            .surfaceContainerHighest,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(growable: false),
                          ),
                        ),
                      ),
                      SizedBox(height: density.sectionSpacing),
                    ],
                    if (state.merchantBreakdowns.isNotEmpty) ...<Widget>[
                      Text(
                        'Top merchants',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 92,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: state.merchantBreakdowns.take(8).length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (ctx, i) {
                            final m = state.merchantBreakdowns[i];
                            return SizedBox(
                              width: 158,
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Text(
                                        m.merchantName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelLarge,
                                      ),
                                      Text(
                                        MoneyFormat.formatPaise(m.amountPaise),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${m.transactionCount} payment(s)',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      SizedBox(height: density.sectionSpacing),
                    ],
                    Text(
                      'Transactions (${state.visibleTransactions.length})',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (state.visibleTransactions.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              'No extracted transactions in this period yet.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      ...state.visibleTransactions.map((tx) {
                        final category = state.categoryForId(tx.categoryId);
                        return Padding(
                          padding: EdgeInsets.only(bottom: density.itemSpacing),
                          child: _TransactionCard(
                            transaction: tx,
                            category: category,
                            semantics: semantics,
                            onEdit: () => _showEditTransactionSheet(
                              context,
                              bloc,
                              state,
                              tx,
                            ),
                            onShowSources: () =>
                                _showSourcesSplitSheet(context, bloc, tx),
                          ),
                        );
                      }),
                    const SizedBox(height: 32),
                  ],
                ),
        );
      },
    );
  }
}

class _MonthSelectorBar extends StatelessWidget {
  const _MonthSelectorBar({
    required this.selectedMonth,
    required this.onSelectMonth,
  });

  final DateTime? selectedMonth;
  final ValueChanged<DateTime?> onSelectMonth;

  @override
  Widget build(BuildContext context) {
    final currentMonth = selectedMonth;
    return Row(
      children: <Widget>[
        IconButton(
          tooltip: 'Previous month',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () {
            final base = currentMonth ?? DateTime.now();
            onSelectMonth(DateTime(base.year, base.month - 1));
          },
        ),
        Expanded(
          child: Center(
            child: Text(
              AppFormatters.formatMonthYear(currentMonth),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: () {
            final base = currentMonth ?? DateTime.now();
            onSelectMonth(DateTime(base.year, base.month + 1));
          },
        ),
        const SizedBox(width: 4),
        ChoiceChip(
          label: const Text('All'),
          selected: currentMonth == null,
          onSelected: (all) {
            if (all) {
              onSelectMonth(null);
            } else {
              final now = DateTime.now();
              onSelectMonth(DateTime(now.year, now.month));
            }
          },
        ),
      ],
    );
  }
}

class _BackfillProgressCard extends StatelessWidget {
  const _BackfillProgressCard({
    required this.progress,
    required this.statusText,
  });

  final BackfillProgress progress;
  final String statusText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('backfill_progress_card'),
      color: theme.colorScheme.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  progress.isRunning
                      ? Icons.auto_awesome_rounded
                      : Icons.check_circle_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusText,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (progress.mergedCount > 0)
                  Chip(
                    label: Text('${progress.mergedCount} merged'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress.progressFraction,
              minHeight: 6,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlySummaryCard extends StatelessWidget {
  const _MonthlySummaryCard({
    required this.summary,
    required this.semantics,
  });

  final ExpenseSummary summary;
  final AppSemanticColors semantics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('monthly_spend_card'),
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Monthly spend (transfers excluded)',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              MoneyFormat.formatPaise(summary.totalSpendPaise),
              key: const Key('monthly_total_spend_text'),
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: <Widget>[
                _SummaryMetricPill(
                  label: 'Income',
                  amount: MoneyFormat.formatPaise(summary.totalCreditPaise),
                  color: semantics.income,
                  bgColor: semantics.incomeContainer,
                ),
                _SummaryMetricPill(
                  label: 'Refunds',
                  amount: MoneyFormat.formatPaise(summary.totalRefundsPaise),
                  color: semantics.otp,
                  bgColor: semantics.otpContainer,
                ),
                _SummaryMetricPill(
                  label: 'CC Bills / Transfers',
                  amount: MoneyFormat.formatPaise(summary.totalTransfersPaise),
                  color: semantics.transfer,
                  bgColor: semantics.transferContainer,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetricPill extends StatelessWidget {
  const _SummaryMetricPill({
    required this.label,
    required this.amount,
    required this.color,
    required this.bgColor,
  });

  final String label;
  final String amount;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: color),
          ),
          Text(
            amount,
            style: theme.textTheme.labelLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.transaction,
    required this.category,
    required this.semantics,
    required this.onEdit,
    required this.onShowSources,
  });

  final MoneyTransaction transaction;
  final ExpenseCategory category;
  final AppSemanticColors semantics;
  final VoidCallback onEdit;
  final VoidCallback onShowSources;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTransfer = transaction.direction == TransactionDirection.transfer;
    final isCredit = transaction.direction == TransactionDirection.credit;
    final isFailed = transaction.kind == TransactionKind.failed;

    final amountColor = isFailed
        ? theme.colorScheme.onSurfaceVariant
        : isTransfer
            ? semantics.transfer
            : isCredit
                ? semantics.income
                : semantics.spend;

    final prefix = isFailed
        ? ''
        : isTransfer
            ? ''
            : isCredit
                ? '+'
                : '-';

    final subtitleParts = <String>[
      if (transaction.bankName != null) transaction.bankName!,
      AppFormatters.instrumentLabel(transaction.instrument),
      if (transaction.accountLast4 != null) 'XX${transaction.accountLast4}',
      AppFormatters.formatCompactDateTime(transaction.txnTime),
    ];

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onEdit,
        child: Padding(
          padding: context.densityTheme.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        Color(category.colorValue).withValues(alpha: 0.16),
                    child: Icon(
                      AppFormatters.categoryIcon(category.iconName),
                      color: Color(category.colorValue),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          transaction.displayParty,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitleParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        '$prefix${MoneyFormat.formatPaise(transaction.amountPaise)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: amountColor,
                          fontWeight: FontWeight.w700,
                          decoration: isFailed
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      if (isTransfer)
                        Text(
                          'Transfer · excluded',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: semantics.transfer,
                          ),
                        )
                      else if (isFailed)
                        Text(
                          'Failed',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              if (transaction.sourceSmsIds.isNotEmpty ||
                  transaction.notes != null) ...<Widget>[
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    ActionChip(
                      key: Key('tx_sources_${transaction.id}'),
                      avatar: Icon(
                        transaction.sourceSmsIds.length > 1
                            ? Icons.call_split_rounded
                            : Icons.sms_outlined,
                        size: 14,
                      ),
                      label: Text(
                        transaction.sourceSmsIds.length > 1
                            ? '${transaction.sourceSmsIds.length} SMS merged · Split'
                            : '${transaction.sourceSmsIds.length} SMS',
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: onShowSources,
                    ),
                    const SizedBox(width: 8),
                    if (transaction.isUserEdited)
                      const Chip(
                        label: Text('Edited'),
                        visualDensity: VisualDensity.compact,
                      ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Edit transaction',
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      onPressed: onEdit,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
