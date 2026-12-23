import 'dart:async';

import 'package:equatable/equatable.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/expense_entities.dart';
import '../domain/expense/money_sms_cloud_sync.dart';
import '../domain/expense/pii_masker.dart';
import '../domain/repositories/settings_repository.dart';
import '../theme/app_theme.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.settings = const AppSettings(),
    this.seedColorValue = 0xFF00677F,
    this.piiPreviewInput = defaultSampleSms,
    this.piiPreviewMasked = '',
    this.piiTokenMap = const <String, String>{},
    this.isLoading = true,
    this.error,
    this.statusMessage,
  });

  static const String defaultSampleSms =
      'INR 2,000.00 credited to A/C XX1234 from 9845098450@okaxis / Rahul Verma (+919876543210, rahul@example.com) Ref 435609112233. Paid Rs.349 to swiggy@icici.';

  final AppSettings settings;
  final int seedColorValue;
  final String piiPreviewInput;
  final String piiPreviewMasked;
  final Map<String, String> piiTokenMap;
  final bool isLoading;
  final String? error;
  final String? statusMessage;

  bool get useDynamicColor => settings.useDynamicColor;

  ThemeMode get flutterThemeMode {
    switch (settings.themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Color get seedColor => Color(seedColorValue);

  SettingsState copyWith({
    AppSettings? settings,
    int? seedColorValue,
    String? piiPreviewInput,
    String? piiPreviewMasked,
    Map<String, String>? piiTokenMap,
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? statusMessage,
    bool clearStatusMessage = false,
  }) {
    return SettingsState(
      settings: settings ?? this.settings,
      seedColorValue: seedColorValue ?? this.seedColorValue,
      piiPreviewInput: piiPreviewInput ?? this.piiPreviewInput,
      piiPreviewMasked: piiPreviewMasked ?? this.piiPreviewMasked,
      piiTokenMap: piiTokenMap ?? this.piiTokenMap,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        settings,
        seedColorValue,
        piiPreviewInput,
        piiPreviewMasked,
        piiTokenMap,
        isLoading,
        error,
        statusMessage,
      ];
}

/// Manages theme, dynamic color, UI density, AI engine, Cloudflare config,
/// live PII preview, and backfill depth.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(
    this._settingsRepository, {
    PiiMasker? piiMasker,
    Future<CloudSyncResult> Function()? onCloudSyncNow,
  })  : _piiMasker = piiMasker ?? PiiMasker(),
        _onCloudSyncNow = onCloudSyncNow,
        super(
          SettingsState(
            seedColorValue: AppTheme.defaultSeedColor.toARGB32(),
          ),
        ) {
    final initialMask = _piiMasker.mask(SettingsState.defaultSampleSms);
    emit(
      state.copyWith(
        piiPreviewMasked: initialMask.maskedText,
        piiTokenMap: initialMask.tokenToOriginal,
      ),
    );
  }

  final SettingsRepository _settingsRepository;
  final PiiMasker _piiMasker;
  final Future<CloudSyncResult> Function()? _onCloudSyncNow;
  StreamSubscription<AppSettings>? _settingsSub;

  bool get canCloudSyncNow => _onCloudSyncNow != null;

  /// Saves the money-SMS cloud sync settings (opt-in, off by default).
  Future<void> saveCloudSync({
    required bool enabled,
    required String url,
    required String token,
  }) async {
    final trimmedUrl = url.trim();
    final trimmedToken = token.trim();
    final updated = state.settings.copyWith(
      cloudSyncEnabled: enabled,
      cloudSyncUrl: trimmedUrl.isEmpty ? null : trimmedUrl,
      clearCloudSyncUrl: trimmedUrl.isEmpty,
      cloudSyncToken: trimmedToken.isEmpty ? null : trimmedToken,
      clearCloudSyncToken: trimmedToken.isEmpty,
    );
    await _settingsRepository.updateSettings(updated);
    emit(
      state.copyWith(
        settings: updated,
        statusMessage: enabled
            ? 'Money SMS sync is on'
            : 'Money SMS sync is off',
      ),
    );
  }

  /// Runs one upload now and reports the result in [SettingsState.statusMessage].
  Future<void> cloudSyncNow() async {
    final run = _onCloudSyncNow;
    if (run == null) return;
    final r = await run();
    final String msg;
    if (!r.ran) {
      msg = 'Turn on sync and add the URL and token first';
    } else if (r.error != null) {
      msg = 'Sync stopped: ${r.error}';
    } else {
      msg = 'Synced ${r.uploaded} money SMS'
          '${r.keptLocal > 0 ? ', kept ${r.keptLocal} on the phone' : ''}';
    }
    if (!isClosed) emit(state.copyWith(statusMessage: msg));
  }

  Future<void> loadSettings() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    unawaited(_settingsSub?.cancel());
    _settingsSub = _settingsRepository.watchSettings().listen(
      (settings) {
        if (isClosed) return;
        emit(state.copyWith(settings: settings, isLoading: false));
      },
      onError: (Object error) {
        if (isClosed) return;
        emit(state.copyWith(isLoading: false, error: error.toString()));
      },
    );

    try {
      final current = await _settingsRepository.getSettings();
      if (isClosed) return;
      emit(state.copyWith(settings: current, isLoading: false));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, error: 'Failed to load settings: $e'));
    }
  }

  Future<void> setThemeMode(String themeMode) async {
    final updated = state.settings.copyWith(themeMode: themeMode);
    emit(state.copyWith(settings: updated));
    await _settingsRepository.updateSettings(updated);
  }

  Future<void> setDynamicColor(bool enabled) async {
    final updated = state.settings.copyWith(useDynamicColor: enabled);
    emit(state.copyWith(settings: updated));
    await _settingsRepository.updateSettings(updated);
  }

  Future<void> setSeedColor(Color color) async {
    final updated = state.settings.copyWith(useDynamicColor: false);
    emit(
      state.copyWith(
        settings: updated,
        seedColorValue: color.toARGB32(),
      ),
    );
    await _settingsRepository.updateSettings(updated);
  }

  Future<void> setUiDensity(UiDensity density) async {
    final updated = state.settings.copyWith(uiDensity: density);
    emit(state.copyWith(settings: updated));
    await _settingsRepository.updateUiDensity(density);
  }

  Future<void> setAiEngine(AiEngineType engine) async {
    final updated = state.settings.copyWith(aiEngine: engine);
    emit(state.copyWith(settings: updated));
    await _settingsRepository.updateAiEngine(engine);
  }

  Future<void> setBackfillDepth(BackfillDepth depth) async {
    final updated = state.settings.copyWith(backfillDepth: depth);
    emit(state.copyWith(settings: updated));
    await _settingsRepository.updateBackfillDepth(depth);
  }

  Future<void> setMaskPiiBeforeCloudAi(bool enabled) async {
    final updated = state.settings.copyWith(maskPiiBeforeCloudAi: enabled);
    emit(state.copyWith(settings: updated));
    await _settingsRepository.updateSettings(updated);
  }

  Future<void> setAutoExtractIncomingSms(bool enabled) async {
    final updated = state.settings.copyWith(autoExtractIncomingSms: enabled);
    emit(state.copyWith(settings: updated));
    await _settingsRepository.updateSettings(updated);
  }

  Future<void> setShowExpenseNotifications(bool enabled) async {
    final updated = state.settings.copyWith(showExpenseNotifications: enabled);
    emit(state.copyWith(settings: updated));
    await _settingsRepository.updateSettings(updated);
  }

  Future<void> setDemoMode(bool enabled) async {
    final updated = state.settings.copyWith(isDemoMode: enabled);
    emit(state.copyWith(settings: updated));
    await _settingsRepository.updateSettings(updated);
  }

  Future<void> saveCloudflareCredentials({
    required String accountId,
    required String apiToken,
    String? model,
  }) async {
    final trimmedAccount = accountId.trim();
    final trimmedToken = apiToken.trim();
    final trimmedModel = model?.trim();
    await _settingsRepository.updateCloudflareCredentials(
      accountId: trimmedAccount,
      apiToken: trimmedToken,
      model: (trimmedModel != null && trimmedModel.isNotEmpty)
          ? trimmedModel
          : null,
    );
    emit(
      state.copyWith(
        settings: state.settings.copyWith(
          cloudflareAccountId: trimmedAccount,
          cloudflareApiToken: trimmedToken,
          cloudflareModel:
              (trimmedModel != null && trimmedModel.isNotEmpty)
                  ? trimmedModel
                  : state.settings.cloudflareModel,
        ),
        statusMessage: 'Cloudflare Workers AI configuration saved',
      ),
    );
  }

  Future<void> clearCloudflareCredentials() async {
    await _settingsRepository.clearCloudflareCredentials();
    emit(
      state.copyWith(
        settings: state.settings.copyWith(
          clearCloudflareAccountId: true,
          clearCloudflareApiToken: true,
        ),
        statusMessage: 'Cloudflare credentials cleared',
      ),
    );
  }

  void updatePiiPreview(String sampleSms) {
    final result = _piiMasker.mask(sampleSms);
    emit(
      state.copyWith(
        piiPreviewInput: sampleSms,
        piiPreviewMasked: result.maskedText,
        piiTokenMap: result.tokenToOriginal,
      ),
    );
  }

  void clearStatusMessage() {
    emit(state.copyWith(clearStatusMessage: true));
  }

  @override
  Future<void> close() async {
    unawaited(_settingsSub?.cancel());
    return super.close();
  }
}
