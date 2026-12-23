import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/organize_cubit.dart';
import '../../bloc/threads_bloc.dart';
import '../../domain/entities/sms_entities.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/repositories/sms_repository.dart';
import '../../theme/app_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/sender_avatar.dart';
import 'compose_screen.dart';
import 'search_screen.dart';
import 'thread_detail_screen.dart';

/// Primary SMS inbox with auto-tabs, pinned section, swipe-to-archive/mute,
/// unread badges, quick Archived & Starred views, and bulk multi-select toolbar.
class ThreadsScreen extends StatefulWidget {
  const ThreadsScreen({
    super.key,
    this.smsRepository,
    this.expenseRepository,
    this.threadsBloc,
    this.organizeCubit,
    this.onManualExpenseRequested,
  });

  final SmsRepository? smsRepository;
  final ExpenseRepository? expenseRepository;
  final ThreadsBloc? threadsBloc;
  final OrganizeCubit? organizeCubit;
  final Future<void> Function(SmsMessage message)? onManualExpenseRequested;

  @override
  State<ThreadsScreen> createState() => _ThreadsScreenState();
}

class _ThreadsScreenState extends State<ThreadsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: SmsTab.values.length,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  ThreadsBloc _bloc(BuildContext context) =>
      widget.threadsBloc ?? context.read<ThreadsBloc>();

  OrganizeCubit? _organizeCubit(BuildContext context) {
    if (widget.organizeCubit != null) return widget.organizeCubit;
    try {
      return context.read<OrganizeCubit>();
    } catch (_) {
      return null;
    }
  }

  SmsRepository? _smsRepo(BuildContext context) {
    if (widget.smsRepository != null) return widget.smsRepository;
    try {
      return context.read<SmsRepository>();
    } catch (_) {
      return null;
    }
  }

  ExpenseRepository? _expenseRepo(BuildContext context) {
    if (widget.expenseRepository != null) return widget.expenseRepository;
    try {
      return context.read<ExpenseRepository>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _showBulkLabelDialog(BuildContext context) async {
    final bloc = _bloc(context);
    final organizeCubit = _organizeCubit(context);
    final labels = organizeCubit?.state.labels ?? const <MessageLabel>[];
    if (labels.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No labels yet. Add labels in Settings first.'),
        ),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('Apply label to selected'),
          content: SizedBox(
            width: 320,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: labels.length,
              itemBuilder: (ctx, i) {
                final label = labels[i];
                return ListTile(
                  leading: CircleAvatar(
                    radius: 8,
                    backgroundColor: Color(label.colorValue),
                  ),
                  title: Text(label.name),
                  onTap: () {
                    Navigator.pop(dialogCtx);
                    bloc.add(
                      ThreadsBulkActionRequested(
                        BulkThreadAction.applyLabel,
                        labelId: label.id,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showBulkBlockDialog(
    BuildContext context,
    ThreadsState state,
  ) async {
    final bloc = _bloc(context);
    final selected = state.threads
        .where((t) => state.selectedThreadIds.contains(t.threadId))
        .toList(growable: false);
    final firstAddress = selected.isNotEmpty ? selected.first.address : '';
    final patternCtrl = TextEditingController(text: firstAddress);
    var matchType = BlockMatchType.exact;
    var useCustomPattern = selected.length == 1;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('Block sender(s) (${selected.length})'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Use custom pattern (e.g. AD-*)'),
                    value: useCustomPattern,
                    onChanged: (v) =>
                        setDialogState(() => useCustomPattern = v),
                  ),
                  if (useCustomPattern) ...<Widget>[
                    TextField(
                      key: const Key('bulk_block_pattern_field'),
                      controller: patternCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Sender ID pattern',
                        hintText: 'AD-HDFCBK or AD-*',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<BlockMatchType>(
                      initialValue: matchType,
                      decoration: const InputDecoration(labelText: 'Match mode'),
                      items: BlockMatchType.values
                          .map(
                            (m) => DropdownMenuItem<BlockMatchType>(
                              value: m,
                              child: Text(m.name.toUpperCase()),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => matchType = v);
                      },
                    ),
                  ] else
                    Text(
                      'Will block exact sender IDs for ${selected.length} selected conversations.',
                    ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  key: const Key('confirm_bulk_block_button'),
                  onPressed: () {
                    final rawPattern = patternCtrl.text.trim();
                    Navigator.pop(dialogCtx);
                    if (useCustomPattern &&
                        rawPattern.contains('*') &&
                        matchType != BlockMatchType.regex) {
                      final converted = OrganizeCubit.wildcardToRegex(rawPattern);
                      bloc.add(
                        ThreadsBulkActionRequested(
                          BulkThreadAction.blockSenderPattern,
                          blockMatchType: BlockMatchType.regex,
                          customBlockPattern: converted,
                        ),
                      );
                    } else {
                      bloc.add(
                        ThreadsBulkActionRequested(
                          BulkThreadAction.blockSenderPattern,
                          blockMatchType: matchType,
                          customBlockPattern:
                              useCustomPattern ? rawPattern : null,
                        ),
                      );
                    }
                  },
                  child: const Text('Block'),
                ),
              ],
            );
          },
        );
      },
    );
    patternCtrl.dispose();
  }

  Future<void> _openThread(BuildContext context, SmsThread thread) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ThreadDetailScreen(
          threadId: thread.threadId,
          initialThread: thread,
          smsRepository: _smsRepo(context),
          expenseRepository: _expenseRepo(context),
          organizeCubit: _organizeCubit(context),
          onManualExpenseRequested: widget.onManualExpenseRequested,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = _bloc(context);
    final organizeCubit = _organizeCubit(context);

    Widget buildWithLabels(List<MessageLabel> labels) {
      return BlocConsumer<ThreadsBloc, ThreadsState>(
        bloc: bloc,
        listener: (context, state) {
          final targetIndex = SmsTab.values.indexOf(state.activeTab);
          if (targetIndex != _tabController.index) {
            _tabController.animateTo(targetIndex);
          }
          if (state.statusMessage != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.statusMessage!)));
            bloc.add(const ThreadsStatusCleared());
          }
        },
        builder: (context, state) {
          final theme = Theme.of(context);
          final pinned = state.pinnedThreads;
          final unpinned = state.unpinnedThreads;

          return Scaffold(
            appBar: state.isInSelectionMode
                ? _buildSelectionAppBar(context, bloc, state)
                : _buildStandardAppBar(context, bloc, state, labels),
          body: Column(
            children: <Widget>[
              if (!state.showArchived)
                Material(
                  color: theme.colorScheme.surface,
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    onTap: (index) {
                      bloc.add(ThreadsTabChanged(SmsTab.values[index]));
                    },
                    tabs: SmsTab.values
                        .map((t) => Tab(text: AppFormatters.smsTabLabel(t)))
                        .toList(growable: false),
                  ),
                ),
              if (state.activeLabelId != null || state.showArchived)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  color: theme.colorScheme.surfaceContainerLow,
                  child: Wrap(
                    spacing: 8,
                    children: <Widget>[
                      if (state.showArchived)
                        InputChip(
                          avatar: const Icon(Icons.archive_outlined, size: 16),
                          label: const Text('Archived conversations'),
                          onDeleted: () =>
                              bloc.add(const ThreadsArchivedViewToggled(false)),
                        ),
                      if (state.activeLabelId != null)
                        InputChip(
                          avatar: const Icon(Icons.label_outline, size: 16),
                          label: Text(
                            labels
                                .firstWhere(
                                  (l) => l.id == state.activeLabelId,
                                  orElse: () => MessageLabel(
                                    id: state.activeLabelId!,
                                    name: state.activeLabelId!,
                                    colorValue: theme.colorScheme.primary.toARGB32(),
                                    createdAt: DateTime.now(),
                                  ),
                                )
                                .name,
                          ),
                          onDeleted: () =>
                              bloc.add(const ThreadsLabelFilterChanged(null)),
                        ),
                    ],
                  ),
                ),
              if (state.isInSelectionMode)
                _BulkActionToolbar(
                  state: state,
                  onMarkRead: () => bloc.add(
                    const ThreadsBulkActionRequested(BulkThreadAction.markRead),
                  ),
                  onArchive: () => bloc.add(
                    ThreadsBulkActionRequested(
                      state.showArchived
                          ? BulkThreadAction.unarchive
                          : BulkThreadAction.archive,
                    ),
                  ),
                  onMute: () => bloc.add(
                    const ThreadsBulkActionRequested(BulkThreadAction.mute),
                  ),
                  onLabel: () => _showBulkLabelDialog(context),
                  onBlock: () => _showBulkBlockDialog(context, state),
                  onDelete: () => bloc.add(
                    const ThreadsBulkActionRequested(BulkThreadAction.delete),
                  ),
                ),
              Expanded(
                child: state.isLoading && state.threads.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : state.threads.isEmpty
                        ? _EmptyInboxView(
                            tab: state.activeTab,
                            showArchived: state.showArchived,
                            onShowAll: () {
                              if (state.showArchived) {
                                bloc.add(
                                  const ThreadsArchivedViewToggled(false),
                                );
                              } else {
                                bloc.add(const ThreadsTabChanged(SmsTab.all));
                              }
                            },
                          )
                        : RefreshIndicator(
                            onRefresh: () async {
                              bloc.add(const ThreadsRefreshRequested());
                            },
                            child: ListView(
                              children: <Widget>[
                                if (pinned.isNotEmpty) ...<Widget>[
                                  const _SectionHeader(
                                    icon: Icons.push_pin_rounded,
                                    title: 'Pinned',
                                  ),
                                  ...pinned.map(
                                    (thread) => _ThreadRow(
                                      thread: thread,
                                      labels: labels,
                                      isSelected: state.selectedThreadIds
                                          .contains(thread.threadId),
                                      inSelectionMode: state.isInSelectionMode,
                                      onTap: () {
                                        if (state.isInSelectionMode) {
                                          bloc.add(
                                            ThreadSelectionToggled(
                                              thread.threadId,
                                            ),
                                          );
                                        } else {
                                          unawaited(_openThread(context, thread));
                                        }
                                      },
                                      onLongPress: () => bloc.add(
                                        ThreadSelectionToggled(thread.threadId),
                                      ),
                                      onTogglePin: () => bloc.add(
                                        ThreadPinToggled(
                                          thread.threadId,
                                          !thread.isPinned,
                                        ),
                                      ),
                                      onToggleArchive: () => bloc.add(
                                        ThreadArchiveToggled(
                                          thread.threadId,
                                          !thread.isArchived,
                                        ),
                                      ),
                                      onToggleMute: () => bloc.add(
                                        ThreadMuteToggled(
                                          thread.threadId,
                                          !thread.isMuted,
                                        ),
                                      ),
                                      onMarkRead: () => bloc.add(
                                        ThreadMarkReadRequested(thread.threadId),
                                      ),
                                      onDelete: () => bloc.add(
                                        ThreadDeleteRequested(thread.threadId),
                                      ),
                                    ),
                                  ),
                                  if (unpinned.isNotEmpty)
                                    const _SectionHeader(
                                      icon: Icons.forum_outlined,
                                      title: 'Conversations',
                                    ),
                                ],
                                ...unpinned.map(
                                  (thread) => _ThreadRow(
                                    thread: thread,
                                    labels: labels,
                                    isSelected: state.selectedThreadIds
                                        .contains(thread.threadId),
                                    inSelectionMode: state.isInSelectionMode,
                                    onTap: () {
                                      if (state.isInSelectionMode) {
                                        bloc.add(
                                          ThreadSelectionToggled(thread.threadId),
                                        );
                                      } else {
                                        unawaited(_openThread(context, thread));
                                      }
                                    },
                                    onLongPress: () => bloc.add(
                                      ThreadSelectionToggled(thread.threadId),
                                    ),
                                    onTogglePin: () => bloc.add(
                                      ThreadPinToggled(
                                        thread.threadId,
                                        !thread.isPinned,
                                      ),
                                    ),
                                    onToggleArchive: () => bloc.add(
                                      ThreadArchiveToggled(
                                        thread.threadId,
                                        !thread.isArchived,
                                      ),
                                    ),
                                    onToggleMute: () => bloc.add(
                                      ThreadMuteToggled(
                                        thread.threadId,
                                        !thread.isMuted,
                                      ),
                                    ),
                                    onMarkRead: () => bloc.add(
                                      ThreadMarkReadRequested(thread.threadId),
                                    ),
                                    onDelete: () => bloc.add(
                                      ThreadDeleteRequested(thread.threadId),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 88),
                              ],
                            ),
                          ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('compose_fab'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ComposeScreen(
                    smsRepository: _smsRepo(context),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Start chat'),
          ),
        );
      },
    );
    }

    if (organizeCubit == null) {
      return buildWithLabels(const <MessageLabel>[]);
    }
    return BlocBuilder<OrganizeCubit, OrganizeState>(
      bloc: organizeCubit,
      builder: (context, orgState) => buildWithLabels(orgState.labels),
    );
  }

  AppBar _buildStandardAppBar(
    BuildContext context,
    ThreadsBloc bloc,
    ThreadsState state,
    List<MessageLabel> labels,
  ) {
    return AppBar(
      title: Text(state.showArchived ? 'Archived' : 'Messages'),
      actions: <Widget>[
        IconButton(
          key: const Key('search_action_button'),
          tooltip: 'Search messages',
          icon: const Icon(Icons.search_rounded),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SearchScreen(smsRepository: _smsRepo(context)),
              ),
            );
          },
        ),
        IconButton(
          key: const Key('starred_action_button'),
          tooltip: 'Starred messages',
          icon: const Icon(Icons.star_outline_rounded),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SearchScreen(
                  initialStarredOnly: true,
                  smsRepository: _smsRepo(context),
                ),
              ),
            );
          },
        ),
        IconButton(
          key: const Key('archived_toggle_button'),
          tooltip: state.showArchived ? 'Back to Inbox' : 'Archived threads',
          icon: Icon(
            state.showArchived
                ? Icons.inbox_outlined
                : Icons.archive_outlined,
          ),
          onPressed: () {
            bloc.add(ThreadsArchivedViewToggled(!state.showArchived));
          },
        ),
        if (labels.isNotEmpty)
          PopupMenuButton<String?>(
            tooltip: 'Filter by label',
            icon: const Icon(Icons.label_outline_rounded),
            onSelected: (labelId) {
              bloc.add(ThreadsLabelFilterChanged(labelId));
            },
            itemBuilder: (ctx) => <PopupMenuEntry<String?>>[
              const PopupMenuItem<String?>(
                value: null,
                child: Text('All labels'),
              ),
              ...labels.map(
                (l) => PopupMenuItem<String?>(
                  value: l.id,
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 6,
                        backgroundColor: Color(l.colorValue),
                      ),
                      const SizedBox(width: 8),
                      Text(l.name),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  AppBar _buildSelectionAppBar(
    BuildContext context,
    ThreadsBloc bloc,
    ThreadsState state,
  ) {
    return AppBar(
      key: const Key('bulk_selection_appbar'),
      leading: IconButton(
        key: const Key('clear_selection_button'),
        tooltip: 'Cancel selection',
        icon: const Icon(Icons.close_rounded),
        onPressed: () => bloc.add(const ThreadsClearSelection()),
      ),
      title: Text('${state.selectedThreadIds.length} selected'),
      actions: <Widget>[
        IconButton(
          tooltip: 'Select all',
          icon: const Icon(Icons.select_all_rounded),
          onPressed: () => bloc.add(const ThreadsSelectAllRequested()),
        ),
      ],
    );
  }
}

class _BulkActionToolbar extends StatelessWidget {
  const _BulkActionToolbar({
    required this.state,
    required this.onMarkRead,
    required this.onArchive,
    required this.onMute,
    required this.onLabel,
    required this.onBlock,
    required this.onDelete,
  });

  final ThreadsState state;
  final VoidCallback onMarkRead;
  final VoidCallback onArchive;
  final VoidCallback onMute;
  final VoidCallback onLabel;
  final VoidCallback onBlock;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      key: const Key('bulk_action_toolbar'),
      color: theme.colorScheme.secondaryContainer,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: <Widget>[
            TextButton.icon(
              key: const Key('bulk_mark_read_button'),
              onPressed: onMarkRead,
              icon: const Icon(Icons.mark_chat_read_outlined, size: 18),
              label: const Text('Mark read'),
            ),
            TextButton.icon(
              key: const Key('bulk_archive_button'),
              onPressed: onArchive,
              icon: Icon(
                state.showArchived
                    ? Icons.unarchive_outlined
                    : Icons.archive_outlined,
                size: 18,
              ),
              label: Text(state.showArchived ? 'Unarchive' : 'Archive'),
            ),
            TextButton.icon(
              key: const Key('bulk_mute_button'),
              onPressed: onMute,
              icon: const Icon(Icons.notifications_off_outlined, size: 18),
              label: const Text('Mute'),
            ),
            TextButton.icon(
              key: const Key('bulk_label_button'),
              onPressed: onLabel,
              icon: const Icon(Icons.label_outline_rounded, size: 18),
              label: const Text('Label'),
            ),
            TextButton.icon(
              key: const Key('bulk_block_button'),
              onPressed: onBlock,
              icon: const Icon(Icons.block_rounded, size: 18),
              label: const Text('Block'),
            ),
            TextButton.icon(
              key: const Key('bulk_delete_button'),
              onPressed: onDelete,
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: theme.colorScheme.error,
              ),
              label: Text(
                'Delete',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            title.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({
    required this.thread,
    required this.labels,
    required this.isSelected,
    required this.inSelectionMode,
    required this.onTap,
    required this.onLongPress,
    required this.onTogglePin,
    required this.onToggleArchive,
    required this.onToggleMute,
    required this.onMarkRead,
    required this.onDelete,
  });

  final SmsThread thread;
  final List<MessageLabel> labels;
  final bool isSelected;
  final bool inSelectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onTogglePin;
  final VoidCallback onToggleArchive;
  final VoidCallback onToggleMute;
  final VoidCallback onMarkRead;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final density = context.densityTheme;
    final threadLabels = labels
        .where((l) => thread.labelIds.contains(l.id))
        .toList(growable: false);

    return Dismissible(
      key: ValueKey<int>(thread.threadId),
      background: Container(
        color: theme.colorScheme.primaryContainer,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: <Widget>[
            Icon(
              thread.isArchived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
              color: theme.colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: 8),
            Text(
              thread.isArchived ? 'Unarchive' : 'Archive',
              style: TextStyle(
                color: theme.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        color: theme.colorScheme.tertiaryContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            Text(
              thread.isMuted ? 'Unmute' : 'Mute',
              style: TextStyle(
                color: theme.colorScheme.onTertiaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              thread.isMuted
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
              color: theme.colorScheme.onTertiaryContainer,
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onToggleArchive();
          return true;
        }
        onToggleMute();
        return false;
      },
      child: Material(
        color: isSelected
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
            : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: density.listTilePadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                GestureDetector(
                  onTap: onLongPress,
                  child: SenderAvatar(
                    address: thread.address,
                    contactName: thread.contactName,
                    isSelected: isSelected,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              thread.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: thread.isUnread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (thread.isMuted)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(
                                Icons.notifications_off_outlined,
                                size: 15,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          if (thread.isPinned)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(
                                Icons.push_pin_rounded,
                                size: 15,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          Text(
                            AppFormatters.formatThreadTime(thread.lastMessageAt),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: thread.isUnread
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                              fontWeight: thread.isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              thread.snippet,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: thread.isUnread
                                    ? theme.colorScheme.onSurface
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: thread.isUnread
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (thread.unreadCount > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${thread.unreadCount}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          if (!inSelectionMode)
                            PopupMenuButton<String>(
                              tooltip: 'Thread actions',
                              icon: Icon(
                                Icons.more_vert_rounded,
                                size: 18,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              onSelected: (action) {
                                switch (action) {
                                  case 'select':
                                    onLongPress();
                                  case 'pin':
                                    onTogglePin();
                                  case 'archive':
                                    onToggleArchive();
                                  case 'mute':
                                    onToggleMute();
                                  case 'read':
                                    onMarkRead();
                                  case 'delete':
                                    onDelete();
                                }
                              },
                              itemBuilder: (ctx) => <PopupMenuEntry<String>>[
                                const PopupMenuItem<String>(
                                  value: 'select',
                                  child: Text('Select'),
                                ),
                                PopupMenuItem<String>(
                                  value: 'pin',
                                  child: Text(
                                    thread.isPinned ? 'Unpin' : 'Pin to top',
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'archive',
                                  child: Text(
                                    thread.isArchived ? 'Unarchive' : 'Archive',
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'mute',
                                  child: Text(
                                    thread.isMuted ? 'Unmute' : 'Mute',
                                  ),
                                ),
                                if (thread.isUnread)
                                  const PopupMenuItem<String>(
                                    value: 'read',
                                    child: Text('Mark as read'),
                                  ),
                                const PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                        ],
                      ),
                      if (thread.lastOtpCode != null || threadLabels.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: <Widget>[
                              if (thread.lastOtpCode != null)
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.password_rounded,
                                    size: 14,
                                  ),
                                  label: Text('Copy ${thread.lastOtpCode}'),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: thread.lastOtpCode!),
                                    );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'OTP ${thread.lastOtpCode} copied to clipboard',
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ...threadLabels.map(
                                (label) => Chip(
                                  label: Text(
                                    label.name,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: Color(label.colorValue),
                                    ),
                                  ),
                                  backgroundColor: Color(label.colorValue)
                                      .withValues(alpha: 0.14),
                                  side: BorderSide.none,
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyInboxView extends StatelessWidget {
  const _EmptyInboxView({
    required this.tab,
    required this.showArchived,
    required this.onShowAll,
  });

  final SmsTab tab;
  final bool showArchived;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              showArchived
                  ? Icons.archive_outlined
                  : Icons.chat_bubble_outline_rounded,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              showArchived
                  ? 'No archived conversations'
                  : 'No messages in ${AppFormatters.smsTabLabel(tab)}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (showArchived || tab != SmsTab.all)
              FilledButton.tonal(
                onPressed: onShowAll,
                child: Text(showArchived ? 'Back to Inbox' : 'View All'),
              ),
          ],
        ),
      ),
    );
  }
}
