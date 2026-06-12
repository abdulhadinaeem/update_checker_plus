/// The outcome of an [UpdateChecker.check] call.
enum UpdateStatus {
  /// No update is available; the current version is up to date.
  upToDate,

  /// A soft (optional) update is available.
  softUpdateAvailable,

  /// A force update is required before continuing.
  forceUpdateRequired,

  /// The app is in maintenance / downtime mode.
  maintenanceMode,

  /// The check was skipped because the user previously chose
  /// "Don't ask again for this version".
  skipped,

  /// An error occurred during the check (network error, parse failure, etc.).
  /// The package fails silently by default; errors surface via callbacks.
  error,

  /// The check was not performed because the device is offline and
  /// no cached data was available.
  offline,
}
