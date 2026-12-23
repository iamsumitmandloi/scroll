import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/threads_bloc.dart';
import '../../domain/entities/sms_entities.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/repositories/sms_repository.dart';
import '../widgets/role_status_banner.dart';
import 'compose_screen.dart';
import 'settings_screen.dart';
import 'spend_screen.dart';
import 'threads_screen.dart';

/// Responsive Material 3 top-level shell switching between Messages, Expenses,
/// and Settings with role/demo banner and incoming `SENDTO sms:` compose routing.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    this.initialIndex = 0,
    this.onManualExpenseRequested,
  });

  final int initialIndex;
  final Future<void> Function(SmsMessage message)? onManualExpenseRequested;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _selectedIndex;
  StreamSubscription<ComposeTarget>? _composeSub;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_wireComposeIntents());
    });
  }

  Future<void> _wireComposeIntents() async {
    if (!mounted) return;
    SmsRepository? smsRepo;
    try {
      smsRepo = context.read<SmsRepository>();
    } catch (_) {
      return;
    }

    _composeSub = smsRepo.watchComposeRequests().listen((target) {
      if (!mounted || target.isEmpty) return;
      _openComposeTarget(target, smsRepo!);
    });

    final pending = await smsRepo.consumePendingComposeTarget();
    if (mounted && pending != null && !pending.isEmpty) {
      _openComposeTarget(pending, smsRepo);
    }
  }

  void _openComposeTarget(ComposeTarget target, SmsRepository smsRepo) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ComposeScreen(
            initialTarget: target,
            smsRepository: smsRepo,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_composeSub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = context.select<ThreadsBloc, int>(
      (bloc) => bloc.state.totalUnreadCount,
    );

    SmsRepository? smsRepo;
    ExpenseRepository? expenseRepo;
    try {
      smsRepo = context.read<SmsRepository>();
      expenseRepo = context.read<ExpenseRepository>();
    } catch (_) {}

    final screens = <Widget>[
      ThreadsScreen(
        smsRepository: smsRepo,
        expenseRepository: expenseRepo,
        onManualExpenseRequested: widget.onManualExpenseRequested,
      ),
      const SpendScreen(),
      const SettingsScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 700;
        final content = Column(
          children: <Widget>[
            const RoleStatusBanner(),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: screens,
              ),
            ),
          ],
        );

        if (useRail) {
          return Scaffold(
            body: Row(
              children: <Widget>[
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (idx) =>
                      setState(() => _selectedIndex = idx),
                  destinations: <NavigationRailDestination>[
                    NavigationRailDestination(
                      icon: Badge(
                        isLabelVisible: unreadCount > 0,
                        label: Text('$unreadCount'),
                        child: const Icon(Icons.chat_bubble_outline_rounded),
                      ),
                      selectedIcon: Badge(
                        isLabelVisible: unreadCount > 0,
                        label: Text('$unreadCount'),
                        child: const Icon(Icons.chat_bubble_rounded),
                      ),
                      label: const Text('Messages'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.account_balance_wallet_outlined),
                      selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                      label: Text('Expenses'),
                    ),
                    const NavigationRailDestination(
                      icon: Icon(Icons.settings_outlined),
                      selectedIcon: Icon(Icons.settings_rounded),
                      label: Text('Settings'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: content),
              ],
            ),
          );
        }

        return Scaffold(
          body: content,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (idx) =>
                setState(() => _selectedIndex = idx),
            destinations: <NavigationDestination>[
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text('$unreadCount'),
                  child: const Icon(Icons.chat_bubble_outline_rounded),
                ),
                selectedIcon: Badge(
                  isLabelVisible: unreadCount > 0,
                  label: Text('$unreadCount'),
                  child: const Icon(Icons.chat_bubble_rounded),
                ),
                label: 'Messages',
              ),
              const NavigationDestination(
                icon: Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                label: 'Expenses',
              ),
              const NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
