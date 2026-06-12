// ignore_for_file: avoid_print

/// Internal logger for update_checker_plus.
///
/// Only emits output when [UpdateLogger.enabled] is `true`.
class UpdateLogger {
  UpdateLogger._();

  // Direct field — no unnecessary getter/setter wrapper.
  static bool enabled = false;

  static void d(String message) {
    if (enabled) {
      print('[UpdateCheckerPlus] $message');
    }
  }

  static void w(String message) {
    if (enabled) {
      print('[UpdateCheckerPlus] ⚠ $message');
    }
  }

  static void e(String message, [Object? error, StackTrace? st]) {
    if (enabled) {
      print('[UpdateCheckerPlus] ✗ $message');
      if (error != null) print('  Error: $error');
      if (st != null) print('  StackTrace: $st');
    }
  }
}
