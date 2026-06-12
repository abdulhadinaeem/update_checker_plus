import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/remote_config_schema.dart';
import '../utils/logger.dart';
import 'remote_config_source.dart';

/// Fetches update config from an Appwrite document or Function.
///
/// ## Option A — Appwrite Database Document
/// Create a database, collection, and a document with an attribute (default
/// name `config`) containing the [RemoteConfigSchema] as a JSON string or
/// object.
///
/// ```dart
/// UpdateConfig(
///   remoteConfigSource: AppwriteRemoteConfigSource.database(
///     endpoint: 'https://cloud.appwrite.io/v1',
///     projectId: 'your-project-id',
///     databaseId: 'your-database-id',
///     collectionId: 'app_config',
///     documentId: 'update_checker_plus',
///   ),
/// )
/// ```
///
/// ## Option B — Appwrite Function
/// The function must return a JSON body matching [RemoteConfigSchema].
///
/// ```dart
/// UpdateConfig(
///   remoteConfigSource: AppwriteRemoteConfigSource.function(
///     endpoint: 'https://cloud.appwrite.io/v1',
///     projectId: 'your-project-id',
///     functionId: 'get-update-config',
///   ),
/// )
/// ```
class AppwriteRemoteConfigSource extends RemoteConfigSource {
  final String _url;
  final Map<String, String> _headers;
  final String? _configAttribute;

  /// `true` when this source hits a Function execution endpoint (POST),
  /// `false` when hitting a database document endpoint (GET).
  final bool _isFunction;

  final Duration timeout;

  static const _cacheKey = 'ucp_appwrite_remote_config_cache';

  AppwriteRemoteConfigSource._({
    required String url,
    required Map<String, String> headers,
    String? configAttribute,
    required bool isFunction,
    this.timeout = const Duration(seconds: 10),
  })  : _url = url,
        _headers = headers,
        _configAttribute = configAttribute,
        _isFunction = isFunction;

  /// Reads from an Appwrite Database document via the REST API (HTTP GET).
  factory AppwriteRemoteConfigSource.database({
    required String endpoint,
    required String projectId,
    required String databaseId,
    required String collectionId,
    required String documentId,
    /// The document attribute that holds the JSON config.
    String configAttribute = 'config',
    String? apiKey,
    Duration timeout = const Duration(seconds: 10),
  }) {
    final base = _trimTrailingSlash(endpoint);
    final url =
        '$base/databases/$databaseId/collections/$collectionId/documents/$documentId';

    return AppwriteRemoteConfigSource._(
      url: url,
      headers: {
        'X-Appwrite-Project': projectId,
        if (apiKey != null) 'X-Appwrite-Key': apiKey,
        'Content-Type': 'application/json',
      },
      configAttribute: configAttribute,
      isFunction: false,
      timeout: timeout,
    );
  }

  /// Triggers an Appwrite Function execution via the REST API (HTTP POST)
  /// and parses its JSON response body as [RemoteConfigSchema].
  factory AppwriteRemoteConfigSource.function({
    required String endpoint,
    required String projectId,
    required String functionId,
    String? apiKey,
    Duration timeout = const Duration(seconds: 10),
  }) {
    final base = _trimTrailingSlash(endpoint);
    // POST to /functions/{id}/executions triggers a synchronous execution
    // and returns the response body directly.
    final url = '$base/functions/$functionId/executions';

    return AppwriteRemoteConfigSource._(
      url: url,
      headers: {
        'X-Appwrite-Project': projectId,
        if (apiKey != null) 'X-Appwrite-Key': apiKey,
        'Content-Type': 'application/json',
      },
      isFunction: true,
      timeout: timeout,
    );
  }

  @override
  Future<RemoteConfigSchema> fetch() async {
    UpdateLogger.d(
        'AppwriteRemoteConfigSource: ${_isFunction ? 'POST' : 'GET'} $_url');

    final client = http.Client();
    try {
      // Database documents use GET; Function executions use POST.
      final response = _isFunction
          ? await client
              .post(Uri.parse(_url), headers: _headers)
              .timeout(timeout)
          : await client
              .get(Uri.parse(_url), headers: _headers)
              .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AppwriteRemoteConfigException(
            'HTTP ${response.statusCode}: ${response.reasonPhrase}');
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      Map<String, dynamic> json;

      if (_configAttribute != null && body.containsKey(_configAttribute)) {
        final raw = body[_configAttribute];
        json = raw is String
            ? jsonDecode(raw) as Map<String, dynamic>
            : raw as Map<String, dynamic>;
      } else {
        // For function responses or documents structured as the config itself.
        json = body;
      }

      await _cacheResponse(jsonEncode(json));
      UpdateLogger.d('AppwriteRemoteConfigSource: fetch successful');
      return RemoteConfigSchema.fromJson(json);
    } finally {
      client.close();
    }
  }

  @override
  Future<RemoteConfigSchema?> fetchCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_cacheKey);
      if (cached == null) return null;
      return RemoteConfigSchema.fromJson(
          jsonDecode(cached) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> _cacheResponse(String body) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, body);
    } catch (_) {}
  }

  static String _trimTrailingSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}

/// Thrown when [AppwriteRemoteConfigSource] encounters an error.
class AppwriteRemoteConfigException implements Exception {
  final String message;

  const AppwriteRemoteConfigException(this.message);

  @override
  String toString() => 'AppwriteRemoteConfigException: $message';
}
