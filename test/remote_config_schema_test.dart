import 'package:flutter_test/flutter_test.dart';
import 'package:update_checker_plus/update_checker_plus.dart';

void main() {
  group('RemoteConfigSchema.fromJson', () {
    test('parses full schema', () {
      final json = {
        'android': {
          'latest_version': '2.5.0',
          'min_required_version': '2.0.0',
          'force_update': false,
          'store_url': 'https://play.google.com/store/apps/details?id=com.example',
          'release_notes': 'Bug fixes',
          'rollout_percentage': 100,
          'enabled': true,
        },
        'ios': {
          'latest_version': '2.5.0',
          'min_required_version': '2.0.0',
          'force_update': false,
          'store_url': 'https://apps.apple.com/app/id123',
          'release_notes': 'Bug fixes',
          'rollout_percentage': 80,
          'enabled': true,
        },
        'maintenance': {
          'enabled': false,
          'message': 'Down for maintenance.',
        },
        'title': 'Update Available',
        'message': 'Please update to continue.',
      };

      final schema = RemoteConfigSchema.fromJson(json);

      expect(schema.android?.latestVersion, '2.5.0');
      expect(schema.android?.minRequiredVersion, '2.0.0');
      expect(schema.android?.forceUpdate, isFalse);
      expect(schema.android?.rolloutPercentage, 100);
      expect(schema.ios?.rolloutPercentage, 80);
      expect(schema.maintenance?.enabled, isFalse);
      expect(schema.title, 'Update Available');
      expect(schema.message, 'Please update to continue.');
    });

    test('handles missing optional fields', () {
      final json = {
        'android': {
          'latest_version': '1.0.0',
        },
      };

      final schema = RemoteConfigSchema.fromJson(json);
      expect(schema.android?.latestVersion, '1.0.0');
      expect(schema.android?.forceUpdate, isFalse);
      expect(schema.android?.rolloutPercentage, 100);
      expect(schema.android?.enabled, isTrue);
      expect(schema.ios, isNull);
      expect(schema.maintenance, isNull);
    });
  });

  group('PlatformUpdateConfig.resolveUpdateType', () {
    test('returns none when current equals latest', () {
      final config = PlatformUpdateConfig(latestVersion: '1.0.0');
      expect(config.resolveUpdateType('1.0.0'), UpdateType.none);
    });

    test('returns soft when newer version available', () {
      final config = PlatformUpdateConfig(latestVersion: '2.0.0');
      expect(config.resolveUpdateType('1.9.9'), UpdateType.soft);
    });

    test('returns force when forceUpdate is true', () {
      final config = PlatformUpdateConfig(
        latestVersion: '2.0.0',
        forceUpdate: true,
      );
      expect(config.resolveUpdateType('2.0.0'), UpdateType.force);
    });

    test('returns force when below minRequiredVersion', () {
      final config = PlatformUpdateConfig(
        latestVersion: '2.0.0',
        minRequiredVersion: '1.5.0',
      );
      expect(config.resolveUpdateType('1.4.9'), UpdateType.force);
    });

    test('returns soft when above minRequired but below latest', () {
      final config = PlatformUpdateConfig(
        latestVersion: '2.0.0',
        minRequiredVersion: '1.5.0',
      );
      expect(config.resolveUpdateType('1.8.0'), UpdateType.soft);
    });

    test('returns none when disabled', () {
      final config = PlatformUpdateConfig(
        latestVersion: '2.0.0',
        enabled: false,
      );
      expect(config.resolveUpdateType('1.0.0'), UpdateType.none);
    });
  });

  group('MaintenanceConfig', () {
    test('parses enabled maintenance', () {
      final config = MaintenanceConfig.fromJson({
        'enabled': true,
        'message': 'Back soon.',
      });
      expect(config.enabled, isTrue);
      expect(config.message, 'Back soon.');
    });

    test('defaults to disabled', () {
      final config = MaintenanceConfig.fromJson({});
      expect(config.enabled, isFalse);
    });
  });

  group('RemoteConfigSchema.toJson round-trip', () {
    test('serialises and deserialises correctly', () {
      const schema = RemoteConfigSchema(
        android: PlatformUpdateConfig(
          latestVersion: '3.0.0',
          minRequiredVersion: '2.0.0',
          forceUpdate: false,
          rolloutPercentage: 50,
        ),
        maintenance: MaintenanceConfig(enabled: false),
        title: 'New Version',
      );

      final json = schema.toJson();
      final roundTripped = RemoteConfigSchema.fromJson(json);

      expect(roundTripped.android?.latestVersion, '3.0.0');
      expect(roundTripped.android?.rolloutPercentage, 50);
      expect(roundTripped.maintenance?.enabled, isFalse);
      expect(roundTripped.title, 'New Version');
    });
  });
}
