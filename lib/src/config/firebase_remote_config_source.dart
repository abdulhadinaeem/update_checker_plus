import 'dart:convert';

import '../models/remote_config_schema.dart';
import '../utils/logger.dart';
import 'remote_config_source.dart';

/// Integrates with Firebase Remote Config to drive update logic.
///
/// ## Setup
/// 1. Add `firebase_remote_config` to **your app's** `pubspec.yaml`:
///    ```yaml
///    firebase_remote_config: ^5.x.x
///    ```
/// 2. In the Firebase console, create a Remote Config parameter with the key
///    `update_checker_plus` (or a custom key via [configKey]) and set its
///    **default value** to the JSON string matching [RemoteConfigSchema]:
///    ```json
///    {
///      "android": {
///        "latest_version": "2.5.0",
///        "min_required_version": "2.0.0",
///        "force_update": false,
///        "store_url": "https://play.google.com/store/apps/details?id=com.example.app",
///        "release_notes": "Bug fixes and improvements.",
///        "rollout_percentage": 100,
///        "enabled": true
///      },
///      "ios": { "latest_version": "2.5.0", "enabled": true },
///      "maintenance": { "enabled": false }
///    }
///    ```
///
/// ## Usage
/// Configure and pass the Firebase Remote Config instance **before** handing
/// it to this source. `update_checker_plus` does **not** call
/// `setConfigSettings` itself — configure fetch intervals in your app:
///
/// ```dart
/// final remoteConfig = FirebaseRemoteConfig.instance;
///
/// // Configure settings once at startup (in main() or initState).
/// await remoteConfig.setConfigSettings(RemoteConfigSettings(
///   fetchTimeout: const Duration(seconds: 15),
///   minimumFetchInterval: const Duration(hours: 1),
/// ));
///
/// UpdateChecker.configure(
///   UpdateConfig(
///     remoteConfigSource: FirebaseRemoteConfigSource(
///       remoteConfig: remoteConfig,
///     ),
///   ),
/// );
/// ```
///
/// This class intentionally uses `dynamic` for [remoteConfig] so that
/// `update_checker_plus` does **not** have a compile-time dependency on the
/// `firebase_remote_config` package.
class FirebaseRemoteConfigSource extends RemoteConfigSource {
  /// The initialised `FirebaseRemoteConfig` instance from the
  /// `firebase_remote_config` package.
  ///
  /// Typed as `dynamic` to avoid a hard package dependency.
  final dynamic remoteConfig;

  /// The Remote Config parameter key that holds the JSON string.
  /// Defaults to `'update_checker_plus'`.
  final String configKey;

  const FirebaseRemoteConfigSource({
    required this.remoteConfig,
    this.configKey = 'update_checker_plus',
  });

  @override
  Future<RemoteConfigSchema> fetch() async {
    try {
      UpdateLogger.d(
          'FirebaseRemoteConfigSource: fetchAndActivate (key="$configKey")');

      // Fetch and activate the latest Remote Config values.
      // ignore: avoid_dynamic_calls
      await remoteConfig.fetchAndActivate();

      // ignore: avoid_dynamic_calls
      final rawValue = remoteConfig.getString(configKey) as String;

      if (rawValue.isEmpty) {
        throw FirebaseRemoteConfigException(
          'Remote Config key "$configKey" is empty or not set. '
          'Make sure you have published a value in the Firebase console.',
        );
      }

      final json = jsonDecode(rawValue) as Map<String, dynamic>;
      UpdateLogger.d('FirebaseRemoteConfigSource: fetch successful');
      return RemoteConfigSchema.fromJson(json);
    } on FirebaseRemoteConfigException {
      rethrow;
    } catch (e) {
      UpdateLogger.e('FirebaseRemoteConfigSource: error — $e');
      throw FirebaseRemoteConfigException('Unexpected error: $e');
    }
  }

  @override
  Future<RemoteConfigSchema?> fetchCached() async {
    // Returns the last activated value without a network round-trip.
    try {
      // ignore: avoid_dynamic_calls
      final rawValue = remoteConfig.getString(configKey) as String;
      if (rawValue.isEmpty) return null;
      final json = jsonDecode(rawValue) as Map<String, dynamic>;
      UpdateLogger.d('FirebaseRemoteConfigSource: returning cached value');
      return RemoteConfigSchema.fromJson(json);
    } catch (_) {
      return null;
    }
  }
}

/// Thrown when [FirebaseRemoteConfigSource] encounters an error.
class FirebaseRemoteConfigException implements Exception {
  final String message;

  const FirebaseRemoteConfigException(this.message);

  @override
  String toString() => 'FirebaseRemoteConfigException: $message';
}
