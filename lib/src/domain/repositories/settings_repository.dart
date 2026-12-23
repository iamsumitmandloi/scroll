import '../entities/expense_entities.dart';

/// Domain contract for persisted application preferences and AI configuration.
abstract interface class SettingsRepository {
  /// Returns the current [AppSettings] snapshot.
  Future<AppSettings> getSettings();

  /// Watches changes to [AppSettings].
  Stream<AppSettings> watchSettings();

  /// Persists the full [AppSettings] object.
  Future<void> updateSettings(AppSettings settings);

  /// Switches the active AI extraction backend.
  Future<void> updateAiEngine(AiEngineType engine);

  /// Switches the historical SMS backfill depth.
  Future<void> updateBackfillDepth(BackfillDepth depth);

  /// Switches the inbox/ledger UI density.
  Future<void> updateUiDensity(UiDensity density);

  /// Saves Cloudflare Workers AI account ID, API token, and optional model ID.
  Future<void> updateCloudflareCredentials({
    required String accountId,
    required String apiToken,
    String? model,
  });

  /// Clears stored Cloudflare Workers AI credentials.
  Future<void> clearCloudflareCredentials();
}
