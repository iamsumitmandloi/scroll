import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/expense_entities.dart';
import '../../domain/repositories/settings_repository.dart';

/// Persists [AppSettings] via [SharedPreferences] on Android/IO, and uses a
/// strictly in-memory store on Web (storing ZERO bytes in browser storage).
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl({
    bool? inMemoryOnly,
    SharedPreferences? preferences,
    AppSettings? initialSettings,
  })  : _inMemoryOnly = inMemoryOnly ?? kIsWeb,
        _preferences = preferences,
        _memorySettings = initialSettings ??
            const AppSettings(
              isDemoMode: kIsWeb,
              // The web/desktop demo has no Cloudflare creds and must not call
              // any cloud AI, so it keeps the canned engine. Android defaults
              // to the AI engine (see AppSettings).
              aiEngine: kIsWeb
                  ? AiEngineType.demo
                  : AiEngineType.cloudflareWorkersAi,
            );

  static const String _prefix = 'scroll_settings_';
  static const String _kAiEngine = '${_prefix}ai_engine';
  static const String _kBackfillDepth = '${_prefix}backfill_depth';
  static const String _kUiDensity = '${_prefix}ui_density';
  static const String _kCfAccountId = '${_prefix}cf_account_id';
  static const String _kCfApiToken = '${_prefix}cf_api_token';
  static const String _kCfModel = '${_prefix}cf_model';
  static const String _kAutoExtract = '${_prefix}auto_extract_incoming';
  static const String _kShowNotifs = '${_prefix}show_expense_notifs';
  static const String _kMaskPii = '${_prefix}mask_pii_before_ai';
  static const String _kDedupeWindow = '${_prefix}dedupe_window_min';
  static const String _kBackfillBatchSize = '${_prefix}backfill_batch_size';
  static const String _kDemoMode = '${_prefix}demo_mode';
  static const String _kOnboardingDone = '${_prefix}onboarding_done';
  static const String _kDefaultSimId = '${_prefix}default_sim_sub_id';
  static const String _kThemeMode = '${_prefix}theme_mode';
  static const String _kUseDynamicColor = '${_prefix}use_dynamic_color';
  static const String _kCloudSyncEnabled = '${_prefix}cloud_sync_enabled';
  static const String _kCloudSyncUrl = '${_prefix}cloud_sync_url';
  static const String _kCloudSyncToken = '${_prefix}cloud_sync_token';

  final bool _inMemoryOnly;
  SharedPreferences? _preferences;
  AppSettings _memorySettings;

  final StreamController<AppSettings> _controller =
      StreamController<AppSettings>.broadcast();

  Future<SharedPreferences?> _getPrefs() async {
    if (_inMemoryOnly) return null;
    return _preferences ??= await SharedPreferences.getInstance();
  }

  @override
  Future<AppSettings> getSettings() async {
    if (_inMemoryOnly) {
      return _memorySettings;
    }
    final prefs = await _getPrefs();
    if (prefs == null) return _memorySettings;

    final aiRaw = prefs.getString(_kAiEngine);
    final depthRaw = prefs.getString(_kBackfillDepth);
    final densityRaw = prefs.getString(_kUiDensity);

    final loaded = AppSettings(
      aiEngine: _parseEnum(
        AiEngineType.values,
        aiRaw,
        AiEngineType.cloudflareWorkersAi,
      ),
      backfillDepth: _parseEnum(
        BackfillDepth.values,
        depthRaw,
        BackfillDepth.allHistory,
      ),
      uiDensity: _parseEnum(
        UiDensity.values,
        densityRaw,
        UiDensity.comfortable,
      ),
      cloudflareAccountId: prefs.getString(_kCfAccountId),
      cloudflareApiToken: prefs.getString(_kCfApiToken),
      cloudflareModel:
          prefs.getString(_kCfModel) ?? '@cf/meta/llama-3.1-8b-instruct',
      autoExtractIncomingSms: prefs.getBool(_kAutoExtract) ?? true,
      showExpenseNotifications: prefs.getBool(_kShowNotifs) ?? true,
      maskPiiBeforeCloudAi: prefs.getBool(_kMaskPii) ?? true,
      dedupeWindowMinutes: prefs.getInt(_kDedupeWindow) ?? 10,
      // Older builds stored 10-20, which truncates the model's JSON. Clamp.
      backfillBatchSize: (prefs.getInt(_kBackfillBatchSize) ??
              AppSettings.defaultBackfillBatchSize)
          .clamp(
        AppSettings.minBackfillBatchSize,
        AppSettings.maxBackfillBatchSize,
      ),
      isDemoMode: prefs.getBool(_kDemoMode) ?? false,
      hasCompletedOnboarding: prefs.getBool(_kOnboardingDone) ?? false,
      defaultSimSubscriptionId: prefs.getInt(_kDefaultSimId),
      themeMode: prefs.getString(_kThemeMode) ?? 'system',
      useDynamicColor: prefs.getBool(_kUseDynamicColor) ?? true,
      cloudSyncEnabled: prefs.getBool(_kCloudSyncEnabled) ?? false,
      cloudSyncUrl: prefs.getString(_kCloudSyncUrl),
      cloudSyncToken: prefs.getString(_kCloudSyncToken),
    );
    _memorySettings = loaded;
    return loaded;
  }

  @override
  Stream<AppSettings> watchSettings() async* {
    yield await getSettings();
    yield* _controller.stream;
  }

  @override
  Future<void> updateSettings(AppSettings settings) async {
    _memorySettings = settings;
    if (!_inMemoryOnly) {
      final prefs = await _getPrefs();
      if (prefs != null) {
        await prefs.setString(_kAiEngine, settings.aiEngine.name);
        await prefs.setString(_kBackfillDepth, settings.backfillDepth.name);
        await prefs.setString(_kUiDensity, settings.uiDensity.name);
        if (settings.cloudflareAccountId != null) {
          await prefs.setString(_kCfAccountId, settings.cloudflareAccountId!);
        } else {
          await prefs.remove(_kCfAccountId);
        }
        if (settings.cloudflareApiToken != null) {
          await prefs.setString(_kCfApiToken, settings.cloudflareApiToken!);
        } else {
          await prefs.remove(_kCfApiToken);
        }
        await prefs.setString(_kCfModel, settings.cloudflareModel);
        await prefs.setBool(_kAutoExtract, settings.autoExtractIncomingSms);
        await prefs.setBool(_kShowNotifs, settings.showExpenseNotifications);
        await prefs.setBool(_kMaskPii, settings.maskPiiBeforeCloudAi);
        await prefs.setInt(_kDedupeWindow, settings.dedupeWindowMinutes);
        await prefs.setInt(_kBackfillBatchSize, settings.backfillBatchSize);
        await prefs.setBool(_kDemoMode, settings.isDemoMode);
        await prefs.setBool(_kOnboardingDone, settings.hasCompletedOnboarding);
        if (settings.defaultSimSubscriptionId != null) {
          await prefs.setInt(
            _kDefaultSimId,
            settings.defaultSimSubscriptionId!,
          );
        } else {
          await prefs.remove(_kDefaultSimId);
        }
        await prefs.setString(_kThemeMode, settings.themeMode);
        await prefs.setBool(_kUseDynamicColor, settings.useDynamicColor);
        await prefs.setBool(_kCloudSyncEnabled, settings.cloudSyncEnabled);
        if (settings.cloudSyncUrl != null) {
          await prefs.setString(_kCloudSyncUrl, settings.cloudSyncUrl!);
        } else {
          await prefs.remove(_kCloudSyncUrl);
        }
        if (settings.cloudSyncToken != null) {
          await prefs.setString(_kCloudSyncToken, settings.cloudSyncToken!);
        } else {
          await prefs.remove(_kCloudSyncToken);
        }
      }
    }
    if (!_controller.isClosed) {
      _controller.add(settings);
    }
  }

  @override
  Future<void> updateAiEngine(AiEngineType engine) async {
    final current = await getSettings();
    await updateSettings(current.copyWith(aiEngine: engine));
  }

  @override
  Future<void> updateBackfillDepth(BackfillDepth depth) async {
    final current = await getSettings();
    await updateSettings(current.copyWith(backfillDepth: depth));
  }

  @override
  Future<void> updateUiDensity(UiDensity density) async {
    final current = await getSettings();
    await updateSettings(current.copyWith(uiDensity: density));
  }

  @override
  Future<void> updateCloudflareCredentials({
    required String accountId,
    required String apiToken,
    String? model,
  }) async {
    final current = await getSettings();
    await updateSettings(
      current.copyWith(
        cloudflareAccountId: accountId.trim(),
        cloudflareApiToken: apiToken.trim(),
        cloudflareModel: (model != null && model.trim().isNotEmpty)
            ? model.trim()
            : current.cloudflareModel,
      ),
    );
  }

  @override
  Future<void> clearCloudflareCredentials() async {
    final current = await getSettings();
    await updateSettings(
      current.copyWith(
        clearCloudflareAccountId: true,
        clearCloudflareApiToken: true,
      ),
    );
  }

  Future<void> dispose() async {
    await _controller.close();
  }

  static T _parseEnum<T extends Enum>(
    List<T> values,
    String? name,
    T fallback,
  ) {
    if (name == null || name.isEmpty) return fallback;
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
