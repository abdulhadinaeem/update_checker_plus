import 'package:flutter_test/flutter_test.dart';
import 'package:update_checker_plus/update_checker_plus.dart';

void main() {
  group('VersionUtils.compare', () {
    test('returns -1 when a < b', () {
      expect(VersionUtils.compare('1.0.0', '2.0.0'), -1);
      expect(VersionUtils.compare('1.2.3', '1.2.4'), -1);
      expect(VersionUtils.compare('0.9.9', '1.0.0'), -1);
    });

    test('returns 0 when a == b', () {
      expect(VersionUtils.compare('1.0.0', '1.0.0'), 0);
      expect(VersionUtils.compare('2.5.3', '2.5.3'), 0);
    });

    test('returns 1 when a > b', () {
      expect(VersionUtils.compare('2.0.0', '1.0.0'), 1);
      expect(VersionUtils.compare('1.2.4', '1.2.3'), 1);
    });

    test('strips build metadata', () {
      expect(VersionUtils.compare('1.0.0+5', '1.0.0+3'), 0);
      expect(VersionUtils.compare('1.0.1+1', '1.0.0+99'), 1);
    });

    test('handles two-part versions', () {
      expect(VersionUtils.compare('1.2', '1.3'), -1);
      expect(VersionUtils.compare('2.0', '1.9'), 1);
    });

    test('handles pre-release labels', () {
      // Pre-release stripped: 1.0.0-beta == 1.0.0
      expect(VersionUtils.compare('1.0.0-beta', '1.0.0'), 0);
    });
  });

  group('VersionUtils.isBelow', () {
    test('returns true when below', () {
      expect(VersionUtils.isBelow('1.0.0', '1.0.1'), isTrue);
    });

    test('returns false when equal', () {
      expect(VersionUtils.isBelow('1.0.0', '1.0.0'), isFalse);
    });

    test('returns false when above', () {
      expect(VersionUtils.isBelow('2.0.0', '1.9.9'), isFalse);
    });
  });

  group('VersionUtils.isAbove', () {
    test('returns true when above', () {
      expect(VersionUtils.isAbove('2.0.0', '1.9.9'), isTrue);
    });

    test('returns false when equal', () {
      expect(VersionUtils.isAbove('1.0.0', '1.0.0'), isFalse);
    });
  });

  group('VersionUtils.isInRollout', () {
    test('100% rollout includes all seeds', () {
      for (var seed = 0; seed < 100; seed++) {
        expect(
          VersionUtils.isInRollout(rolloutPercentage: 100, deviceSeed: seed),
          isTrue,
        );
      }
    });

    test('0% rollout excludes all seeds', () {
      for (var seed = 0; seed < 100; seed++) {
        expect(
          VersionUtils.isInRollout(rolloutPercentage: 0, deviceSeed: seed),
          isFalse,
        );
      }
    });

    test('50% rollout includes ~half the seeds', () {
      var count = 0;
      for (var seed = 0; seed < 100; seed++) {
        if (VersionUtils.isInRollout(
            rolloutPercentage: 50, deviceSeed: seed)) {
          count++;
        }
      }
      expect(count, 50);
    });

    test('seed 0 is included in 1% rollout', () {
      expect(
        VersionUtils.isInRollout(rolloutPercentage: 1, deviceSeed: 0),
        isTrue,
      );
    });

    test('seed 99 is excluded from 1% rollout', () {
      expect(
        VersionUtils.isInRollout(rolloutPercentage: 1, deviceSeed: 99),
        isFalse,
      );
    });
  });

  group('VersionUtils.normalize', () {
    test('strips build metadata', () {
      expect(VersionUtils.normalize('1.2.3+4'), '1.2.3');
    });

    test('strips pre-release', () {
      expect(VersionUtils.normalize('1.2.3-alpha.1'), '1.2.3');
    });

    test('handles plain version', () {
      expect(VersionUtils.normalize('1.2.3'), '1.2.3');
    });
  });
}
