import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/remote_config_schema.dart';
import '../utils/logger.dart';
import 'remote_config_source.dart';

/// Fetches update config from a plain HTTP/HTTPS JSON endpoint.
///
/// ## Example
/// ```dart
/// UpdateConfig(
///   remoteConfigSource: HttpRemoteConfigSource(
///     url: 'https://myapi.com/app-config/update.json',
///   ),
/// )
/// ```
///
/// The endpoint must return a JSON body matching [RemoteConfigSchema].
class HttpRemoteConfigSource extends RemoteConfigSource {
  /// The URL of the JSON endpoint.
  final String url;

  /// Optional custom HTTP headers (e.g. for authentication).
  final Map<String, String>? headers;

  /// Request timeout. Defaults to 10 seconds.
  final Duration timeout;

  /// Optional custom [http.Client]. Useful for testing.
  final http.Client? httpClient;

  static const _cacheKey = 'ucp_http_remote_config_cache';

  const HttpRemoteConfigSource({
    required this.url,
    this.headers,
    this.timeout = const Duration(seconds: 10),
    this.httpClient,
  });

  @override
  Future<RemoteConfigSchema> fetch() async {
    final client = httpClient ?? http.Client();
    try {
      UpdateLogger.d('HttpRemoteConfigSource: fetching $url');

      final response = await client
          .get(
            Uri.parse(url),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              ...?headers,
            },
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpRemoteConfigException(
          'HTTP ${response.statusCode}: ${response.reasonPhrase}',
          statusCode: response.statusCode,
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final schema = RemoteConfigSchema.fromJson(json);

      // Cache the raw response for offline use.
      await _cacheResponse(response.body);

      UpdateLogger.d('HttpRemoteConfigSource: fetch successful');
      return schema;
    } finally {
      if (httpClient == null) client.close();
    }
  }

  @override
  Future<RemoteConfigSchema?> fetchCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_cacheKey);
      if (cached == null) return null;
      final json = jsonDecode(cached) as Map<String, dynamic>;
      UpdateLogger.d('HttpRemoteConfigSource: returning cached config');
      return RemoteConfigSchema.fromJson(json);
    } catch (e) {
      UpdateLogger.e('HttpRemoteConfigSource: cache read error — $e');
      return null;
    }
  }

  Future<void> _cacheResponse(String body) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, body);
    } catch (_) {}
  }
}

/// Thrown when the HTTP endpoint returns a non-2xx status code.
class HttpRemoteConfigException implements Exception {
  final String message;
  final int? statusCode;

  const HttpRemoteConfigException(this.message, {this.statusCode});

  @override
  String toString() => 'HttpRemoteConfigException: $message';
}
