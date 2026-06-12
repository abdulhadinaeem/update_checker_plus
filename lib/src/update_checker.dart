import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config/remote_config_source.dart';
import 'models/remote_config_schema.dart';
import 'models/update_config.dart';
import 'models/update_info.dart';
import 'models/update_result.dart';
import 'models/update_status.dart';
import 'models/update_type.dart';
import 'services/store_version_service.dart';
import 'ui/update_bottom_sheet.dart';
import 'ui/update_dialog.dart';
import 'utils/logger.dart';
import 'utils/persistence.dart';
import 'utils/version_utils.dart';

/// The main entry point for update_checker_plus.
///
/// ## Minimal usage
/// ```dart
/// await UpdateChecker.check(context: context);
/// ```
///
/// ## With config
/// ```dart
/// await UpdateChecker.check(
///   context: context,
///   config: UpdateConfig(
///     remoteConfigSource: HttpRemoteConfigSource(
///       url: 'https://myapi.com/update-config.json',
///     ),
///     onUpdateAvailable: (info) async {
///       print('Update to ${info.latestVersion} available!');
///       return true; // show default UI
///     },
///   ),
/// );
/// ```
class UpdateChecker {
  UpdateChecker._();

  // ---------------------------------------------------------------------------
  // Global default config
  // ---------------------------------------------------------------------------

  static UpdateConfig _defaultConfig = const UpdateConfig();

  /// Sets a global default [UpdateConfig] that is used when no config is
  /// passed to [check].
  ///
  /// Call this once in `main()`:
  /// ```dart
  /// UpdateChecker.configure(
  ///   UpdateConfig(
  ///     androidPackageName: 'com.example.app',
  ///     iosAppId: '123456789',
  ///     debugMode: true,
  ///   ),
  /// );
  /// ```
  static void configure(UpdateConfig config) {
    _defaultConfig = config;
    UpdateLogger.enabled = config.debugMode;
    UpdateLogger.d('UpdateChecker configured globally');
  }

  // ---------------------------------------------------------------------------
  // Primary API
  // ---------------------------------------------------------------------------

  /// Checks for an update and — when one is found — shows the appropriate UI.
  ///
  /// Returns an [UpdateResult] describing what happened.
  ///
  /// Parameters:
  /// - [context]: Required. Used to show dialogs / sheets.
  /// - [config]: Optional override; falls back to the global config set via
  ///   [configure], or the package defaults.
  static Future<UpdateResult> check({
    required BuildContext context,
    UpdateConfig? config,
  }) async {
    final cfg = config ?? _defaultConfig;

    // Apply debug mode.
    if (cfg.debugMode) UpdateLogger.enabled = true;
    UpdateLogger.d('check() called');

    // Short-circuit if disabled.
    if (cfg.disabled) {
      UpdateLogger.d('UpdateChecker is disabled — skipping');
      return const UpdateResult.upToDate();
    }

    // Throttle: skip if checked recently.
    if (!(await UpdatePersistence.shouldCheck(cfg.checkInterval))) {
      UpdateLogger.d('check interval not elapsed — skipping');
      return const UpdateResult.skipped();
    }

    try {
      // Check connectivity.
      final isOnline = await _isOnline();
      UpdateLogger.d('Online: $isOnline');

      // Fetch update info (remote config or store scraping).
      UpdateInfo? info;

      if (isOnline) {
        info = await _fetchUpdateInfo(cfg);
        // Always record the check time so the interval throttle works even
        // when the app is up to date and info == null.
        await UpdatePersistence.saveLastCheckTime();
      } else {
        // Try to use cached schema if offline.
        if (cfg.remoteConfigSource != null) {
          final cached =
              await cfg.remoteConfigSource!.fetchCached();
          if (cached != null) {
            final packageInfo = await PackageInfo.fromPlatform();
            info = _buildUpdateInfo(
              schema: cached,
              currentVersion: packageInfo.version,
            );
            UpdateLogger.d('Using cached config (offline)');
          }
        }
        if (info == null) {
          UpdateLogger.w('Offline and no cache available');
          return const UpdateResult.offline();
        }
      }

      if (info == null) {
        UpdateLogger.d('No update info resolved');
        return const UpdateResult.upToDate();
      }

      UpdateLogger.d('Resolved UpdateInfo: $info');

      // Handle maintenance mode.
      if (info.isMaintenanceMode) {
        cfg.onMaintenanceMode?.call();
        cfg.onAnalyticsEvent?.call('update_checker_maintenance', null);

        if (context.mounted) {
          await _showUI(context: context, info: info, cfg: cfg);
        }
        return UpdateResult(
          status: UpdateStatus.maintenanceMode,
          updateInfo: info,
        );
      }

      // No update needed.
      if (info.updateType == UpdateType.none) {
        UpdateLogger.d('App is up to date');
        return const UpdateResult.upToDate();
      }

      // Check if the user has skipped this version.
      if (cfg.allowSkipVersion && !info.isForceUpdate) {
        final skipped =
            await UpdatePersistence.isVersionSkipped(info.latestVersion);
        if (skipped) {
          UpdateLogger.d('Version ${info.latestVersion} was skipped by user');
          return const UpdateResult.skipped();
        }
      }

      // Staged rollout gate.
      // Use a hash of the app's package name as a stable per-device seed so
      // the decision doesn't change between app restarts.
      if (info.rolloutPercentage < 100) {
        final packageInfo = await PackageInfo.fromPlatform();
        final seed = packageInfo.packageName.hashCode.abs() % 100;
        if (!VersionUtils.isInRollout(
          rolloutPercentage: info.rolloutPercentage,
          deviceSeed: seed,
        )) {
          UpdateLogger.d(
              'Device outside rollout ${info.rolloutPercentage}% — skipping');
          return const UpdateResult.upToDate();
        }
      }

      // Fire callback — allow caller to suppress default UI.
      bool showDefaultUi = true;
      if (cfg.onUpdateAvailable != null) {
        showDefaultUi = await cfg.onUpdateAvailable!(info);
      }

      cfg.onAnalyticsEvent?.call('update_checker_update_available', {
        'current_version': info.currentVersion,
        'latest_version': info.latestVersion,
        'update_type': info.updateType.name,
      });

      // Show UI.
      if (showDefaultUi && context.mounted) {
        final accepted = await _showUI(context: context, info: info, cfg: cfg);

        if (accepted == true) {
          cfg.onUpdateAccepted?.call(info);
          cfg.onAnalyticsEvent?.call('update_checker_update_accepted', {
            'version': info.latestVersion,
          });
          await _launchStore(info.storeUrl);
        } else {
          cfg.onUpdateIgnored?.call(info);
          cfg.onAnalyticsEvent?.call('update_checker_update_ignored', {
            'version': info.latestVersion,
          });
        }
      }

      return UpdateResult(
        status: info.isForceUpdate
            ? UpdateStatus.forceUpdateRequired
            : UpdateStatus.softUpdateAvailable,
        updateInfo: info,
      );
    } catch (e, st) {
      UpdateLogger.e('check() error', e, st);
      cfg.onError?.call(e, st);
      cfg.onAnalyticsEvent?.call('update_checker_error', {'error': '$e'});
      return UpdateResult.error(e, st);
    }
  }

