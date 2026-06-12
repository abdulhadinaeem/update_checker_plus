/// Defines how urgently the user should update.
enum UpdateType {
  /// No update is available.
  none,

  /// An update is available but optional — the user can dismiss the dialog.
  soft,

  /// An update is required — the dialog cannot be dismissed until the app
  /// is updated.
  force,

  /// The app is in maintenance mode and cannot be used until further notice.
  maintenance,
}
