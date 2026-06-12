import 'package:flutter/material.dart';

import '../models/update_config.dart';
import '../models/update_info.dart';
import '../models/update_type.dart';
import 'update_theme.dart';

/// Shows the update prompt as a modal bottom sheet.
///
/// Returns `true` if the user accepted the update, `false` if dismissed.
Future<bool?> showUpdateBottomSheet({
  required BuildContext context,
  required UpdateInfo info,
  required UpdateStrings strings,
  UpdateTheme? theme,
  bool allowSkipVersion = true,
  void Function(String version)? onSkipVersion,
}) {
  final isForce = info.updateType == UpdateType.force || !info.canDismiss;
  final isMaintenance = info.updateType == UpdateType.maintenance;

  return showModalBottomSheet<bool>(
    context: context,
    isDismissible: !isForce && !isMaintenance,
    enableDrag: !isForce && !isMaintenance,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => PopScope(
      canPop: !isForce && !isMaintenance,
      child: _UpdateBottomSheetContent(
        info: info,
        strings: strings,
        theme: theme,
        isForce: isForce,
        isMaintenance: isMaintenance,
        allowSkipVersion: allowSkipVersion && !isForce && !isMaintenance,
        onSkipVersion: onSkipVersion,
      ),
    ),
  );
}

class _UpdateBottomSheetContent extends StatelessWidget {
  final UpdateInfo info;
  final UpdateStrings strings;
  final UpdateTheme? theme;
  final bool isForce;
  final bool isMaintenance;
  final bool allowSkipVersion;
  final void Function(String)? onSkipVersion;

  const _UpdateBottomSheetContent({
    required this.info,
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
    final borderRadius = theme?.borderRadius ?? 24.0;
    final bgColor = theme?.backgroundColor ?? colorScheme.surface;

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

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(borderRadius),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Drag handle ───────────────────────────────────────────────
              if (!isForce && !isMaintenance)
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

              // ── Icon ──────────────────────────────────────────────────────
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isMaintenance
                        ? colorScheme.errorContainer
                        : colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: theme?.icon ??
                      Icon(
                        isMaintenance
                            ? Icons.build_rounded
                            : Icons.system_update_rounded,
                        size: 36,
                        color: isMaintenance
                            ? colorScheme.onErrorContainer
                            : colorScheme.onPrimaryContainer,
                      ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Title ─────────────────────────────────────────────────────
              Text(
                title,
                textAlign: TextAlign.center,
                style: (theme?.titleTextStyle ??
                        textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ))
                    ?.copyWith(color: theme?.titleColor),
              ),
              const SizedBox(height: 8),

              // ── Message ───────────────────────────────────────────────────
              Text(
                message,
                textAlign: TextAlign.center,
                style: (theme?.messageTextStyle ?? textTheme.bodyMedium)
                    ?.copyWith(color: theme?.messageColor),
              ),

              // ── Release notes ─────────────────────────────────────────────
              if (info.releaseNotes != null && !isMaintenance) ...[
                const SizedBox(height: 16),
                Text(
                  strings.whatsNewLabel,
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    // surfaceContainerHighest replaces deprecated surfaceVariant
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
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

              // ── Version chips ─────────────────────────────────────────────
              if (!isMaintenance) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _versionChip(
                      'v${info.currentVersion}',
                      colorScheme.surfaceContainerHighest,
                      colorScheme.onSurfaceVariant,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: colorScheme.outline,
                      ),
                    ),
                    _versionChip(
                      'v${info.latestVersion}',
                      colorScheme.primaryContainer,
                      colorScheme.onPrimaryContainer,
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 24),

              // ── Buttons ───────────────────────────────────────────────────
              if (!isMaintenance)
                ElevatedButton(
                  style: theme?.primaryButtonStyle ??
                      ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 0,
                      ),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(
                    strings.updateNowButton,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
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
      ),
    );
  }

  Widget _versionChip(String label, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      );
}
