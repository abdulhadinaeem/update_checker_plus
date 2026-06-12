import 'update_type.dart';

/// Holds all information about the available update, including version
/// details, release notes, and store URLs.
class UpdateInfo {
  /// The latest available version string (e.g. "2.5.0").
  final String latestVersion;

  /// The current installed version string (e.g. "2.3.1").
  final String currentVersion;

  /// The minimum supported version. If [currentVersion] is below this,
  /// a force update is triggered.
  final String? minRequiredVersion;

  /// How urgently the update should be applied.
  final UpdateType updateType;

  /// Human-readable release notes / changelog.
  final String? releaseNotes;

  /// The App Store / Play Store URL for this app.
  final String? storeUrl;

  /// Optional custom title to display in the update dialog.
  final String? title;

  /// Optional custom message to display in the update dialog.
  final String? message;

  /// Optional maintenance-mode message.
  final String? maintenanceMessage;

  /// When true, the "Later" / dismiss button is hidden even for soft updates.
  final bool canDismiss;

  /// The rollout percentage (0–100). Use this for staged rollouts.
  /// If the current device is outside the rollout percentage, treat
  /// the update as [UpdateType.none].
  final int rolloutPercentage;

  const UpdateInfo({
    required this.latestVersion,
    required this.currentVersion,
    required this.updateType,
    this.minRequiredVersion,
    this.releaseNotes,
    this.storeUrl,
    this.title,
    this.message,
    this.maintenanceMessage,
    this.canDismiss = true,
    this.rolloutPercentage = 100,
  });

  /// Returns `true` if an update of any kind is available.
  bool get hasUpdate => updateType != UpdateType.none;

  /// Returns `true` if this is a mandatory update.
  bool get isForceUpdate => updateType == UpdateType.force;

  /// Returns `true` if the app is in maintenance mode.
  bool get isMaintenanceMode => updateType == UpdateType.maintenance;

  @override
  String toString() => 'UpdateInfo('
      'current: $currentVersion, '
      'latest: $latestVersion, '
      'type: $updateType'
      ')';
}
