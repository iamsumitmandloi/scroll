import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'bloc/app_role_cubit.dart';
import 'bloc/expense_bloc.dart';
import 'bloc/organize_cubit.dart';
import 'bloc/settings_cubit.dart';
import 'bloc/threads_bloc.dart';
import 'domain/entities/sms_entities.dart';
import 'domain/expense/backfill_pipeline.dart';
import 'domain/expense/money_sms_cloud_sync.dart';
import 'domain/repositories/expense_repository.dart';
import 'domain/repositories/settings_repository.dart';
import 'domain/repositories/sms_repository.dart';
import 'theme/app_theme.dart';
import 'ui/screens/home_shell.dart';

/// Root Flutter widget wiring repositories, Blocs/Cubits, Material 3 theme,
/// live incoming SMS expense extraction, and [HomeShell].
class ScrollApp extends StatefulWidget {
  const ScrollApp({
    super.key,
    required this.smsRepository,
    required this.expenseRepository,
    required this.settingsRepository,
    this.backfillPipeline,
    this.cloudSync,
    this.appRoleCubit,
    this.runInitialBackfill = true,
  });

  final SmsRepository smsRepository;
  final ExpenseRepository expenseRepository;
  final SettingsRepository settingsRepository;
  final BackfillPipeline? backfillPipeline;

  /// Opt-in money-SMS upload; runs after live extraction and backfill.
  final MoneySmsCloudSync? cloudSync;
  final AppRoleCubit? appRoleCubit;
  final bool runInitialBackfill;

  @override
  State<ScrollApp> createState() => _ScrollAppState();
}

class _ScrollAppState extends State<ScrollApp> {
  late final BackfillPipeline _pipeline;
  late final AppRoleCubit _appRoleCubit;
  late final bool _ownsAppRoleCubit;
  late final ThreadsBloc _threadsBloc;
  late final OrganizeCubit _organizeCubit;
  late final SettingsCubit _settingsCubit;
  late final ExpenseBloc _expenseBloc;
  StreamSubscription<SmsMessage>? _incomingSmsSub;

  @override
  void initState() {
    super.initState();
    _pipeline = widget.backfillPipeline ??
        BackfillPipeline(
          smsRepository: widget.smsRepository,
          expenseRepository: widget.expenseRepository,
          settingsRepository: widget.settingsRepository,
        );

    if (widget.appRoleCubit != null) {
      _appRoleCubit = widget.appRoleCubit!;
      _ownsAppRoleCubit = false;
    } else {
      _appRoleCubit = AppRoleCubit(widget.smsRepository);
      _ownsAppRoleCubit = true;
    }

    _threadsBloc = ThreadsBloc(widget.smsRepository)..add(const ThreadsStarted());
    _organizeCubit = OrganizeCubit(widget.smsRepository)..startWatching();
    _settingsCubit = SettingsCubit(
      widget.settingsRepository,
      onCloudSyncNow: widget.cloudSync?.syncNow,
    );
    _expenseBloc = ExpenseBloc(
      expenseRepository: widget.expenseRepository,
      smsRepository: widget.smsRepository,
      onRunBackfill: () async {
        await _pipeline.runBackfill();
        _syncInBackground();
      },
      onExtractStandaloneForSplit: (
        sms, {
        required String parentTransactionId,
      }) async {
        final outcome = await _pipeline.extractStandaloneForSplit(
          sms,
          parentTransactionId: parentTransactionId,
        );
        return outcome.transaction;
      },
    )..add(const ExpenseStarted());

    unawaited(_initializeAsync());
  }

  Future<void> _initializeAsync() async {
    await _settingsCubit.loadSettings();
    if (!mounted) return;
    await _appRoleCubit.checkRoleAndPermissions(
      settingsDemoMode: _settingsCubit.state.settings.isDemoMode,
    );
    if (!mounted) return;

    _incomingSmsSub = widget.smsRepository.watchIncomingSms().listen((sms) {
      unawaited(_pipeline.processLiveSms(sms).then((_) => _syncInBackground()));
    });

    if (widget.runInitialBackfill) {
      unawaited(_pipeline.runBackfill().then((_) => _syncInBackground()));
    } else {
      _syncInBackground();
    }
  }

  /// Fire-and-forget upload. No-op unless the user turned sync on.
  void _syncInBackground() {
    final sync = widget.cloudSync;
    if (sync == null) return;
    unawaited(sync.syncNow());
  }

  @override
  void dispose() {
    unawaited(_incomingSmsSub?.cancel());
    if (_ownsAppRoleCubit) {
      unawaited(_appRoleCubit.close());
    }
    unawaited(_threadsBloc.close());
    unawaited(_organizeCubit.close());
    unawaited(_settingsCubit.close());
    unawaited(_expenseBloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: <RepositoryProvider<dynamic>>[
        RepositoryProvider<SmsRepository>.value(value: widget.smsRepository),
        RepositoryProvider<ExpenseRepository>.value(
          value: widget.expenseRepository,
        ),
        RepositoryProvider<SettingsRepository>.value(
          value: widget.settingsRepository,
        ),
        RepositoryProvider<BackfillPipeline>.value(value: _pipeline),
      ],
      child: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<AppRoleCubit>.value(value: _appRoleCubit),
          BlocProvider<ThreadsBloc>.value(value: _threadsBloc),
          BlocProvider<OrganizeCubit>.value(value: _organizeCubit),
          BlocProvider<SettingsCubit>.value(value: _settingsCubit),
          BlocProvider<ExpenseBloc>.value(value: _expenseBloc),
        ],
        child: MultiBlocListener(
          listeners: <BlocListener<dynamic, dynamic>>[
            BlocListener<SettingsCubit, SettingsState>(
              listenWhen: (prev, curr) =>
                  prev.settings.isDemoMode != curr.settings.isDemoMode,
              listener: (context, state) {
                _appRoleCubit.syncSettingsDemoMode(state.settings.isDemoMode);
              },
            ),
            BlocListener<AppRoleCubit, AppRoleState>(
              listenWhen: (prev, curr) =>
                  (!prev.hasSmsPermissions && curr.hasSmsPermissions) ||
                  (!prev.isDefaultSmsApp && curr.isDefaultSmsApp),
              listener: (context, state) {
                if (state.hasSmsPermissions || state.isDefaultSmsApp) {
                  _threadsBloc.add(const ThreadsRefreshRequested());
                  _expenseBloc.add(const ExpenseBackfillRequested());
                }
              },
            ),
          ],
          child: BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, settingsState) {
              final density = settingsState.settings.uiDensity;
              return MaterialApp(
                title: 'Scroll SMS',
                debugShowCheckedModeBanner: false,
                themeMode: settingsState.flutterThemeMode,
                theme: AppTheme.light(
                  seedColor: settingsState.seedColor,
                  useDynamicColor: settingsState.useDynamicColor,
                  density: density,
                ),
                darkTheme: AppTheme.dark(
                  seedColor: settingsState.seedColor,
                  useDynamicColor: settingsState.useDynamicColor,
                  density: density,
                ),
                home: HomeShell(
                  onManualExpenseRequested: (sms) async {
                    await _pipeline.addMissedSms(sms);
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
