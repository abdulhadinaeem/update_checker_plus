/// Utilities for semantic version comparison and parsing.
class VersionUtils {
  VersionUtils._();

  /// Compares two version strings.
  ///
  /// Returns:
  /// - `-1` if [a] < [b]
  /// - `0`  if [a] == [b]
  /// - `1`  if [a] > [b]
  ///
  /// Handles formats like `1.2.3`, `1.2.3+4`, `1.2.3-beta.1`.
  /// Build metadata (the `+` suffix) is stripped before comparison.
  static int compare(String a, String b) {
    final aParts = _parseSemver(a);
    final bParts = _parseSemver(b);

    for (var i = 0; i < 3; i++) {
      if (aParts[i] < bParts[i]) return -1;
      if (aParts[i] > bParts[i]) return 1;
    }
    return 0;
  }

  /// Returns `true` if [version] is strictly less than [other].
  static bool isBelow(String version, String other) =>
      compare(version, other) < 0;

  /// Returns `true` if [version] is strictly greater than [other].
  static bool isAbove(String version, String other) =>
      compare(version, other) > 0;

  /// Returns `true` if [version] equals [other] (ignoring build metadata).
  static bool isEqual(String version, String other) =>
      compare(version, other) == 0;

  /// Strips build metadata and pre-release labels, returning only
  /// the numeric `major.minor.patch` triple.
  static String normalize(String version) {
    // Remove build metadata (+...) and pre-release label (-...).
    final stripped = version.split('+').first.split('-').first.trim();
    return stripped;
  }

  /// Parses a version string into a `[major, minor, patch]` list.
  static List<int> _parseSemver(String version) {
    final normalized = normalize(version);
    final parts = normalized.split('.').map((s) {
      return int.tryParse(s.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
    }).toList();

    // Pad to at least 3 components.
    while (parts.length < 3) {
      parts.add(0);
    }
    return parts;
  }

  /// Determines whether a device should receive a staged-rollout update
  /// based on [rolloutPercentage] (0–100) and [deviceSeed] (a stable
  /// per-device hash value 0–99).
  ///
  /// Provide a stable [deviceSeed] — for example, a hash of the device ID —
  /// so the decision remains consistent across app restarts.
  static bool isInRollout({
    required int rolloutPercentage,
    required int deviceSeed,
  }) {
    if (rolloutPercentage >= 100) return true;
    if (rolloutPercentage <= 0) return false;
    return (deviceSeed % 100) < rolloutPercentage;
  }
}