  // ---------------------------------------------------------------------------
  // Silent check (no UI)
  // ---------------------------------------------------------------------------

  /// Performs an update check without showing any UI.
  ///
  /// Useful for background checks, analytics, or when you want to display
  /// a custom UI based on the result.
  ///
  /// ```dart
  /// final result = await UpdateChecker.checkSilently(config: myConfig);
  /// if (result.status == UpdateStatus.forceUpdateRequired) {
  ///   // Handle in your own way
  /// }
  /// ```
  static Future<UpdateResult> checkSilently({
    UpdateConfig? config,
  }) async {
    final cfg = config ?? _defaultConfig;
    if (cfg.debugMode) UpdateLogger.enabled = true;

    if (cfg.disabled) return const UpdateResult.upToDate();

    try {
      final isOnline = await _isOnline();
      if (!isOnline) return const UpdateResult.offline();

      final info = await _fetchUpdateInfo(cfg);
      if (info == null) {
        await UpdatePersistence.saveLastCheckTime();
        return const UpdateResult.upToDate();
      }

      await UpdatePersistence.saveLastCheckTime();

      if (info.isMaintenanceMode) {
        return UpdateResult(
          status: UpdateStatus.maintenanceMode,
          updateInfo: info,
        );
      }

      if (info.updateType == UpdateType.none) {
        return const UpdateResult.upToDate();
      }

      return UpdateResult(
        status: info.isForceUpdate
            ? UpdateStatus.forceUpdateRequired
            : UpdateStatus.softUpdateAvailable,
        updateInfo: info,
      );
    } catch (e, st) {
      cfg.onError?.call(e, st);
      return UpdateResult.error(e, st);
    }
  }

  // ---------------------------------------------------------------------------
  // Utility
  // ---------------------------------------------------------------------------

  /// Manually opens the app store page.
  ///
  /// Use this when you handle the UI yourself and want to launch the store.
  static Future<void> launchStore(String storeUrl) => _launchStore(storeUrl);

  /// Clears the persisted "skipped version" so the next [check] will
  /// offer to update even if the user previously tapped "Don't ask again".
  static Future<void> clearSkippedVersion() =>
      UpdatePersistence.clearSkippedVersion();

