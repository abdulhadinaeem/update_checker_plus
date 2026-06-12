import '../config/remote_config_source.dart';
import '../ui/update_theme.dart';
import '../ui/update_ui_builder.dart';
import 'update_info.dart';

/// Display style for the update prompt.
enum UpdateDisplayStyle {
  /// A modal dialog (default).
  dialog,

  /// A bottom sheet.
  bottomSheet,
}

/// Complete configuration for [UpdateChecker].
///
/// Most fields have sensible defaults — you only need to override
/// what you actually want to customise.
class UpdateConfig {
  // ---------------------------------------------------------------------------
  // Remote config source
  // ---------------------------------------------------------------------------

  /// Where to fetch update/maintenance info from.
  ///
  /// Use one of:
  /// - [HttpRemoteConfigSource]
  /// - [FirebaseRemoteConfigSource]
  /// - [SupabaseRemoteConfigSource]
  /// - [AppwriteRemoteConfigSource]
  /// - A custom implementation of [RemoteConfigSource]
  ///
  /// When `null`, the package falls back to scraping the public store pages.
  final RemoteConfigSource? remoteConfigSource;

  // ---------------------------------------------------------------------------
  // Store scraping fallback
  // ---------------------------------------------------------------------------

  /// Your app's Android package name (e.g. `com.example.myapp`).
  /// Required for Play Store scraping when no remote config is provided.
  final String? androidPackageName;

  /// Your app's iOS App Store ID (numeric, e.g. `"123456789"`).
  /// Required for App Store scraping when no remote config is provided.
  final String? iosAppId;

  // ---------------------------------------------------------------------------
  // Behaviour
  // ---------------------------------------------------------------------------

  /// How often to check for updates. Defaults to once per day.
  ///
  /// Set to [Duration.zero] to always check.
  final Duration checkInterval;

  /// When `true`, the update check is skipped entirely.
  final bool disabled;

  /// When `true`, debug logs are printed to the console.
  final bool debugMode;

  /// When `true`, allows users to tap "Later" on a soft update and then
  /// choose "Don't ask again for this version". The choice is persisted
  /// across sessions.
  final bool allowSkipVersion;

  /// The display style: dialog (default) or bottom sheet.
  final UpdateDisplayStyle displayStyle;

  // ---------------------------------------------------------------------------
  // Callbacks
  // ---------------------------------------------------------------------------

  /// Called when an update is detected, before any UI is shown.
  /// Return `false` to suppress the default UI and handle it yourself.
  final Future<bool> Function(UpdateInfo info)? onUpdateAvailable;

  /// Called when the user taps "Later" / dismisses a soft-update prompt.
  final void Function(UpdateInfo info)? onUpdateIgnored;

  /// Called when the user taps "Update" and is redirected to the store.
  final void Function(UpdateInfo info)? onUpdateAccepted;

  /// Called when the app enters maintenance mode.
  final void Function()? onMaintenanceMode;

  /// Called when an error occurs during the update check.
  final void Function(Object error, StackTrace? stackTrace)? onError;

  // ---------------------------------------------------------------------------
  // Analytics
  // ---------------------------------------------------------------------------

  /// Generic analytics hook. Called for every significant event with an
  /// event name and optional properties map.
  ///
  /// Example:
  /// ```dart
  /// onAnalyticsEvent: (event, props) =>
  ///   FirebaseAnalytics.instance.logEvent(name: event, parameters: props),
  /// ```
  final void Function(String event, Map<String, dynamic>? properties)?
      onAnalyticsEvent;

  // ---------------------------------------------------------------------------
  // UI Customisation
  // ---------------------------------------------------------------------------

  /// Custom theme for dialogs and sheets.
  final UpdateTheme? theme;

  /// Provide a fully custom UI builder to replace the default dialog/sheet.
  ///
  /// When set, [displayStyle] and [theme] are ignored.
  final UpdateUiBuilder? customUiBuilder;

  // ---------------------------------------------------------------------------
  // Strings / i18n
  // ---------------------------------------------------------------------------

  /// Override any of the default strings.
  final UpdateStrings? strings;

