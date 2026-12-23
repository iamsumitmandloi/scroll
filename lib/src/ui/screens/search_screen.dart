import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/search_bloc.dart';
import '../../domain/entities/sms_entities.dart';
import '../../domain/repositories/sms_repository.dart';
import '../widgets/formatters.dart';
import '../widgets/sender_avatar.dart';
import 'thread_detail_screen.dart';

/// Fast full-text & metadata search screen with tab, sender, date range, OTP, and starred filters.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialStarredOnly = false,
    this.smsRepository,
    this.searchBloc,
  });

  final bool initialStarredOnly;
  final SmsRepository? smsRepository;
  final SearchBloc? searchBloc;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final SearchBloc _bloc;
  late final bool _ownsBloc;
  final TextEditingController _queryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.searchBloc != null) {
      _bloc = widget.searchBloc!;
      _ownsBloc = false;
    } else {
      final repo = widget.smsRepository ?? context.read<SmsRepository>();
      _bloc = SearchBloc(repo);
      _ownsBloc = true;
    }
    _bloc.add(
      SearchInitialized(initialStarredOnly: widget.initialStarredOnly),
    );
  }

  @override
  void dispose() {
    _queryController.dispose();
    if (_ownsBloc) {
      unawaited(_bloc.close());
    }
    super.dispose();
  }

  Future<void> _pickSender(SearchState state) async {
    final ctrl = TextEditingController(text: state.senderFilter ?? '');
    final chosen = await showModalBottomSheet<String?>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Filter by sender',
                  style: Theme.of(sheetCtx).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: ctrl,
                  decoration: const InputDecoration(
                    hintText: 'Sender name or ID (e.g. HDFC, Swiggy)',
                  ),
                  onSubmitted: (value) => Navigator.pop(sheetCtx, value),
                ),
                const SizedBox(height: 10),
                if (state.knownSenders.isNotEmpty)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: state.knownSenders.length,
                      itemBuilder: (ctx, i) {
                        final sender = state.knownSenders[i];
                        return ListTile(
                          dense: true,
                          title: Text(sender),
                          onTap: () => Navigator.pop(sheetCtx, sender),
                        );
                      },
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(sheetCtx, ''),
                      child: const Text('Any sender'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(sheetCtx, ctrl.text),
                      child: const Text('Apply'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    ctrl.dispose();
    if (chosen != null && mounted) {
      _bloc.add(SearchSenderChanged(chosen.trim().isEmpty ? null : chosen.trim()));
    }
  }

  Future<void> _pickDateRange(SearchState state) async {
    final now = DateTime.now();
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                title: const Text('Any time'),
                onTap: () => Navigator.pop(sheetCtx, 'any'),
              ),
              ListTile(
                title: const Text('Today'),
                onTap: () => Navigator.pop(sheetCtx, 'today'),
              ),
              ListTile(
                title: const Text('Last 7 days'),
                onTap: () => Navigator.pop(sheetCtx, '7d'),
              ),
              ListTile(
                title: const Text('Last 30 days'),
                onTap: () => Navigator.pop(sheetCtx, '30d'),
              ),
              ListTile(
                leading: const Icon(Icons.date_range_rounded),
                title: const Text('Pick custom dates…'),
                onTap: () => Navigator.pop(sheetCtx, 'custom'),
              ),
            ],
          ),
        );
      },
    );

    if (choice == null || !mounted) return;
    switch (choice) {
      case 'any':
        _bloc.add(const SearchDateRangeChanged());
      case 'today':
        final start = DateTime(now.year, now.month, now.day);
        _bloc.add(SearchDateRangeChanged(from: start, to: now));
      case '7d':
        _bloc.add(
          SearchDateRangeChanged(
            from: now.subtract(const Duration(days: 7)),
            to: now,
          ),
        );
      case '30d':
        _bloc.add(
          SearchDateRangeChanged(
            from: now.subtract(const Duration(days: 30)),
            to: now,
          ),
        );
      case 'custom':
        final range = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2015),
          lastDate: now.add(const Duration(days: 1)),
        );
        if (range != null && mounted) {
          _bloc.add(
            SearchDateRangeChanged(
              from: range.start,
              to: DateTime(
                range.end.year,
                range.end.month,
                range.end.day,
                23,
                59,
                59,
              ),
            ),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchBloc, SearchState>(
      bloc: _bloc,
      builder: (context, state) {
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: TextField(
                key: const Key('search_input'),
                controller: _queryController,
                autofocus: !widget.initialStarredOnly,
                onChanged: (q) => _bloc.add(SearchQueryChanged(q)),
                decoration: InputDecoration(
                  hintText: widget.initialStarredOnly
                      ? 'Search starred messages…'
                      : 'Search messages, OTPs, merchants…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _queryController.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear query',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _queryController.clear();
                            _bloc.add(const SearchQueryChanged(''));
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),
          body: Column(
            children: <Widget>[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: <Widget>[
                    PopupMenuButton<SmsTab?>(
                      tooltip: 'Filter by tab',
                      onSelected: (tab) => _bloc.add(SearchTabChanged(tab)),
                      itemBuilder: (ctx) => <PopupMenuEntry<SmsTab?>>[
                        const PopupMenuItem<SmsTab?>(
                          value: null,
                          child: Text('All tabs'),
                        ),
                        ...SmsTab.values
                            .where((t) => t != SmsTab.all)
                            .map(
                              (t) => PopupMenuItem<SmsTab?>(
                                value: t,
                                child: Text(AppFormatters.smsTabLabel(t)),
                              ),
                            ),
                      ],
                      child: FilterChip(
                        key: const Key('filter_tab_chip'),
                        label: Text(
                          state.tab == null
                              ? 'Tab: All'
                              : 'Tab: ${AppFormatters.smsTabLabel(state.tab!)}',
                        ),
                        selected: state.tab != null,
                        onSelected: null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ActionChip(
                      key: const Key('filter_sender_chip'),
                      avatar: const Icon(Icons.person_search_outlined, size: 16),
                      label: Text(
                        state.senderFilter != null
                            ? 'Sender: ${state.senderFilter}'
                            : 'Sender',
                      ),
                      onPressed: () => _pickSender(state),
                    ),
                    const SizedBox(width: 8),
                    ActionChip(
                      key: const Key('filter_date_chip'),
                      avatar: const Icon(Icons.date_range_outlined, size: 16),
                      label: Text(
                        state.from != null
                            ? 'From ${AppFormatters.formatThreadTime(state.from!)}'
                            : 'Date range',
                      ),
                      onPressed: () => _pickDateRange(state),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      key: const Key('filter_starred_chip'),
                      avatar: const Icon(Icons.star_rounded, size: 16),
                      label: const Text('Starred'),
                      selected: state.starredOnly,
                      onSelected: (v) =>
                          _bloc.add(SearchStarredOnlyToggled(v)),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      key: const Key('filter_otp_chip'),
                      avatar: const Icon(Icons.password_rounded, size: 16),
                      label: const Text('OTP'),
                      selected: state.hasOtpOnly,
                      onSelected: (v) => _bloc.add(SearchHasOtpOnlyToggled(v)),
                    ),
                    if (state.hasActiveFilters) ...<Widget>[
                      const SizedBox(width: 8),
                      TextButton(
                        key: const Key('clear_search_filters'),
                        onPressed: () => _bloc.add(const SearchFiltersCleared()),
                        child: const Text('Clear'),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : state.results.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Icon(
                                    Icons.search_off_rounded,
                                    size: 48,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    state.starredOnly
                                        ? 'No starred messages match your filters'
                                        : 'No messages found',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: state.results.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1, indent: 72),
                            itemBuilder: (context, index) {
                              final msg = state.results[index];
                              return ListTile(
                                leading: SenderAvatar(
                                  address: msg.address,
                                  contactName: msg.contactName,
                                ),
                                title: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        msg.displayName,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      AppFormatters.formatThreadTime(
                                        msg.timestamp,
                                      ),
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      msg.body,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      children: <Widget>[
                                        Chip(
                                          label: Text(
                                            AppFormatters.smsTabLabel(msg.tab),
                                            style: theme.textTheme.labelSmall,
                                          ),
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                        ),
                                        if (msg.hasOtp)
                                          ActionChip(
                                            avatar: const Icon(
                                              Icons.copy_rounded,
                                              size: 14,
                                            ),
                                            label: Text('OTP ${msg.otpCode}'),
                                            visualDensity:
                                                VisualDensity.compact,
                                            onPressed: () async {
                                              await Clipboard.setData(
                                                ClipboardData(
                                                  text: msg.otpCode!,
                                                ),
                                              );
                                              if (!context.mounted) return;
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'OTP ${msg.otpCode} copied to clipboard',
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        if (msg.isStarred)
                                          Icon(
                                            Icons.star_rounded,
                                            size: 16,
                                            color: theme.colorScheme.tertiary,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ThreadDetailScreen(
                                        threadId: msg.threadId,
                                        smsRepository: widget.smsRepository,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}
