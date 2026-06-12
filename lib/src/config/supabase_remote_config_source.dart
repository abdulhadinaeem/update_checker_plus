import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/remote_config_schema.dart';
import '../utils/logger.dart';
import 'remote_config_source.dart';

/// Fetches update config from a Supabase table or Edge Function.
///
/// ## Option A — Supabase REST API (table row)
/// Create a table called `app_config` with a `jsonb` column called `value`
/// and a text column `key`. Insert a row:
/// ```sql
/// INSERT INTO app_config (key, value) VALUES (
///   'update_checker_plus',
///   '{"android": {...}, "ios": {...}}'
/// );
/// ```
///
/// ```dart
/// UpdateConfig(
///   remoteConfigSource: SupabaseRemoteConfigSource.table(
///     supabaseUrl: 'https://xxxx.supabase.co',
///     anonKey: 'your-anon-key',
///   ),
/// )
/// ```
///
/// ## Option B — Supabase Edge Function
/// ```dart
/// UpdateConfig(
///   remoteConfigSource: SupabaseRemoteConfigSource.edgeFunction(
///     supabaseUrl: 'https://xxxx.supabase.co',
///     anonKey: 'your-anon-key',
///     functionName: 'get-update-config',
///   ),
/// )
/// ```
class SupabaseRemoteConfigSource extends RemoteConfigSource {
  final String _url;
  final Map<String, String> _headers;
  final Duration timeout;

  static const _cacheKey = 'ucp_supabase_remote_config_cache';

  SupabaseRemoteConfigSource._({
    required String url,
    required Map<String, String> headers,
    this.timeout = const Duration(seconds: 10),
  })  : _url = url,
        _headers = headers;

  /// Reads from a Supabase database table using the REST API.
  factory SupabaseRemoteConfigSource.table({
    required String supabaseUrl,
    required String anonKey,
    String tableName = 'app_config',
    String keyColumn = 'key',
    String valueColumn = 'value',
    String configKey = 'update_checker_plus',
    Duration timeout = const Duration(seconds: 10),
    String? authToken,
  }) {
    final base = supabaseUrl.endsWith('/')
        ? supabaseUrl.substring(0, supabaseUrl.length - 1)
        : supabaseUrl;
    final url =
        '$base/rest/v1/$tableName?$keyColumn=eq.$configKey&select=$valueColumn';

    return SupabaseRemoteConfigSource._(
      url: url,
      headers: {
        'apikey': anonKey,
        'Authorization': 'Bearer ${authToken ?? anonKey}',
        'Content-Type': 'application/json',
      },
      timeout: timeout,
    );
  }

  /// Reads from a Supabase Edge Function.
  factory SupabaseRemoteConfigSource.edgeFunction({
    required String supabaseUrl,
    required String anonKey,
    required String functionName,
    Duration timeout = const Duration(seconds: 10),
    String? authToken,
  }) {
    final base = supabaseUrl.endsWith('/')
        ? supabaseUrl.substring(0, supabaseUrl.length - 1)
        : supabaseUrl;
    final url = '$base/functions/v1/$functionName';

    return SupabaseRemoteConfigSource._(
      url: url,
      headers: {
        'apikey': anonKey,
        'Authorization': 'Bearer ${authToken ?? anonKey}',
        'Content-Type': 'application/json',
      },
      timeout: timeout,
    );
  }

  @override
  Future<RemoteConfigSchema> fetch() async {
    UpdateLogger.d('SupabaseRemoteConfigSource: fetching $_url');

    final client = http.Client();
    try {
      final response = await client
          .get(Uri.parse(_url), headers: _headers)
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw SupabaseRemoteConfigException(
            'HTTP ${response.statusCode}: ${response.reasonPhrase}');
      }

      final body = jsonDecode(response.body);
      Map<String, dynamic> json;

      // Table REST endpoint returns a list; Edge Functions return an object.
      if (body is List && body.isNotEmpty) {
        final row = body.first as Map<String, dynamic>;
        final value = row['value'];
        json = value is String
            ? jsonDecode(value) as Map<String, dynamic>
            : value as Map<String, dynamic>;
      } else if (body is Map<String, dynamic>) {
        json = body;
      } else {
        throw const SupabaseRemoteConfigException('Unexpected response shape.');
      }

      await _cacheResponse(jsonEncode(json));
      UpdateLogger.d('SupabaseRemoteConfigSource: fetch successful');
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
}

class SupabaseRemoteConfigException implements Exception {
  final String message;

  const SupabaseRemoteConfigException(this.message);

  @override
  String toString() => 'SupabaseRemoteConfigException: $message';
}