  const UpdateConfig({
    this.remoteConfigSource,
    this.androidPackageName,
    this.iosAppId,
    this.checkInterval = const Duration(hours: 24),
    this.disabled = false,
    this.debugMode = false,
    this.allowSkipVersion = true,
    this.displayStyle = UpdateDisplayStyle.dialog,
    this.onUpdateAvailable,
    this.onUpdateIgnored,
    this.onUpdateAccepted,
    this.onMaintenanceMode,
    this.onError,
    this.onAnalyticsEvent,
    this.theme,
    this.customUiBuilder,
    this.strings,
  });

  /// Creates a copy with the given fields replaced.
  UpdateConfig copyWith({
    RemoteConfigSource? remoteConfigSource,
    String? androidPackageName,
    String? iosAppId,
    Duration? checkInterval,
    bool? disabled,
    bool? debugMode,
    bool? allowSkipVersion,
    UpdateDisplayStyle? displayStyle,
    Future<bool> Function(UpdateInfo)? onUpdateAvailable,
    void Function(UpdateInfo)? onUpdateIgnored,
    void Function(UpdateInfo)? onUpdateAccepted,
    void Function()? onMaintenanceMode,
    void Function(Object, StackTrace?)? onError,
    void Function(String, Map<String, dynamic>?)? onAnalyticsEvent,
    UpdateTheme? theme,
    UpdateUiBuilder? customUiBuilder,
    UpdateStrings? strings,
  }) {
    return UpdateConfig(
      remoteConfigSource: remoteConfigSource ?? this.remoteConfigSource,
      androidPackageName: androidPackageName ?? this.androidPackageName,
      iosAppId: iosAppId ?? this.iosAppId,
      checkInterval: checkInterval ?? this.checkInterval,
      disabled: disabled ?? this.disabled,
      debugMode: debugMode ?? this.debugMode,
      allowSkipVersion: allowSkipVersion ?? this.allowSkipVersion,
      displayStyle: displayStyle ?? this.displayStyle,
      onUpdateAvailable: onUpdateAvailable ?? this.onUpdateAvailable,
      onUpdateIgnored: onUpdateIgnored ?? this.onUpdateIgnored,
      onUpdateAccepted: onUpdateAccepted ?? this.onUpdateAccepted,
      onMaintenanceMode: onMaintenanceMode ?? this.onMaintenanceMode,
      onError: onError ?? this.onError,
      onAnalyticsEvent: onAnalyticsEvent ?? this.onAnalyticsEvent,
      theme: theme ?? this.theme,
      customUiBuilder: customUiBuilder ?? this.customUiBuilder,
      strings: strings ?? this.strings,
    );
  }
}

/// Localisation strings used inside update dialogs.
///
/// Override any field to customise text or translate to another language.
class UpdateStrings {
  final String softUpdateTitle;
  final String softUpdateMessage;
  final String forceUpdateTitle;
  final String forceUpdateMessage;
  final String maintenanceTitle;
  final String maintenanceMessage;
  final String updateNowButton;
  final String laterButton;
  final String skipVersionButton;
  final String whatsNewLabel;

  const UpdateStrings({
    this.softUpdateTitle = 'Update Available',
    this.softUpdateMessage =
        'A new version of the app is available. Update now for the latest features and fixes.',
    this.forceUpdateTitle = 'Update Required',
    this.forceUpdateMessage =
        'This version is no longer supported. Please update to continue using the app.',
    this.maintenanceTitle = 'Under Maintenance',
    this.maintenanceMessage =
        'The app is currently under maintenance. Please check back later.',
    this.updateNowButton = 'Update Now',
    this.laterButton = 'Later',
    this.skipVersionButton = "Don't ask again",
    this.whatsNewLabel = "What's New",
  });

  /// Merges this with [other], with [other] taking precedence.
  UpdateStrings merge(UpdateStrings? other) {
    if (other == null) return this;
    return UpdateStrings(
      softUpdateTitle: other.softUpdateTitle,
      softUpdateMessage: other.softUpdateMessage,
      forceUpdateTitle: other.forceUpdateTitle,
      forceUpdateMessage: other.forceUpdateMessage,
      maintenanceTitle: other.maintenanceTitle,
      maintenanceMessage: other.maintenanceMessage,
      updateNowButton: other.updateNowButton,
      laterButton: other.laterButton,
      skipVersionButton: other.skipVersionButton,
      whatsNewLabel: other.whatsNewLabel,
    );
  }
}
