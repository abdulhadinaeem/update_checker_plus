import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/update_config.dart';
import '../models/update_info.dart';
import '../models/update_type.dart';
import 'update_theme.dart';

/// Shows the appropriate update dialog for the given [UpdateInfo].
///
/// Returns `true` if the user accepted the update, `false` if they dismissed.
///
/// The dialog is adaptive:
/// - Material 3 on Android / Web / Desktop
/// - Cupertino on iOS / macOS
Future<bool?> showUpdateDialog({
  required BuildContext context,
  required UpdateInfo info,
  required UpdateStrings strings,
  UpdateTheme? theme,
  bool allowSkipVersion = true,
  void Function(String version)? onSkipVersion,
}) {
  final platform = Theme.of(context).platform;
  final isCupertino =
      platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;

  if (isCupertino) {
    return _showCupertinoUpdateDialog(
      context: context,
      info: info,
      strings: strings,
      allowSkipVersion: allowSkipVersion,
      onSkipVersion: onSkipVersion,
    );
  }

  return _showMaterialUpdateDialog(
    context: context,
    info: info,
    strings: strings,
    theme: theme,
    allowSkipVersion: allowSkipVersion,
    onSkipVersion: onSkipVersion,
  );
}

// ---------------------------------------------------------------------------
// Material 3 dialog
// ---------------------------------------------------------------------------

Future<bool?> _showMaterialUpdateDialog({
  required BuildContext context,
  required UpdateInfo info,
  required UpdateStrings strings,
  UpdateTheme? theme,
  bool allowSkipVersion = true,
  void Function(String version)? onSkipVersion,
}) {
  final isForce = info.updateType == UpdateType.force || !info.canDismiss;
  final isMaintenance = info.updateType == UpdateType.maintenance;

  final title = info.title ??
      (isMaintenance
          ? strings.maintenanceTitle
          : isForce
              ? strings.forceUpdateTitle
              : strings.softUpdateTitle);

  final message = info.message ??
      (isMaintenance
          ? (info.maintenanceMessage ?? strings.maintenanceMessage)
          : isForce
              ? strings.forceUpdateMessage
              : strings.softUpdateMessage);

  final borderRadius = theme?.borderRadius ?? 20.0;
  final bgColor = theme?.backgroundColor;

  return showDialog<bool>(
    context: context,
    barrierDismissible: !isForce && !isMaintenance,
    builder: (ctx) => PopScope(
      // canPop: false blocks the back gesture for force/maintenance.
      canPop: !isForce && !isMaintenance,
      child: Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        backgroundColor: bgColor,
        child: _MaterialDialogContent(
          info: info,
          title: title,
          message: message,
          strings: strings,
          theme: theme,
          isForce: isForce,
          isMaintenance: isMaintenance,
          allowSkipVersion: allowSkipVersion && !isForce && !isMaintenance,
          onSkipVersion: onSkipVersion,
        ),
      ),
    ),
  );
}

class _MaterialDialogContent extends StatelessWidget {
  final UpdateInfo info;
  final String title;
  final String message;
  final UpdateStrings strings;
  final UpdateTheme? theme;
  final bool isForce;
  final bool isMaintenance;
  final bool allowSkipVersion;
  final void Function(String)? onSkipVersion;

