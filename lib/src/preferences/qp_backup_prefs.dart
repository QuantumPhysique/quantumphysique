part of 'qp_preferences.dart';

/// A preference a backup carries, with its default value as stored.
final class QPBackupSetting<T extends Object> {
  /// Creates a setting stored as [T], whose stored values [isValid] accepts.
  const QPBackupSetting(this.defaultValue, {bool Function(T value)? isValid})
    : _isValid = isValid;

  /// Stored value of the setting at its default.
  final T defaultValue;

  final bool Function(T value)? _isValid;

  /// Whether the app can read [value] from a backup for this setting.
  bool accepts(Object? value) =>
      value is T && (_isValid == null || _isValid(value));
}

/// Backup of the settings in [QPPreferences].
extension QPBackupPrefsExtension on QPPreferences {
  /// Stored values of [settings] that differ from their defaults.
  Map<String, Object> exportSettings(
    Map<String, QPBackupSetting<Object>> settings,
  ) => <String, Object>{
    for (final MapEntry<String, QPBackupSetting<Object>> entry
        in settings.entries)
      if (prefs.get(entry.key) case final Object value
          when value != entry.value.defaultValue)
        entry.key: value,
  };

  /// Resets [settings] to their defaults, then stores the [values] of a backup
  /// over them, skipping unknown keys and values the app cannot read.
  Future<void> restoreSettings(
    Map<String, QPBackupSetting<Object>> settings,
    Map<String, Object?> values,
  ) async {
    for (final MapEntry<String, QPBackupSetting<Object>> entry
        in settings.entries) {
      final Object value = switch (values[entry.key]) {
        final Object v when entry.value.accepts(v) => v,
        _ => entry.value.defaultValue,
      };
      await switch (value) {
        final String v => prefs.setString(entry.key, v),
        final bool v => prefs.setBool(entry.key, v),
        final int v => prefs.setInt(entry.key, v),
        final double v => prefs.setDouble(entry.key, v),
        _ => throw ArgumentError.value(value, entry.key, 'No preference type'),
      };
    }
  }
}
