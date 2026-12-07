import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/appearance_settings.dart';

/// Persists appearance customization, theme presets, and sync metadata locally.
class SettingsRepository {
  /// Creates a [SettingsRepository].
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String _appearanceKey = 'rupee_glass_appearance_v1';
  static const String _customPresetsKey = 'rupee_glass_custom_presets_v1';
  static const String _lastBackfillMsKey = 'rupee_glass_last_backfill_ms';
  static const String _customBankSendersKey = 'rupee_glass_custom_senders_v1';

  /// Loads persisted [AppearanceSettings], returning defaults if unset.
  AppearanceSettings loadAppearance() {
    final raw = _prefs.getString(_appearanceKey);
    if (raw == null || raw.isEmpty) {
      return const AppearanceSettings();
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, Object?>;
      return AppearanceSettings.fromJson(decoded);
    } catch (_) {
      return const AppearanceSettings();
    }
  }

  /// Saves [settings] locally.
  Future<void> saveAppearance(AppearanceSettings settings) async {
    await _prefs.setString(_appearanceKey, jsonEncode(settings.toJson()));
  }

  /// Loads user-saved named theme presets (`name -> jsonString`).
  Map<String, String> loadCustomThemePresets() {
    final raw = _prefs.getString(_customPresetsKey);
    if (raw == null || raw.isEmpty) return <String, String>{};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return <String, String>{};
    }
  }

  /// Saves a named theme preset locally.
  Future<void> saveCustomThemePreset(String name, String presetJson) async {
    final current = loadCustomThemePresets();
    current[name.trim()] = presetJson;
    await _prefs.setString(_customPresetsKey, jsonEncode(current));
  }

  /// Deletes a saved theme preset.
  Future<void> deleteCustomThemePreset(String name) async {
    final current = loadCustomThemePresets();
    current.remove(name);
    await _prefs.setString(_customPresetsKey, jsonEncode(current));
  }

  /// Timestamp of last completed SMS backfill/sync.
  int get lastSyncTimestampMs => _prefs.getInt(_lastBackfillMsKey) ?? 0;

  /// Updates the last completed SMS sync timestamp.
  Future<void> setLastSyncTimestampMs(int ms) =>
      _prefs.setInt(_lastBackfillMsKey, ms);

  /// Loads optional extra user-configured bank sender codes (`CODE -> BankName`).
  Map<String, String> loadCustomBankSenders() {
    final raw = _prefs.getString(_customBankSendersKey);
    if (raw == null || raw.isEmpty) return const <String, String>{};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return const <String, String>{};
    }
  }

  /// Persists custom bank sender code mappings.
  Future<void> saveCustomBankSenders(Map<String, String> map) =>
      _prefs.setString(_customBankSendersKey, jsonEncode(map));
}
