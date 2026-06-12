import 'package:flutter/material.dart';

import '../models/update_info.dart';

/// Signature for a custom update UI builder function.
///
/// When provided via [UpdateConfig.customUiBuilder], this function is called
/// instead of the default dialog or bottom sheet.
///
/// - [context]: the current [BuildContext].
/// - [info]: full details about the available update.
/// - [onUpdate]: call this when the user accepts the update.
/// - [onDismiss]: call this when the user dismisses (pass the skipped version
///   if the user tapped "Don't ask again", otherwise `null`).
///
/// ```dart
/// customUiBuilder: UpdateUiBuilder(
///   builder: (context, info, onUpdate, onDismiss) {
///     return MyCustomUpdateSheet(
///       info: info,
///       onUpdate: onUpdate,
///       onDismiss: onDismiss,
///     );
///   },
/// ),
/// ```
typedef UpdateUiBuilderFunction = Widget Function(
  BuildContext context,
  UpdateInfo info,
  VoidCallback onUpdate,
  void Function(String? skippedVersion) onDismiss,
);

/// Wrapper around [UpdateUiBuilderFunction] for use in [UpdateConfig].
class UpdateUiBuilder {
  final UpdateUiBuilderFunction builder;

  const UpdateUiBuilder({required this.builder});

  Widget build(
    BuildContext context,
    UpdateInfo info,
    VoidCallback onUpdate,
    void Function(String? skippedVersion) onDismiss,
  ) {
    return builder(context, info, onUpdate, onDismiss);
  }
}
