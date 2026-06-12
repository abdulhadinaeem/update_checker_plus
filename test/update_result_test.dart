import 'package:flutter_test/flutter_test.dart';
import 'package:update_checker_plus/update_checker_plus.dart';

void main() {
  group('UpdateResult constructors', () {
    test('upToDate sets correct status', () {
      const result = UpdateResult.upToDate();
      expect(result.status, UpdateStatus.upToDate);
      expect(result.updateInfo, isNull);
      expect(result.error, isNull);
      expect(result.isSuccess, isTrue);
    });

    test('offline sets correct status', () {
      const result = UpdateResult.offline();
      expect(result.status, UpdateStatus.offline);
      expect(result.isSuccess, isFalse);
    });

    test('skipped sets correct status', () {
      const result = UpdateResult.skipped();
      expect(result.status, UpdateStatus.skipped);
      expect(result.isSuccess, isTrue);
    });

    test('error sets status and captures error', () {
      final err = Exception('test error');
      final st = StackTrace.current;
      final result = UpdateResult.error(err, st);

      expect(result.status, UpdateStatus.error);
      expect(result.error, err);
      expect(result.stackTrace, st);
      expect(result.isSuccess, isFalse);
    });

    test('full constructor with updateInfo', () {
      const info = UpdateInfo(
        latestVersion: '2.0.0',
        currentVersion: '1.0.0',
        updateType: UpdateType.soft,
      );
      const result = UpdateResult(
        status: UpdateStatus.softUpdateAvailable,
        updateInfo: info,
      );
      expect(result.updateInfo?.latestVersion, '2.0.0');
      expect(result.isSuccess, isTrue);
    });
  });

  group('UpdateInfo helpers', () {
    test('hasUpdate is true for soft and force', () {
      const soft = UpdateInfo(
        latestVersion: '2.0.0',
        currentVersion: '1.0.0',
        updateType: UpdateType.soft,
      );
      const force = UpdateInfo(
        latestVersion: '2.0.0',
        currentVersion: '1.0.0',
        updateType: UpdateType.force,
      );
      const none = UpdateInfo(
        latestVersion: '1.0.0',
        currentVersion: '1.0.0',
        updateType: UpdateType.none,
      );

      expect(soft.hasUpdate, isTrue);
      expect(force.hasUpdate, isTrue);
      expect(none.hasUpdate, isFalse);
    });

    test('isForceUpdate is true only for force', () {
      const force = UpdateInfo(
        latestVersion: '2.0.0',
        currentVersion: '1.0.0',
        updateType: UpdateType.force,
      );
      expect(force.isForceUpdate, isTrue);
    });

    test('isMaintenanceMode is true for maintenance', () {
      const maintenance = UpdateInfo(
        latestVersion: '1.0.0',
        currentVersion: '1.0.0',
        updateType: UpdateType.maintenance,
      );
      expect(maintenance.isMaintenanceMode, isTrue);
    });
  });
}
