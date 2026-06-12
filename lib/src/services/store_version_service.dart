import 'dart:io';

import 'package:http/http.dart' as http;

import '../utils/logger.dart';

/// Result from a store version lookup.
class StoreVersionResult {
  /// The version string found on the store page.
  final String version;

  /// The direct store URL for this app.
  final String storeUrl;

  const StoreVersionResult({
    required this.version,
    required this.storeUrl,
  });
}

/// Fetches the latest app version from the Play Store or App Store
/// public pages.
///
/// This is the fallback when no [RemoteConfigSource] is configured.
class StoreVersionService {
  /// Optional custom HTTP client (useful for testing).
  final http.Client? httpClient;

  /// Request timeout.
  final Duration timeout;

  const StoreVersionService({
    this.httpClient,
    this.timeout = const Duration(seconds: 10),
  });

  /// Fetches the latest version for the current platform.
  ///
  /// - Android: scrapes the Play Store page.
  /// - iOS: queries the iTunes Lookup API.
  ///
  /// Throws [StoreVersionException] on failure.
  Future<StoreVersionResult> fetchLatestVersion({
    String? androidPackageName,
    String? iosAppId,
  }) async {
    if (Platform.isAndroid) {
      if (androidPackageName == null) {
        throw const StoreVersionException(
          'androidPackageName is required for Play Store version checks.',
        );
      }
      return _fetchPlayStore(androidPackageName);
    } else if (Platform.isIOS || Platform.isMacOS) {
      if (iosAppId == null) {
        throw const StoreVersionException(
          'iosAppId is required for App Store version checks.',
        );
      }
      return _fetchAppStore(iosAppId);
    } else {
      throw StoreVersionException(
        'Automatic store version check is not supported on '
        '${Platform.operatingSystem}. Use a RemoteConfigSource instead.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Play Store
  // ---------------------------------------------------------------------------

  Future<StoreVersionResult> _fetchPlayStore(String packageName) async {
    final storeUrl =
        'https://play.google.com/store/apps/details?id=$packageName&hl=en';
    UpdateLogger.d('StoreVersionService: fetching Play Store — $storeUrl');

    final client = httpClient ?? http.Client();
    try {
      final response = await client
          .get(
            Uri.parse(storeUrl),
            headers: {
              'User-Agent':
                  'Mozilla/5.0 (Linux; Android 10; Pixel 3) '
                  'AppleWebKit/537.36 (KHTML, like Gecko) '
                  'Chrome/120.0.0.0 Mobile Safari/537.36',
            },
          )
          .timeout(timeout);

      if (response.statusCode != 200) {
        throw StoreVersionException(
          'Play Store returned HTTP ${response.statusCode}.',
        );
      }

      final version = _parsePlayStoreVersion(response.body);
      if (version == null) {
        throw const StoreVersionException(
          'Could not parse version from Play Store page.',
        );
      }

      UpdateLogger.d('StoreVersionService: Play Store version = $version');
      return StoreVersionResult(version: version, storeUrl: storeUrl);
    } finally {
      if (httpClient == null) client.close();
    }
  }

  String? _parsePlayStoreVersion(String html) {
    // The Play Store page encodes the version in structured data.
    // We try multiple patterns as the markup changes periodically.
    final patterns = [
      RegExp(r'\[\[\["(\d+\.\d+(?:\.\d+)*)"\]'),
      RegExp(r'"softwareVersion":"([\d.]+)"'),
      RegExp(r'Current Version.*?>([\d.]+)<'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(html);
      if (match != null) return match.group(1);
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // App Store (iTunes Lookup API)
  // ---------------------------------------------------------------------------

  Future<StoreVersionResult> _fetchAppStore(String appId) async {
    final lookupUrl = 'https://itunes.apple.com/lookup?id=$appId&country=us';
    UpdateLogger.d('StoreVersionService: fetching App Store — $lookupUrl');

    final client = httpClient ?? http.Client();
    try {
      final response = await client
          .get(Uri.parse(lookupUrl))
          .timeout(timeout);

      if (response.statusCode != 200) {
        throw StoreVersionException(
          'App Store lookup returned HTTP ${response.statusCode}.',
        );
      }

      // Basic JSON parsing without dart:convert dependency duplication.
      final body = response.body;
      final versionMatch =
          RegExp(r'"version"\s*:\s*"([\d.]+)"').firstMatch(body);
      final urlMatch = RegExp(r'"trackViewUrl"\s*:\s*"([^"]+)"').firstMatch(body);

      if (versionMatch == null) {
        throw const StoreVersionException(
          'Could not parse version from App Store lookup response.',
        );
      }

      final version = versionMatch.group(1)!;
      final storeUrl = urlMatch?.group(1) ??
          'https://apps.apple.com/app/id$appId';

      UpdateLogger.d('StoreVersionService: App Store version = $version');
      return StoreVersionResult(version: version, storeUrl: storeUrl);
    } finally {
      if (httpClient == null) client.close();
    }
  }
}

/// Thrown when the store version service cannot retrieve a version.
class StoreVersionException implements Exception {
  final String message;

  const StoreVersionException(this.message);

  @override
  String toString() => 'StoreVersionException: $message';
}