  /// Returns the version the user most recently skipped, or `null`.
  static Future<String?> getSkippedVersion() =>
      UpdatePersistence.getSkippedVersion();

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  static Future<bool> _isOnline() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (_) {
      return true; // Assume online if the check fails.
    }
  }

  /// Fetches [UpdateInfo] from either the remote config source or the store.
  static Future<UpdateInfo?> _fetchUpdateInfo(UpdateConfig cfg) async {
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;
    UpdateLogger.d('Current app version: $currentVersion');

    if (cfg.remoteConfigSource != null) {
      return _fetchFromRemoteConfig(
        source: cfg.remoteConfigSource!,
        currentVersion: currentVersion,
      );
    }

    // Fallback: scrape store pages.
    return _fetchFromStore(cfg: cfg, currentVersion: currentVersion);
  }

  static Future<UpdateInfo?> _fetchFromRemoteConfig({
    required RemoteConfigSource source,
    required String currentVersion,
  }) async {
    UpdateLogger.d('Fetching from remote config source');
    final schema = await source.fetch();
    return _buildUpdateInfo(schema: schema, currentVersion: currentVersion);
  }

  static UpdateInfo? _buildUpdateInfo({
    required RemoteConfigSchema schema,
    required String currentVersion,
  }) {
    // Maintenance mode has highest priority.
    if (schema.maintenance?.enabled == true) {
      return UpdateInfo(
        latestVersion: currentVersion,
        currentVersion: currentVersion,
        updateType: UpdateType.maintenance,
        canDismiss: false,
        title: schema.title,
        message: schema.maintenance?.message ?? schema.message,
        maintenanceMessage: schema.maintenance?.message,
      );
    }

    PlatformUpdateConfig? platformCfg;

    try {
      if (Platform.isAndroid) {
        platformCfg = schema.android;
      } else if (Platform.isIOS || Platform.isMacOS) {
        platformCfg = schema.ios;
      } else {
        // Web / desktop: try Android config as a default.
        platformCfg = schema.android ?? schema.ios;
      }
    } catch (_) {
      // Platform detection failed (e.g. on web dart:io is unavailable).
      platformCfg = schema.android ?? schema.ios;
    }

    if (platformCfg == null || !platformCfg.enabled) {
      UpdateLogger.d('No applicable platform config found');
      return null;
    }

    final updateType = platformCfg.resolveUpdateType(currentVersion);

    if (updateType == UpdateType.none) {
      UpdateLogger.d('App is up to date per remote config');
      return null;
    }

    return UpdateInfo(
      latestVersion: platformCfg.latestVersion,
      currentVersion: currentVersion,
      updateType: updateType,
      minRequiredVersion: platformCfg.minRequiredVersion,
      releaseNotes: platformCfg.releaseNotes,
      storeUrl: platformCfg.storeUrl,
      rolloutPercentage: platformCfg.rolloutPercentage,
      canDismiss: updateType != UpdateType.force,
      title: schema.title,
      message: schema.message,
    );
  }

  static Future<UpdateInfo?> _fetchFromStore({
    required UpdateConfig cfg,
    required String currentVersion,
  }) async {
    const service = StoreVersionService();
    final result = await service.fetchLatestVersion(
      androidPackageName: cfg.androidPackageName,
      iosAppId: cfg.iosAppId,
    );

    final isNewer = VersionUtils.isBelow(currentVersion, result.version);
    if (!isNewer) return null;

    return UpdateInfo(
      latestVersion: result.version,
      currentVersion: currentVersion,
      updateType: UpdateType.soft,
      storeUrl: result.storeUrl,
    );
  }

  static Future<bool?> _showUI({
    required BuildContext context,
    required UpdateInfo info,
    required UpdateConfig cfg,
  }) async {
    // Use custom builder if provided.
    if (cfg.customUiBuilder != null) {
      bool? result;
      await showDialog<void>(
        context: context,
        barrierDismissible: info.canDismiss && !info.isForceUpdate,
        builder: (ctx) => cfg.customUiBuilder!.build(
          ctx,
          info,
          () {
            result = true;
            Navigator.of(ctx).pop();
          },
          (skippedVersion) {
            result = false;
            if (skippedVersion != null && cfg.allowSkipVersion) {
              UpdatePersistence.saveSkippedVersion(skippedVersion);
            }
            Navigator.of(ctx).pop();
          },
        ),
      );
      return result;
    }

    final strings = const UpdateStrings().merge(cfg.strings);

    bool? accepted;

    void handleSkip(String version) {
      UpdatePersistence.saveSkippedVersion(version);
    }

    if (cfg.displayStyle == UpdateDisplayStyle.bottomSheet) {
      accepted = await showUpdateBottomSheet(
        context: context,
        info: info,
        strings: strings,
        theme: cfg.theme,
        allowSkipVersion: cfg.allowSkipVersion,
        onSkipVersion: handleSkip,
      );
    } else {
      accepted = await showUpdateDialog(
        context: context,
        info: info,
        strings: strings,
        theme: cfg.theme,
        allowSkipVersion: cfg.allowSkipVersion,
        onSkipVersion: handleSkip,
      );
    }

    return accepted;
  }

  static Future<void> _launchStore(String? url) async {
    if (url == null) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      UpdateLogger.w('Could not launch store URL: $url');
    }
  }
}
