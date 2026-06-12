import 'update_info.dart';
import 'update_status.dart';

/// The complete result returned by [UpdateChecker.check].
class UpdateResult {
  /// The high-level outcome of the check.
  final UpdateStatus status;

  /// Detailed update information when [status] indicates an update
  /// is available. `null` when [status] is [UpdateStatus.upToDate],
  /// [UpdateStatus.skipped], [UpdateStatus.offline], or [UpdateStatus.error].
  final UpdateInfo? updateInfo;

  /// The error that occurred when [status] is [UpdateStatus.error].
  final Object? error;

  /// The stack trace associated with [error].
  final StackTrace? stackTrace;

  const UpdateResult({
    required this.status,
    this.updateInfo,
    this.error,
    this.stackTrace,
  });

  /// Convenience constructor for successful results.
  const UpdateResult.upToDate()
      : status = UpdateStatus.upToDate,
        updateInfo = null,
        error = null,
        stackTrace = null;

  /// Convenience constructor for error results.
  const UpdateResult.error(Object err, [StackTrace? st])
      : status = UpdateStatus.error,
        updateInfo = null,
        error = err,
        stackTrace = st;

  /// Convenience constructor for offline results.
  const UpdateResult.offline()
      : status = UpdateStatus.offline,
        updateInfo = null,
        error = null,
        stackTrace = null;

  /// Convenience constructor for skipped results.
  const UpdateResult.skipped()
      : status = UpdateStatus.skipped,
        updateInfo = null,
        error = null,
        stackTrace = null;

  /// Whether the result represents a successful check (not an error/offline).
  bool get isSuccess =>
      status != UpdateStatus.error && status != UpdateStatus.offline;

  @override
  String toString() => 'UpdateResult(status: $status, info: $updateInfo)';
}
