import 'package:shared_preferences/shared_preferences.dart';

import 'logger.dart';

/// Manages all [SharedPreferences] interactions for [UpdateChecker].
class UpdatePersistence {
  UpdatePersistence._();

  // Key prefix to avoid collisions with other packages.
  static const _prefix = 'ucp_';

  static const _lastCheckKey = '${_prefix}last_check_ms';
  static const _skippedVersionKey = '${_prefix}skipped_version';

  // ---------------------------------------------------------------------------
  // Last-check timestamp
  // ---------------------------------------------------------------------------

  /// Saves the current timestamp as the last successful check time.
  static Future<void> saveLastCheckTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _lastCheckKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (e) {
      UpdateLogger.e('Persistence: saveLastCheckTime failed — $e');
    }
  }

  /// Returns the last saved check time, or `null` if never saved.
  static Future<DateTime?> getLastCheckTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = prefs.getInt(_lastCheckKey);
      if (ms == null) return null;
      return DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (e) {
      UpdateLogger.e('Persistence: getLastCheckTime failed — $e');
      return null;
    }
  }

  /// Returns `true` if enough time has passed since the last check,
  /// based on [checkInterval].
  static Future<bool> shouldCheck(Duration checkInterval) async {
    if (checkInterval == Duration.zero) return true;

    final last = await getLastCheckTime();
    if (last == null) return true;

    final elapsed = DateTime.now().difference(last);
    return elapsed >= checkInterval;
  }

  // ---------------------------------------------------------------------------
  // Skip-version persistence
  // ---------------------------------------------------------------------------

  /// Saves [version] as the version the user asked to skip.
  static Future<void> saveSkippedVersion(String version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_skippedVersionKey, version);
      UpdateLogger.d('Persistence: skipped version saved — $version');
    } catch (e) {
      UpdateLogger.e('Persistence: saveSkippedVersion failed — $e');
    }
  }

  /// Returns the version string the user last skipped, or `null`.
  static Future<String?> getSkippedVersion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_skippedVersionKey);
    } catch (_) {
      return null;
    }
  }

  /// Clears the skipped version (e.g. when a newer version is available).
  static Future<void> clearSkippedVersion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_skippedVersionKey);
    } catch (_) {}
  }

  /// Returns `true` if [version] has been explicitly skipped by the user.
  static Future<bool> isVersionSkipped(String version) async {
    final skipped = await getSkippedVersion();
    return skipped == version;
  }
}
