import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/sms_entities.dart';
import '../../domain/repositories/sms_repository.dart';
import '../widgets/formatters.dart';
import '../widgets/sender_avatar.dart';
import 'thread_detail_screen.dart';

/// New message composer supporting manual recipients, existing contact picks,
/// dual-SIM selection, MMS attachment stubs, and incoming `SENDTO sms:` targets.
class ComposeScreen extends StatefulWidget {
  const ComposeScreen({
    super.key,
    this.initialTarget,
    this.smsRepository,
  });

  final ComposeTarget? initialTarget;
  final SmsRepository? smsRepository;

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final TextEditingController _recipientController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  final List<String> _recipients = <String>[];
  final List<String> _attachments = <String>[];

  List<SimCard> _sims = const <SimCard>[];
  List<SmsThread> _suggestions = const <SmsThread>[];
  int? _selectedSimId;
  DateTime? _scheduledAt;
  bool _isSending = false;

  SmsRepository get _smsRepo =>
      widget.smsRepository ?? context.read<SmsRepository>();

  @override
  void initState() {
    super.initState();
    final target = widget.initialTarget;
    if (target != null) {
      _recipients.addAll(
        target.recipients.map((r) => r.trim()).where((r) => r.isNotEmpty),
      );
      if (target.initialBody != null) {
        _bodyController.text = target.initialBody!;
      }
      _selectedSimId = target.subscriptionId;
      _attachments.addAll(target.attachmentUris);
    }
    unawaited(_loadMetadata());
  }

  Future<void> _loadMetadata() async {
    try {
      final sims = await _smsRepo.getSimCards();
      final threads = await _smsRepo.getThreads(
        tab: SmsTab.personal,
        pageSize: 20,
      );
      if (!mounted) return;
      setState(() {
        _sims = sims;
        _suggestions = threads;
        _selectedSimId ??= sims.isNotEmpty
            ? sims
                .firstWhere((s) => s.isDefault, orElse: () => sims.first)
                .subscriptionId
            : null;
      });
    } catch (_) {
      // Non-fatal in compose screen.
    }
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _addRecipient(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;
    if (!_recipients.contains(trimmed)) {
      setState(() {
        _recipients.add(trimmed);
      });
    }
    _recipientController.clear();
  }

  Future<void> _send() async {
    if (_recipientController.text.trim().isNotEmpty) {
      _addRecipient(_recipientController.text);
    }
    final body = _bodyController.text.trim();
    if (_recipients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one recipient')),
      );
      return;
    }
    if (body.isEmpty && _attachments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a message or attach media')),
      );
      return;
    }

    setState(() => _isSending = true);
    try {
      final SmsMessage sent;
      if (_attachments.isNotEmpty || _recipients.length > 1) {
        sent = await _smsRepo.sendMms(
          addresses: _recipients,
          body: body.isEmpty ? null : body,
          attachmentUris: _attachments,
          subscriptionId: _selectedSimId,
        );
      } else {
        sent = await _smsRepo.sendSms(
          address: _recipients.first,
          body: body,
          subscriptionId: _selectedSimId,
          scheduledAt: _scheduledAt,
        );
      }
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ThreadDetailScreen(
            threadId: sent.threadId,
            smsRepository: widget.smsRepository,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _recipientController.text.trim().toLowerCase();
    final filteredSuggestions = _suggestions.where((t) {
      if (_recipients.contains(t.address)) return false;
      if (query.isEmpty) return true;
      return t.displayName.toLowerCase().contains(query) ||
          t.address.toLowerCase().contains(query);
    }).toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New message'),
        actions: <Widget>[
          if (_sims.length > 1)
            PopupMenuButton<int>(
              initialValue: _selectedSimId,
              onSelected: (id) => setState(() => _selectedSimId = id),
              itemBuilder: (ctx) => _sims
                  .map(
                    (s) => PopupMenuItem<int>(
                      value: s.subscriptionId,
                      child: Text('SIM ${s.slotIndex + 1} · ${s.displayName}'),
                    ),
                  )
                  .toList(growable: false),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Chip(
                  avatar: const Icon(Icons.sim_card_outlined, size: 16),
                  label: Text(
                    _sims
                        .firstWhere(
                          (s) => s.subscriptionId == _selectedSimId,
                          orElse: () => _sims.first,
                        )
                        .displayName,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (_recipients.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _recipients
                          .map(
                            (r) => InputChip(
                              label: Text(r),
                              onDeleted: () =>
                                  setState(() => _recipients.remove(r)),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ),
                TextField(
                  key: const Key('compose_recipient_field'),
                  controller: _recipientController,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: _addRecipient,
                  decoration: InputDecoration(
                    labelText: 'To',
                    hintText: 'Phone number or contact name',
                    suffixIcon: IconButton(
                      tooltip: 'Add recipient',
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      onPressed: () =>
                          _addRecipient(_recipientController.text),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filteredSuggestions.isEmpty
                ? Center(
                    child: Text(
                      'Type a number above and start writing below.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredSuggestions.length,
                    itemBuilder: (ctx, index) {
                      final thread = filteredSuggestions[index];
                      return ListTile(
                        leading: SenderAvatar(
                          address: thread.address,
                          contactName: thread.contactName,
                        ),
                        title: Text(thread.displayName),
                        subtitle: Text(thread.address),
                        onTap: () => _addRecipient(thread.address),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                border: Border(
                  top: BorderSide(
                    color:
                        theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (_attachments.isNotEmpty || _scheduledAt != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          if (_scheduledAt != null)
                            InputChip(
                              avatar: const Icon(Icons.schedule_send_rounded,
                                  size: 16),
                              label: Text(
                                'Scheduled: ${AppFormatters.formatCompactDateTime(_scheduledAt!)}',
                              ),
                              onDeleted: () =>
                                  setState(() => _scheduledAt = null),
                            ),
                          ..._attachments.map(
                            (uri) => InputChip(
                              avatar: const Icon(Icons.attach_file_rounded,
                                  size: 16),
                              label: Text(uri.split('/').last),
                              onDeleted: () =>
                                  setState(() => _attachments.remove(uri)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Add MMS attachment stub',
                        icon: const Icon(Icons.attach_file_rounded),
                        onPressed: () {
                          setState(() {
                            const stub = 'content://mms/attachment_photo.jpg';
                            if (!_attachments.contains(stub)) {
                              _attachments.add(stub);
                            }
                          });
                        },
                      ),
                      IconButton(
                        tooltip: 'Schedule in 1 hour',
                        icon: Icon(
                          _scheduledAt != null
                              ? Icons.schedule_send_rounded
                              : Icons.schedule_rounded,
                        ),
                        onPressed: () {
                          setState(() {
                            _scheduledAt = _scheduledAt == null
                                ? DateTime.now().add(const Duration(hours: 1))
                                : null;
                          });
                        },
                      ),
                      Expanded(
                        child: TextField(
                          key: const Key('compose_body_field'),
                          controller: _bodyController,
                          minLines: 1,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: 'Write your message…',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        key: const Key('compose_send_button'),
                        onPressed: _isSending ? null : _send,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: Text(_scheduledAt != null ? 'Schedule' : 'Send'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
