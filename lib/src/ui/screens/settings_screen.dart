import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/app_role_cubit.dart';
import '../../bloc/expense_bloc.dart';
import '../../bloc/organize_cubit.dart';
import '../../bloc/settings_cubit.dart';
import '../../domain/entities/expense_entities.dart';
import '../../domain/entities/sms_entities.dart';
import '../../theme/app_theme.dart';
import '../widgets/formatters.dart';

/// Settings screen covering Appearance, Labels & Blocked Sender Patterns,
/// AI Engine & Cloudflare config, live PII masking sandbox, and Backfill trigger.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    this.settingsCubit,
    this.organizeCubit,
    this.appRoleCubit,
    this.expenseBloc,
  });

  final SettingsCubit? settingsCubit;
  final OrganizeCubit? organizeCubit;
  final AppRoleCubit? appRoleCubit;
  final ExpenseBloc? expenseBloc;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _cfAccountCtrl = TextEditingController();
  final TextEditingController _cfTokenCtrl = TextEditingController();
  final TextEditingController _cfModelCtrl = TextEditingController();
  final TextEditingController _piiSandboxCtrl = TextEditingController();
  final TextEditingController _syncUrlCtrl = TextEditingController();
  final TextEditingController _syncTokenCtrl = TextEditingController();
  bool _syncEnabled = false;
  bool _obscureToken = true;
  bool _initializedControllers = false;

  SettingsCubit _settingsCubit(BuildContext context) =>
      widget.settingsCubit ?? context.read<SettingsCubit>();

  OrganizeCubit? _organizeCubit(BuildContext context) {
    if (widget.organizeCubit != null) return widget.organizeCubit;
    try {
      return context.read<OrganizeCubit>();
    } catch (_) {
      return null;
    }
  }

  AppRoleCubit? _appRoleCubit(BuildContext context) {
    if (widget.appRoleCubit != null) return widget.appRoleCubit;
    try {
      return context.read<AppRoleCubit>();
    } catch (_) {
      return null;
    }
  }

  ExpenseBloc? _expenseBloc(BuildContext context) {
    if (widget.expenseBloc != null) return widget.expenseBloc;
    try {
      return context.read<ExpenseBloc>();
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _cfAccountCtrl.dispose();
    _cfTokenCtrl.dispose();
    _cfModelCtrl.dispose();
    _piiSandboxCtrl.dispose();
    _syncUrlCtrl.dispose();
    _syncTokenCtrl.dispose();
    super.dispose();
  }

  void _syncControllersOnce(SettingsState state) {
    if (_initializedControllers) return;
    _initializedControllers = true;
    _cfAccountCtrl.text = state.settings.cloudflareAccountId ?? '';
    _cfTokenCtrl.text = state.settings.cloudflareApiToken ?? '';
    _cfModelCtrl.text = state.settings.cloudflareModel;
    _piiSandboxCtrl.text = state.piiPreviewInput;
    _syncUrlCtrl.text = state.settings.cloudSyncUrl ?? '';
    _syncTokenCtrl.text = state.settings.cloudSyncToken ?? '';
    _syncEnabled = state.settings.cloudSyncEnabled;
  }

  Future<void> _showLabelDialog(
    BuildContext context,
    OrganizeCubit organizeCubit, {
    MessageLabel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final palette = <int>[
      0xFF0B57D0,
      0xFF146C2E,
      0xFFB3261E,
      0xFF8E24AA,
      0xFFE67E22,
      0xFF006A6A,
    ];
    var selectedColor = existing?.colorValue ?? palette.first;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? 'New label' : 'Edit label'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  TextField(
                    key: const Key('label_name_field'),
                    controller: nameCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Label name',
                      hintText: 'e.g. Tax Deductible, Family',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: palette.map((c) {
                      final isSelected = selectedColor == c;
                      return GestureDetector(
                        onTap: () => setDialogState(() => selectedColor = c),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Color(c),
                          child: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  key: const Key('save_label_button'),
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    Navigator.pop(dialogCtx);
                    unawaited(
                      organizeCubit.saveLabel(
                        id: existing?.id,
                        name: name,
                        colorValue: selectedColor,
                      ),
                    );
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
    nameCtrl.dispose();
  }

  Future<void> _showBlockPatternDialog(
    BuildContext context,
    OrganizeCubit organizeCubit,
  ) async {
    final patternCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    var mode = 'wildcard';

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text('Block sender ID pattern'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextField(
                    key: const Key('block_pattern_field'),
                    controller: patternCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Sender ID or pattern',
                      hintText: 'AD-* or +919999888877',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    key: const Key('block_mode_dropdown'),
                    initialValue: mode,
                    decoration: const InputDecoration(labelText: 'Match mode'),
                    items: const <DropdownMenuItem<String>>[
                      DropdownMenuItem(
                        value: 'wildcard',
                        child: Text('Wildcard (e.g. AD-*)'),
                      ),
                      DropdownMenuItem(
                        value: 'exact',
                        child: Text('Exact sender / number'),
                      ),
                      DropdownMenuItem(
                        value: 'prefix',
                        child: Text('Starts with (prefix)'),
                      ),
                      DropdownMenuItem(
                        value: 'contains',
                        child: Text('Contains'),
                      ),
                      DropdownMenuItem(
                        value: 'regex',
                        child: Text('Regular expression'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => mode = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Reason (optional)',
                    ),
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  key: const Key('save_block_pattern_button'),
                  onPressed: () {
                    final pattern = patternCtrl.text.trim();
                    if (pattern.isEmpty) return;
                    Navigator.pop(dialogCtx);
                    unawaited(
                      organizeCubit.addBlockedPattern(
                        pattern: pattern,
                        treatAsWildcard: mode == 'wildcard',
                        matchType: switch (mode) {
                          'prefix' => BlockMatchType.prefix,
                          'contains' => BlockMatchType.contains,
                          'regex' => BlockMatchType.regex,
                          _ => BlockMatchType.exact,
                        },
                        reason: reasonCtrl.text,
                      ),
                    );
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
    reasonCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsCubit = _settingsCubit(context);
    final organizeCubit = _organizeCubit(context);
    final appRoleCubit = _appRoleCubit(context);
    final expenseBloc = _expenseBloc(context);

    return BlocConsumer<SettingsCubit, SettingsState>(
      bloc: settingsCubit,
      listener: (context, state) {
        if (state.statusMessage != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.statusMessage!)));
          settingsCubit.clearStatusMessage();
        }
      },
      builder: (context, state) {
        _syncControllersOnce(state);
        final theme = Theme.of(context);
        final density = context.densityTheme;
        final settings = state.settings;

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: EdgeInsets.all(density.listTilePadding.left),
            children: <Widget>[
              const _SectionTitle('Appearance'),
              Card(
                child: Padding(
                  padding: density.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Theme mode', style: theme.textTheme.labelLarge),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          segments: const <ButtonSegment<String>>[
                            ButtonSegment(
                              value: 'system',
                              label: Text('System'),
                              icon: Icon(Icons.brightness_auto_outlined),
                            ),
                            ButtonSegment(
                              value: 'light',
                              label: Text('Light'),
                              icon: Icon(Icons.light_mode_outlined),
                            ),
                            ButtonSegment(
                              value: 'dark',
                              label: Text('Dark'),
                              icon: Icon(Icons.dark_mode_outlined),
                            ),
                          ],
                          selected: <String>{settings.themeMode},
                          onSelectionChanged: (sel) =>
                              settingsCubit.setThemeMode(sel.first),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Dynamic color palette'),
                        subtitle: const Text(
                          'Use adaptive system/dynamic Material 3 accent',
                        ),
                        value: state.useDynamicColor,
                        onChanged: settingsCubit.setDynamicColor,
                      ),
                      if (!state.useDynamicColor) ...<Widget>[
                        const SizedBox(height: 8),
                        Text('Seed color', style: theme.textTheme.labelLarge),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: AppTheme.seedOptions.map((option) {
                            final selected =
                                option.color.toARGB32() == state.seedColorValue;
                            return ChoiceChip(
                              avatar: CircleAvatar(
                                radius: 10,
                                backgroundColor: option.color,
                              ),
                              label: Text(option.name),
                              selected: selected,
                              onSelected: (_) =>
                                  settingsCubit.setSeedColor(option.color),
                            );
                          }).toList(growable: false),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text('List density', style: theme.textTheme.labelLarge),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<UiDensity>(
                          segments: UiDensity.values
                              .map(
                                (d) => ButtonSegment<UiDensity>(
                                  value: d,
                                  label: Text(AppFormatters.uiDensityLabel(d)),
                                ),
                              )
                              .toList(growable: false),
                          selected: <UiDensity>{settings.uiDensity},
                          onSelectionChanged: (sel) =>
                              settingsCubit.setUiDensity(sel.first),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: density.sectionSpacing),
              if (organizeCubit != null) ...<Widget>[
                const _SectionTitle('Labels & Blocked Senders'),
                BlocBuilder<OrganizeCubit, OrganizeState>(
                  bloc: organizeCubit,
                  builder: (context, orgState) {
                    return Card(
                      child: Padding(
                        padding: density.cardPadding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Text(
                                  'Labels (${orgState.labels.length})',
                                  style: theme.textTheme.titleSmall,
                                ),
                                const Spacer(),
                                TextButton.icon(
                                  key: const Key('add_label_button'),
                                  onPressed: () => _showLabelDialog(
                                    context,
                                    organizeCubit,
                                  ),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Add label'),
                                ),
                              ],
                            ),
                            if (orgState.labels.isEmpty)
                              Text(
                                'No custom labels yet.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              )
                            else
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: orgState.labels.map((label) {
                                  return InputChip(
                                    avatar: CircleAvatar(
                                      radius: 8,
                                      backgroundColor: Color(label.colorValue),
                                    ),
                                    label: Text(label.name),
                                    onPressed: () => _showLabelDialog(
                                      context,
                                      organizeCubit,
                                      existing: label,
                                    ),
                                    onDeleted: () =>
                                        organizeCubit.deleteLabel(label.id),
                                  );
                                }).toList(growable: false),
                              ),
                            const Divider(height: 24),
                            Row(
                              children: <Widget>[
                                Text(
                                  'Blocked patterns (${orgState.blockedSenders.length})',
                                  style: theme.textTheme.titleSmall,
                                ),
                                const Spacer(),
                                TextButton.icon(
                                  key: const Key('add_block_pattern_button'),
                                  onPressed: () => _showBlockPatternDialog(
                                    context,
                                    organizeCubit,
                                  ),
                                  icon: const Icon(Icons.block_rounded, size: 18),
                                  label: const Text('Block ID'),
                                ),
                              ],
                            ),
                            if (orgState.blockedSenders.isEmpty)
                              Text(
                                'No blocked sender patterns.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              )
                            else
                              ...orgState.blockedSenders.map(
                                (b) => ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.block_rounded),
                                  title: Text(b.pattern),
                                  subtitle: Text(
                                    '${b.matchType.name.toUpperCase()}${b.reason != null ? ' · ${b.reason}' : ''}',
                                  ),
                                  trailing: IconButton(
                                    tooltip: 'Unblock',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => organizeCubit
                                        .removeBlockedPattern(b.id),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: density.sectionSpacing),
              ],
              const _SectionTitle('Expense AI & Backfill'),
              Card(
                child: Padding(
                  padding: density.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      DropdownButtonFormField<AiEngineType>(
                        key: const Key('ai_engine_dropdown'),
                        initialValue: settings.aiEngine,
                        decoration: const InputDecoration(
                          labelText: 'AI Extraction Engine',
                        ),
                        items: AiEngineType.values
                            .map(
                              (e) => DropdownMenuItem<AiEngineType>(
                                value: e,
                                child: Text(AppFormatters.aiEngineLabel(e)),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (engine) {
                          if (engine != null) {
                            unawaited(settingsCubit.setAiEngine(engine));
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Historical backfill depth',
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<BackfillDepth>(
                          segments: const <ButtonSegment<BackfillDepth>>[
                            ButtonSegment(
                              value: BackfillDepth.allHistory,
                              label: Text('All history'),
                            ),
                            ButtonSegment(
                              value: BackfillDepth.last12Months,
                              label: Text('Last 12 months'),
                            ),
                          ],
                          selected: <BackfillDepth>{settings.backfillDepth},
                          onSelectionChanged: (sel) =>
                              settingsCubit.setBackfillDepth(sel.first),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Auto-extract incoming SMS'),
                        value: settings.autoExtractIncomingSms,
                        onChanged: settingsCubit.setAutoExtractIncomingSms,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Expense summary notifications'),
                        value: settings.showExpenseNotifications,
                        onChanged: settingsCubit.setShowExpenseNotifications,
                      ),
                      if (expenseBloc != null) ...<Widget>[
                        const SizedBox(height: 8),
                        FilledButton.tonalIcon(
                          key: const Key('settings_backfill_button'),
                          onPressed: () {
                            expenseBloc.add(const ExpenseBackfillRequested());
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Started SMS expense backfill'),
                              ),
                            );
                          },
                          icon: const Icon(Icons.sync_rounded),
                          label: const Text('Run SMS Expense Backfill Now'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(height: density.sectionSpacing),
              const _SectionTitle('Money SMS sync (optional)'),
              Card(
                child: Padding(
                  padding: density.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Uploads only bank/UPI SMS to your own sync server so an '
                        'agent can review them. OTPs, personal chats and login '
                        'alerts never leave this phone.',
                        style: theme.textTheme.bodySmall,
                      ),
                      SwitchListTile(
                        key: const Key('cloud_sync_switch'),
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Sync money SMS'),
                        value: _syncEnabled,
                        onChanged: (v) => setState(() => _syncEnabled = v),
                      ),
                      TextField(
                        key: const Key('cloud_sync_url_field'),
                        controller: _syncUrlCtrl,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Sync server URL',
                          hintText: 'https://scroll-sync.<you>.workers.dev',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('cloud_sync_token_field'),
                        controller: _syncTokenCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Device token',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          FilledButton(
                            key: const Key('cloud_sync_save_button'),
                            onPressed: () => settingsCubit.saveCloudSync(
                              enabled: _syncEnabled,
                              url: _syncUrlCtrl.text,
                              token: _syncTokenCtrl.text,
                            ),
                            child: const Text('Save sync settings'),
                          ),
                          const SizedBox(width: 8),
                          if (settingsCubit.canCloudSyncNow &&
                              settings.cloudSyncEnabled &&
                              settings.hasCloudSyncConfig)
                            TextButton(
                              key: const Key('cloud_sync_now_button'),
                              onPressed: settingsCubit.cloudSyncNow,
                              child: const Text('Sync now'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: density.sectionSpacing),
              const _SectionTitle('Cloudflare Workers AI & PII Masking'),
              Card(
                child: Padding(
                  padding: density.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      TextField(
                        key: const Key('cf_account_id_field'),
                        controller: _cfAccountCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Cloudflare Account ID',
                          hintText: '32-char account ID',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('cf_api_token_field'),
                        controller: _cfTokenCtrl,
                        obscureText: _obscureToken,
                        decoration: InputDecoration(
                          labelText: 'Cloudflare API Token',
                          suffixIcon: IconButton(
                            tooltip: _obscureToken ? 'Show' : 'Hide',
                            icon: Icon(
                              _obscureToken
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _obscureToken = !_obscureToken),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('cf_model_field'),
                        controller: _cfModelCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Workers AI Model',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: <Widget>[
                          FilledButton(
                            key: const Key('cf_save_button'),
                            onPressed: () =>
                                settingsCubit.saveCloudflareCredentials(
                              accountId: _cfAccountCtrl.text,
                              apiToken: _cfTokenCtrl.text,
                              model: _cfModelCtrl.text,
                            ),
                            child: const Text('Save Cloudflare config'),
                          ),
                          const SizedBox(width: 8),
                          if (settings.hasCloudflareCredentials)
                            TextButton(
                              onPressed: () {
                                _cfAccountCtrl.clear();
                                _cfTokenCtrl.clear();
                                unawaited(
                                  settingsCubit.clearCloudflareCredentials(),
                                );
                              },
                              child: const Text('Clear'),
                            ),
                        ],
                      ),
                      const Divider(height: 24),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Mask PII before Cloud AI'),
                        subtitle: const Text(
                          'Replaces phone numbers, emails & personal names while preserving amounts, XX1234, Ref IDs & merchant VPAs',
                        ),
                        value: settings.maskPiiBeforeCloudAi,
                        onChanged: settingsCubit.setMaskPiiBeforeCloudAi,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'PII Masking Sandbox Preview',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        key: const Key('pii_sandbox_input'),
                        controller: _piiSandboxCtrl,
                        minLines: 2,
                        maxLines: 4,
                        onChanged: settingsCubit.updatePiiPreview,
                        decoration: const InputDecoration(
                          labelText: 'Sample SMS input',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Masked payload sent to Cloud AI:',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              state.piiPreviewMasked,
                              key: const Key('pii_sandbox_output'),
                              style: theme.textTheme.bodySmall,
                            ),
                            if (state.piiTokenMap.isNotEmpty) ...<Widget>[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: state.piiTokenMap.entries
                                    .map(
                                      (e) => Chip(
                                        label: Text('${e.key} ← ${e.value}'),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    )
                                    .toList(growable: false),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: density.sectionSpacing),
              const _SectionTitle('App Role & Mode'),
              Card(
                child: Padding(
                  padding: density.cardPadding,
                  child: Column(
                    children: <Widget>[
                      if (appRoleCubit != null)
                        BlocBuilder<AppRoleCubit, AppRoleState>(
                          bloc: appRoleCubit,
                          builder: (context, roleState) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                roleState.isDemoMode
                                    ? Icons.science_outlined
                                    : (roleState.isDefaultSmsApp
                                        ? Icons.verified_user_outlined
                                        : Icons.sms_outlined),
                              ),
                              title: Text(
                                roleState.isDemoMode
                                    ? 'Running in Demo Mode'
                                    : (roleState.isDefaultSmsApp
                                        ? 'Default SMS handler active'
                                        : 'Not default SMS handler'),
                              ),
                              trailing: (!roleState.isDemoMode &&
                                      !roleState.isDefaultSmsApp)
                                  ? FilledButton.tonal(
                                      onPressed: appRoleCubit.requestSmsRole,
                                      child: const Text('Set default'),
                                    )
                                  : null,
                            );
                          },
                        ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Force Demo Mode'),
                        subtitle: const Text(
                          'Use in-memory sample Indian SMS & expenses',
                        ),
                        value: settings.isDemoMode,
                        onChanged: (val) {
                          unawaited(settingsCubit.setDemoMode(val));
                          appRoleCubit?.syncSettingsDemoMode(val);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 36),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
