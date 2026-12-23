import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/organize_cubit.dart';
import '../../bloc/thread_detail_bloc.dart';
import '../../domain/entities/sms_entities.dart';
import '../../domain/expense/backfill_pipeline.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/repositories/sms_repository.dart';
import '../../domain/sms/sms_filter.dart';
import '../../theme/app_theme.dart';
import '../widgets/formatters.dart';
import '../widgets/sender_avatar.dart';

/// Conversation view with date dividers, OTP 1-tap copy, message action sheet,
/// dual-SIM picker, MMS attachment stubs, scheduled send, and 5-second undo-send bar.
class ThreadDetailScreen extends StatefulWidget {
  const ThreadDetailScreen({
    super.key,
    required this.threadId,
    this.initialThread,
    this.smsRepository,
    this.expenseRepository,
    this.threadDetailBloc,
    this.organizeCubit,
    this.onManualExpenseRequested,
  });

  final int threadId;
  final SmsThread? initialThread;
  final SmsRepository? smsRepository;
  final ExpenseRepository? expenseRepository;
  final ThreadDetailBloc? threadDetailBloc;
  final OrganizeCubit? organizeCubit;
  final Future<void> Function(SmsMessage message)? onManualExpenseRequested;

  @override
  State<ThreadDetailScreen> createState() => _ThreadDetailScreenState();
}

class _ThreadDetailScreenState extends State<ThreadDetailScreen> {
  late final ThreadDetailBloc _bloc;
  late final bool _ownsBloc;
  final TextEditingController _composerController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SmsFilter _smsFilter = const SmsFilter();

  @override
  void initState() {
    super.initState();
    if (widget.threadDetailBloc != null) {
      _bloc = widget.threadDetailBloc!;
      _ownsBloc = false;
    } else {
      final smsRepo = widget.smsRepository ?? context.read<SmsRepository>();
      ExpenseRepository? expenseRepo = widget.expenseRepository;
      if (expenseRepo == null) {
        try {
          expenseRepo = context.read<ExpenseRepository>();
        } catch (_) {
          expenseRepo = null;
        }
      }
      Future<void> Function(SmsMessage message)? manualHandler =
          widget.onManualExpenseRequested;
      if (manualHandler == null) {
        try {
          final pipeline = context.read<BackfillPipeline>();
          manualHandler = (sms) async {
            await pipeline.addMissedSms(sms);
          };
        } catch (_) {
          manualHandler = null;
        }
      }
      _bloc = ThreadDetailBloc(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        onManualExpenseRequested: manualHandler,
      );
      _ownsBloc = true;
    }
    _bloc.add(
      ThreadDetailStarted(
        widget.threadId,
        fallbackAddress: widget.initialThread?.address,
        fallbackContactName: widget.initialThread?.contactName,
        defaultSubscriptionId: widget.initialThread?.subscriptionId,
      ),
    );
  }

  @override
  void dispose() {
    _composerController.dispose();
    _scrollController.dispose();
    if (_ownsBloc) {
      unawaited(_bloc.close());
    }
    super.dispose();
  }

  OrganizeCubit? _resolveOrganizeCubit(BuildContext context) {
    if (widget.organizeCubit != null) return widget.organizeCubit;
    try {
      return context.read<OrganizeCubit>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _copyOtp(BuildContext context, String otp) async {
    await Clipboard.setData(ClipboardData(text: otp));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('OTP $otp copied to clipboard'),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
        ),
      );
  }

