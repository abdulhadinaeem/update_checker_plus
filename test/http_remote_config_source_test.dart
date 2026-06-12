import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:update_checker_plus/update_checker_plus.dart';

void main() {
  const validJson = '''
  {
    "android": {
      "latest_version": "3.0.0",
      "min_required_version": "2.0.0",
      "force_update": false,
      "store_url": "https://play.google.com/store/apps/details?id=com.example",
      "release_notes": "Big update!",
      "rollout_percentage": 100,
      "enabled": true
    },
    "ios": {
      "latest_version": "3.0.0",
      "enabled": true
    },
    "maintenance": { "enabled": false }
  }
  ''';

  test('fetch returns schema on 200', () async {
    final source = HttpRemoteConfigSource(
      url: 'https://example.com/config.json',
      httpClient: MockClient((req) async {
        return http.Response(validJson, 200);
      }),
    );

    final schema = await source.fetch();
    expect(schema.android?.latestVersion, '3.0.0');
    expect(schema.maintenance?.enabled, isFalse);
  });

  test('fetch throws on non-200 status', () async {
    final source = HttpRemoteConfigSource(
      url: 'https://example.com/config.json',
      httpClient: MockClient((req) async {
        return http.Response('Not Found', 404);
      }),
    );

    expect(() => source.fetch(), throwsA(isA<HttpRemoteConfigException>()));
  });

  test('fetch throws on invalid JSON', () async {
    final source = HttpRemoteConfigSource(
      url: 'https://example.com/config.json',
      httpClient: MockClient((req) async {
        return http.Response('not-json', 200);
      }),
    );

    expect(() => source.fetch(), throwsA(anything));
  });

  test('sends custom headers', () async {
    String? capturedAuth;

    final source = HttpRemoteConfigSource(
      url: 'https://example.com/config.json',
      headers: {'Authorization': 'Bearer mytoken'},
      httpClient: MockClient((req) async {
        capturedAuth = req.headers['Authorization'];
        return http.Response(validJson, 200);
      }),
    );

    await source.fetch();
    expect(capturedAuth, 'Bearer mytoken');
  });
}
