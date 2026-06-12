import 'update_type.dart';

/// The canonical JSON schema consumed by [UpdateChecker] from any
/// remote config source (Firebase, Supabase, HTTP endpoint, etc.).
///
/// Example JSON:
/// ```json
/// {
///   "android": {
///     "latest_version": "2.5.0",
///     "min_required_version": "2.0.0",
///     "force_update": false,
///     "store_url": "https://play.google.com/store/apps/details?id=com.example.app",
///     "release_notes": "Bug fixes and performance improvements.",
///     "rollout_percentage": 100,
///     "enabled": true
///   },
///   "ios": {
///     "latest_version": "2.5.0",
///     "min_required_version": "2.0.0",
///     "force_update": false,
///     "store_url": "https://apps.apple.com/app/id123456789",
///     "release_notes": "Bug fixes and performance improvements.",
///     "rollout_percentage": 100,
///     "enabled": true
///   },
///   "maintenance": {
///     "enabled": false,
///     "message": "We'll be back shortly."
///   },
///   "title": "Update Available",
///   "message": "A new version is ready for you."
/// }
/// ```
class RemoteConfigSchema {
  /// Platform-specific update config for Android.
  final PlatformUpdateConfig? android;

  /// Platform-specific update config for iOS.
  final PlatformUpdateConfig? ios;

  /// Maintenance mode settings.
  final MaintenanceConfig? maintenance;

  /// Global dialog title override.
  final String? title;

  /// Global dialog message override.
  final String? message;

  const RemoteConfigSchema({
    this.android,
    this.ios,
    this.maintenance,
    this.title,
    this.message,
  });

  factory RemoteConfigSchema.fromJson(Map<String, dynamic> json) {
    return RemoteConfigSchema(
      android: json['android'] != null
          ? PlatformUpdateConfig.fromJson(
              json['android'] as Map<String, dynamic>)
          : null,
      ios: json['ios'] != null
          ? PlatformUpdateConfig.fromJson(json['ios'] as Map<String, dynamic>)
          : null,
      maintenance: json['maintenance'] != null
          ? MaintenanceConfig.fromJson(
              json['maintenance'] as Map<String, dynamic>)
          : null,
      title: json['title'] as String?,
      message: json['message'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        if (android != null) 'android': android!.toJson(),
        if (ios != null) 'ios': ios!.toJson(),
        if (maintenance != null) 'maintenance': maintenance!.toJson(),
        if (title != null) 'title': title,
        if (message != null) 'message': message,
      };
}

/// Per-platform update configuration.
class PlatformUpdateConfig {
  /// The latest published version string.
  final String latestVersion;

  /// The minimum version required to run the app. Versions below this
  /// will receive a force-update prompt.
  final String? minRequiredVersion;

  /// When `true`, overrides [minRequiredVersion] logic and always shows a
  /// force-update dialog regardless of version.
  final bool forceUpdate;

  /// The store URL to open when the user taps "Update".
  final String? storeUrl;

  /// Release notes shown inside the dialog.
  final String? releaseNotes;

  /// Staged rollout percentage (0–100). Devices outside this range see
  /// no update prompt.
  final int rolloutPercentage;

  /// When `false`, this platform config is completely ignored.
  final bool enabled;

  const PlatformUpdateConfig({
    required this.latestVersion,
    this.minRequiredVersion,
    this.forceUpdate = false,
    this.storeUrl,
    this.releaseNotes,
    this.rolloutPercentage = 100,
    this.enabled = true,
  });

  factory PlatformUpdateConfig.fromJson(Map<String, dynamic> json) {
    return PlatformUpdateConfig(
      latestVersion: json['latest_version'] as String,
      minRequiredVersion: json['min_required_version'] as String?,
      forceUpdate: json['force_update'] as bool? ?? false,
      storeUrl: json['store_url'] as String?,
      releaseNotes: json['release_notes'] as String?,
      rolloutPercentage: json['rollout_percentage'] as int? ?? 100,
      enabled: json['enabled'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'latest_version': latestVersion,
        if (minRequiredVersion != null)
          'min_required_version': minRequiredVersion,
        'force_update': forceUpdate,
        if (storeUrl != null) 'store_url': storeUrl,
        if (releaseNotes != null) 'release_notes': releaseNotes,
        'rollout_percentage': rolloutPercentage,
        'enabled': enabled,
      };

  /// Resolves the effective [UpdateType] given the [currentVersion].
  UpdateType resolveUpdateType(String currentVersion) {
    if (!enabled) return UpdateType.none;

    // Force update flag takes top priority.
    if (forceUpdate) return UpdateType.force;

    // Check minimum required version.
    if (minRequiredVersion != null) {
      if (_isVersionBelow(currentVersion, minRequiredVersion!)) {
        return UpdateType.force;
      }
    }

    // Check if latest is newer than current.
    if (_isVersionBelow(currentVersion, latestVersion)) {
      return UpdateType.soft;
    }

    return UpdateType.none;
  }

  bool _isVersionBelow(String current, String threshold) {
    try {
      final c = _parseVersion(current);
      final t = _parseVersion(threshold);
      for (var i = 0; i < 3; i++) {
        if (c[i] < t[i]) return true;
        if (c[i] > t[i]) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  List<int> _parseVersion(String version) {
    final parts = version.split('+').first.split('.').map((p) {
      return int.tryParse(p.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
    }).toList();
    while (parts.length < 3) {
      parts.add(0);
    }
    return parts;
  }
}

/// Maintenance mode configuration.
class MaintenanceConfig {
  /// Whether maintenance mode is currently active.
  final bool enabled;

  /// Message to show users while in maintenance mode.
  final String? message;

  const MaintenanceConfig({
    required this.enabled,
    this.message,
  });

  factory MaintenanceConfig.fromJson(Map<String, dynamic> json) {
    return MaintenanceConfig(
      enabled: json['enabled'] as bool? ?? false,
      message: json['message'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        if (message != null) 'message': message,
      };
}