  Future<void> _pickScheduleTime(BuildContext context) async {
    final now = DateTime.now();
    final choice = await showModalBottomSheet<DateTime?>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.schedule_rounded),
                title: const Text('In 30 minutes'),
                onTap: () => Navigator.pop(
                  sheetCtx,
                  now.add(const Duration(minutes: 30)),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.schedule_rounded),
                title: const Text('In 2 hours'),
                onTap: () => Navigator.pop(
                  sheetCtx,
                  now.add(const Duration(hours: 2)),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.wb_sunny_outlined),
                title: const Text('Tomorrow at 9:00 AM'),
                onTap: () {
                  final tomorrow = DateTime(now.year, now.month, now.day + 1, 9);
                  Navigator.pop(sheetCtx, tomorrow);
                },
              ),
              ListTile(
                leading: const Icon(Icons.calendar_today_rounded),
                title: const Text('Pick date & time…'),
                onTap: () async {
                  final date = await showDatePicker(
                    context: sheetCtx,
                    initialDate: now,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)),
                  );
                  if (date == null || !sheetCtx.mounted) return;
                  final time = await showTimePicker(
                    context: sheetCtx,
                    initialTime: TimeOfDay.fromDateTime(
                      now.add(const Duration(minutes: 15)),
                    ),
                  );
                  if (time == null || !sheetCtx.mounted) return;
                  Navigator.pop(
                    sheetCtx,
                    DateTime(
                      date.year,
                      date.month,
                      date.day,
                      time.hour,
                      time.minute,
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
    if (choice != null && mounted) {
      _bloc.add(ThreadScheduledAtChanged(choice));
    }
  }

  Future<void> _pickAttachmentStub(BuildContext context) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.image_outlined),
                title: const Text('Attach Photo (MMS)'),
                subtitle: const Text('photo_attachment.jpg'),
                onTap: () => Navigator.pop(sheetCtx, 'content://mms/photo_attachment.jpg'),
              ),
              ListTile(
                leading: const Icon(Icons.receipt_outlined),
                title: const Text('Attach Receipt Image (MMS)'),
                subtitle: const Text('receipt_scan.png'),
                onTap: () => Navigator.pop(sheetCtx, 'content://mms/receipt_scan.png'),
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('Attach Document Stub'),
                subtitle: const Text('invoice_document.pdf'),
                onTap: () => Navigator.pop(sheetCtx, 'content://mms/invoice_document.pdf'),
              ),
            ],
          ),
        );
      },
    );
    if (choice != null && mounted) {
      _bloc.add(ThreadAttachmentAdded(choice));
    }
  }

  Future<void> _showMessageActions(
    BuildContext context,
    SmsMessage message,
    String? otpCode,
  ) async {
    final organizeCubit = _resolveOrganizeCubit(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy message text'),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await Clipboard.setData(ClipboardData(text: message.body));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Message copied')),
                  );
                },
              ),
              if (otpCode != null)
                ListTile(
                  leading: const Icon(Icons.password_rounded),
                  title: Text('Copy OTP ($otpCode)'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    unawaited(_copyOtp(context, otpCode));
                  },
                ),
              ListTile(
                leading: Icon(
                  message.isStarred
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                ),
                title: Text(message.isStarred ? 'Unstar message' : 'Star message'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _bloc.add(
                    ThreadMessageStarToggled(message.id, !message.isStarred),
                  );
                },
              ),
              if (organizeCubit != null)
                ListTile(
                  leading: const Icon(Icons.label_outline_rounded),
                  title: const Text('Manage labels'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    unawaited(_showLabelPicker(context, message, organizeCubit));
                  },
                ),
              ListTile(
                leading: const Icon(Icons.add_chart_rounded),
                title: const Text('Missed transaction? Add it'),
                subtitle: const Text('Include this SMS in Expense tracking'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _bloc.add(ThreadMissedTransactionReported(message));
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Delete message',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _bloc.add(ThreadMessageDeleted(message.id));
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showLabelPicker(
    BuildContext context,
    SmsMessage message,
    OrganizeCubit organizeCubit,
  ) async {
    final labels = organizeCubit.state.labels;
    if (labels.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No labels yet. Create labels in Settings.'),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text('Message labels'),
          content: SizedBox(
            width: 320,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: labels.length,
              itemBuilder: (ctx, index) {
                final label = labels[index];
                final isAssigned = message.labelIds.contains(label.id);
                return CheckboxListTile(
                  value: isAssigned,
                  secondary: CircleAvatar(
                    radius: 8,
                    backgroundColor: Color(label.colorValue),
                  ),
                  title: Text(label.name),
                  onChanged: (checked) {
                    _bloc.add(
                      ThreadMessageLabelToggled(
                        messageId: message.id,
                        labelId: label.id,
                        assign: checked ?? false,
                      ),
                    );
                    Navigator.pop(dialogCtx);
                  },
                );
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _queueSend() {
    final text = _composerController.text.trim();
    if (text.isEmpty && _bloc.state.draftAttachments.isEmpty) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _bloc.add(ThreadMessageSendQueued(text));
    _composerController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final organizeCubit = _resolveOrganizeCubit(context);

    Widget buildWithLabels(List<MessageLabel> allLabels) {
      return BlocConsumer<ThreadDetailBloc, ThreadDetailState>(
        bloc: _bloc,
        listener: (context, state) {
          if (state.restoredDraftBody != null) {
            _composerController.text = state.restoredDraftBody!;
            _composerController.selection = TextSelection.fromPosition(
              TextPosition(offset: _composerController.text.length),
            );
            _bloc.add(const ThreadRestoredDraftConsumed());
          }
          if (state.actionFeedback != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.actionFeedback!)));
            _bloc.add(const ThreadFeedbackCleared());
          }
          if (state.error != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.error!)));
          }
        },
        builder: (context, state) {
          final theme = Theme.of(context);
          final thread = state.thread ?? widget.initialThread;
          final title = thread?.displayName ??
              (state.messages.isNotEmpty
                  ? state.messages.first.displayName
                  : 'Conversation');
          final address = thread?.address ??
              (state.messages.isNotEmpty ? state.messages.first.address : '');

          return Scaffold(
            appBar: AppBar(
              titleSpacing: 0,
              title: Row(
                children: <Widget>[
                  SenderAvatar(
                    address: address,
                    contactName: thread?.contactName,
                    radius: 18,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (address.isNotEmpty && address != title)
                          Text(
                            address,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                if (state.activeSim != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Chip(
                      label: Text(
                        state.activeSim!.displayName,
                        style: theme.textTheme.labelSmall,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ],
            ),
            body: Column(
              children: <Widget>[
                Expanded(
                  child: state.isLoading && state.messages.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : state.messages.isEmpty
                          ? Center(
                              child: Text(
                                'No messages yet. Send a message below.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              padding: EdgeInsets.symmetric(
                                horizontal:
                                    context.densityTheme.listTilePadding.left,
                                vertical: 12,
                              ),
                              itemCount: state.messages.length,
                              itemBuilder: (context, index) {
                                final msg = state.messages[index];
                                final prev =
                                    index > 0 ? state.messages[index - 1] : null;
                                final showDateDivider = prev == null ||
                                    !_isSameDay(prev.timestamp, msg.timestamp);
                                final otp = msg.otpCode ??
                                    _smsFilter.extractOtpCode(
                                      msg.body,
                                      sender: msg.address,
                                    );

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    if (showDateDivider)
                                      _DateDividerChip(timestamp: msg.timestamp),
                                    _MessageBubble(
                                      message: msg,
                                      otpCode: otp,
                                      allLabels: allLabels,
                                      onCopyOtp: otp != null
                                          ? () => _copyOtp(context, otp)
                                          : null,
                                      onLongPress: () =>
                                          _showMessageActions(context, msg, otp),
                                    ),
                                  ],
                                );
                              },
                            ),
                ),
                if (state.pendingSend != null)
                  _UndoSendBar(
                    pending: state.pendingSend!,
                    onUndo: () => _bloc.add(const ThreadMessageSendCancelled()),
                    onSendNow: () =>
                        _bloc.add(const ThreadMessageSendNowRequested()),
                  ),
                _RichComposer(
                  controller: _composerController,
                  state: state,
                  onSelectSim: (subId) => _bloc.add(ThreadSimSelected(subId)),
                  onPickAttachment: () => _pickAttachmentStub(context),
                  onRemoveAttachment: (uri) =>
                      _bloc.add(ThreadAttachmentRemoved(uri)),
                  onPickSchedule: () => _pickScheduleTime(context),
                  onClearSchedule: () =>
                      _bloc.add(const ThreadScheduledAtChanged(null)),
                  onSend: _queueSend,
                ),
              ],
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

  static bool _isSameDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }
}

class _DateDividerChip extends StatelessWidget {
  const _DateDividerChip({required this.timestamp});

  final DateTime timestamp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            AppFormatters.formatDateDivider(timestamp),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.otpCode,
    required this.allLabels,
    required this.onLongPress,
    this.onCopyOtp,
  });

  final SmsMessage message;
  final String? otpCode;
  final List<MessageLabel> allLabels;
  final VoidCallback onLongPress;
  final VoidCallback? onCopyOtp;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final density = context.densityTheme;
    final isIncoming = message.isIncoming;
    final bubbleColor = isIncoming
        ? theme.colorScheme.surfaceContainerHighest
        : theme.colorScheme.primaryContainer;
    final textColor = isIncoming
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onPrimaryContainer;

    final resolvedLabels = allLabels
        .where((l) => message.labelIds.contains(l.id))
        .toList(growable: false);

    return Align(
      alignment: isIncoming ? Alignment.centerLeft : Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: density.itemSpacing),
          child: GestureDetector(
            onLongPress: onLongPress,
            child: Material(
              color: bubbleColor,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isIncoming ? 4 : 18),
                bottomRight: Radius.circular(isIncoming ? 18 : 4),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onLongPress: onLongPress,
                child: Padding(
                  padding: density.bubblePadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (message.isMms && message.attachmentUris.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: message.attachmentUris
                                .map(
                                  (uri) => Chip(
                                    avatar: const Icon(
                                      Icons.attachment_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      uri.split('/').last,
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                                .toList(growable: false),
                          ),
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              message.body,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: textColor,
                                height: 1.35,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            key: Key('msg_actions_${message.id}'),
                            tooltip: 'Message options',
                            icon: Icon(
                              Icons.more_vert_rounded,
                              size: 16,
                              color: textColor.withValues(alpha: 0.7),
                            ),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 24,
                              minHeight: 24,
                            ),
                            onPressed: onLongPress,
                          ),
                        ],
                      ),
                      if (otpCode != null && onCopyOtp != null) ...<Widget>[
                        const SizedBox(height: 8),
                        FilledButton.tonalIcon(
                          key: Key('copy_otp_${message.id}'),
                          onPressed: onCopyOtp,
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: Text('Copy OTP · $otpCode'),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                          ),
                        ),
                      ],
                      if (resolvedLabels.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: resolvedLabels
                              .map(
                                (label) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Color(label.colorValue)
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    label.name,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: Color(label.colorValue),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            AppFormatters.formatMessageTime(message.timestamp),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: textColor.withValues(alpha: 0.72),
                              fontSize: 11,
                            ),
                          ),
                          if (message.isStarred) ...<Widget>[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.star_rounded,
                              size: 13,
                              color: theme.colorScheme.tertiary,
                            ),
                          ],
                          if (message.status == SmsStatus.scheduled) ...<Widget>[
                            const SizedBox(width: 4),
                            Text(
                              'Scheduled',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: textColor.withValues(alpha: 0.8),
                                fontSize: 11,
                              ),
                            ),
                          ],
                          if (!isIncoming) ...<Widget>[
                            const SizedBox(width: 4),
                            Icon(
                              AppFormatters.smsStatusIcon(message.status),
                              size: 14,
                              color: message.status == SmsStatus.failed
                                  ? theme.colorScheme.error
                                  : textColor.withValues(alpha: 0.75),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UndoSendBar extends StatelessWidget {
  const _UndoSendBar({
    required this.pending,
    required this.onUndo,
    required this.onSendNow,
  });

  final PendingSendMessage pending;
  final VoidCallback onUndo;
  final VoidCallback onSendNow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      key: const Key('undo_send_bar'),
      color: theme.colorScheme.inverseSurface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          LinearProgressIndicator(
            value: pending.progress,
            minHeight: 3,
            color: theme.colorScheme.inversePrimary,
            backgroundColor: theme.colorScheme.inverseSurface,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.hourglass_top_rounded,
                  size: 18,
                  color: theme.colorScheme.onInverseSurface,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Sending in ${pending.remainingSeconds}s…',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onInverseSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        pending.body.isEmpty
                            ? 'MMS (${pending.attachmentUris.length} attachment)'
                            : pending.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onInverseSurface
                              .withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: onSendNow,
                  child: Text(
                    'Send now',
                    style: TextStyle(color: theme.colorScheme.inversePrimary),
                  ),
                ),
                FilledButton.tonal(
                  key: const Key('undo_send_button'),
                  onPressed: onUndo,
                  child: const Text('Undo'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RichComposer extends StatelessWidget {
  const _RichComposer({
    required this.controller,
    required this.state,
    required this.onSelectSim,
    required this.onPickAttachment,
    required this.onRemoveAttachment,
    required this.onPickSchedule,
    required this.onClearSchedule,
    required this.onSend,
  });

  final TextEditingController controller;
  final ThreadDetailState state;
  final ValueChanged<int?> onSelectSim;
  final VoidCallback onPickAttachment;
  final ValueChanged<String> onRemoveAttachment;
  final VoidCallback onPickSchedule;
  final VoidCallback onClearSchedule;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeSim = state.activeSim;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            if (state.draftAttachments.isNotEmpty || state.scheduledAt != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    if (state.scheduledAt != null)
                      InputChip(
                        avatar: const Icon(Icons.schedule_send_rounded, size: 16),
                        label: Text(
                          'Scheduled: ${AppFormatters.formatCompactDateTime(state.scheduledAt!)}',
                        ),
                        onDeleted: onClearSchedule,
                      ),
                    ...state.draftAttachments.map(
                      (uri) => InputChip(
                        avatar: const Icon(Icons.attach_file_rounded, size: 16),
                        label: Text(uri.split('/').last),
                        onDeleted: () => onRemoveAttachment(uri),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: <Widget>[
                if (state.simCards.length > 1)
                  PopupMenuButton<int>(
                    key: const Key('sim_picker_button'),
                    tooltip: 'Select SIM',
                    initialValue: activeSim?.subscriptionId,
                    onSelected: onSelectSim,
                    itemBuilder: (ctx) => state.simCards
                        .map(
                          (sim) => PopupMenuItem<int>(
                            value: sim.subscriptionId,
                            child: Text(
                              'SIM ${sim.slotIndex + 1} · ${sim.displayName}',
                            ),
                          ),
                        )
                        .toList(growable: false),
                    child: Chip(
                      avatar: const Icon(Icons.sim_card_outlined, size: 16),
                      label: Text(
                        activeSim != null
                            ? 'SIM ${activeSim.slotIndex + 1}'
                            : 'SIM',
                        style: theme.textTheme.labelSmall,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                IconButton(
                  key: const Key('attach_mms_button'),
                  tooltip: 'Attach MMS media',
                  icon: const Icon(Icons.attach_file_rounded),
                  onPressed: onPickAttachment,
                ),
                IconButton(
                  key: const Key('schedule_send_button'),
                  tooltip: 'Schedule send',
                  icon: Icon(
                    state.scheduledAt != null
                        ? Icons.schedule_send_rounded
                        : Icons.schedule_rounded,
                    color: state.scheduledAt != null
                        ? theme.colorScheme.primary
                        : null,
                  ),
                  onPressed: onPickSchedule,
                ),
                Expanded(
                  child: TextField(
                    key: const Key('composer_text_field'),
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    decoration: const InputDecoration(
                      hintText: 'Text message',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  key: const Key('send_message_button'),
                  tooltip: state.scheduledAt != null ? 'Schedule' : 'Send',
                  onPressed: state.isSending ? null : onSend,
                  icon: Icon(
                    state.scheduledAt != null
                        ? Icons.schedule_send_rounded
                        : Icons.send_rounded,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
