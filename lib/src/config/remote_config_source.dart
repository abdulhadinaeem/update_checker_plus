import '../models/remote_config_schema.dart';

/// Abstract interface for any remote config source.
///
/// Implement this to connect [UpdateChecker] to any backend:
/// Firebase Remote Config, Supabase, Appwrite, a REST endpoint, etc.
///
/// ```dart
/// class MyCustomSource implements RemoteConfigSource {
///   @override
///   Future<RemoteConfigSchema> fetch() async {
///     final data = await myApi.getUpdateConfig();
///     return RemoteConfigSchema.fromJson(data);
///   }
/// }
/// ```
abstract class RemoteConfigSource {
  const RemoteConfigSource();

  /// Fetches the latest [RemoteConfigSchema].
  ///
  /// Implementations should throw on unrecoverable errors (network failures,
  /// parse errors, etc.). [UpdateChecker] catches all exceptions and handles
  /// them gracefully.
  Future<RemoteConfigSchema> fetch();

  /// Optional: returns a previously cached [RemoteConfigSchema] without
  /// making a network request. Used for offline support.
  ///
  /// Return `null` if no cache is available.
  Future<RemoteConfigSchema?> fetchCached() async => null;
}