  const _MaterialDialogContent({
    required this.info,
    required this.title,
    required this.message,
    required this.strings,
    this.theme,
    required this.isForce,
    required this.isMaintenance,
    required this.allowSkipVersion,
    this.onSkipVersion,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Header ──────────────────────────────────────────────────────────
        _HeaderSection(theme: theme, isMaintenance: isMaintenance),

        // ── Content ─────────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: (theme?.titleTextStyle ??
                        textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ))
                    ?.copyWith(color: theme?.titleColor),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: (theme?.messageTextStyle ?? textTheme.bodyMedium)
                    ?.copyWith(color: theme?.messageColor),
              ),
              if (info.releaseNotes != null && !isMaintenance) ...[
                const SizedBox(height: 16),
                Text(
                  strings.whatsNewLabel,
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    // surfaceContainerHighest replaces deprecated surfaceVariant
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    info.releaseNotes!,
                    style: theme?.releaseNotesTextStyle ??
                        textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              ],
              // Version badge
              if (!isMaintenance) ...[
                const SizedBox(height: 12),
                _VersionBadge(
                  current: info.currentVersion,
                  latest: info.latestVersion,
                  colorScheme: colorScheme,
                ),
              ],
            ],
          ),
        ),

        // ── Actions ─────────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isMaintenance)
                ElevatedButton(
                  style: theme?.primaryButtonStyle ??
                      ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(strings.updateNowButton),
                ),
              if (!isForce && !isMaintenance) ...[
                const SizedBox(height: 8),
                TextButton(
                  style: theme?.secondaryButtonStyle,
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(strings.laterButton),
                ),
                if (allowSkipVersion) ...[
                  const SizedBox(height: 4),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: colorScheme.outline,
                    ),
                    onPressed: () {
                      onSkipVersion?.call(info.latestVersion);
                      Navigator.of(context).pop(false);
                    },
                    child: Text(
                      strings.skipVersionButton,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _HeaderSection extends StatelessWidget {
  final UpdateTheme? theme;
  final bool isMaintenance;

  const _HeaderSection({this.theme, required this.isMaintenance});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final decoration = theme?.headerDecoration ??
        BoxDecoration(
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(20)),
          gradient: LinearGradient(
            colors: isMaintenance
                ? [
                    colorScheme.errorContainer,
                    colorScheme.error.withValues(alpha: 0.7),
                  ]
                : [
                    colorScheme.primaryContainer,
                    colorScheme.primary.withValues(alpha: 0.8),
                  ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        );

    final icon = theme?.icon ??
        Icon(
          isMaintenance ? Icons.build_rounded : Icons.system_update_rounded,
          size: 48,
          color: isMaintenance
              ? colorScheme.onErrorContainer
              : colorScheme.onPrimaryContainer,
        );

    return Container(
      decoration: decoration,
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(child: icon),
    );
  }
}

class _VersionBadge extends StatelessWidget {
  final String current;
  final String latest;
  final ColorScheme colorScheme;

  const _VersionBadge({
    required this.current,
    required this.latest,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _chip(
          current,
          colorScheme.surfaceContainerHighest,
          colorScheme.onSurfaceVariant,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 14,
            color: colorScheme.outline,
          ),
        ),
        _chip(
          latest,
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
        ),
      ],
    );
  }

  Widget _chip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'v$label',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cupertino dialog
// ---------------------------------------------------------------------------

Future<bool?> _showCupertinoUpdateDialog({
  required BuildContext context,
  required UpdateInfo info,
  required UpdateStrings strings,
  bool allowSkipVersion = true,
  void Function(String version)? onSkipVersion,
}) {
  final isForce = info.updateType == UpdateType.force || !info.canDismiss;
  final isMaintenance = info.updateType == UpdateType.maintenance;

  final title = info.title ??
      (isMaintenance
          ? strings.maintenanceTitle
          : isForce
              ? strings.forceUpdateTitle
              : strings.softUpdateTitle);

  final message = info.message ??
      (isMaintenance
          ? (info.maintenanceMessage ?? strings.maintenanceMessage)
          : isForce
              ? strings.forceUpdateMessage
              : strings.softUpdateMessage);

  final releaseNotes = info.releaseNotes != null && !isMaintenance
      ? '\n\n${strings.whatsNewLabel}\n${info.releaseNotes}'
      : '';

  return showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: !isForce && !isMaintenance,
    builder: (ctx) => PopScope(
      canPop: !isForce && !isMaintenance,
      child: CupertinoAlertDialog(
        title: Text(title),
        content: Text('$message$releaseNotes'),
        actions: [
          if (!isMaintenance)
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(strings.updateNowButton),
            ),
          if (!isForce && !isMaintenance)
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(strings.laterButton),
            ),
          if (allowSkipVersion && !isForce && !isMaintenance)
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () {
                onSkipVersion?.call(info.latestVersion);
                Navigator.of(ctx).pop(false);
              },
              child: Text(strings.skipVersionButton),
            ),
        ],
      ),
    ),
  );
}
