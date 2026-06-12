import 'package:flutter/material.dart';

/// Visual theme applied to the default update dialogs and bottom sheets.
///
/// All properties are optional. When `null`, the package falls back to
/// the app's current [ThemeData].
class UpdateTheme {
  /// Background colour of the dialog / sheet.
  final Color? backgroundColor;

  /// Colour applied to the title text.
  final Color? titleColor;

  /// Colour applied to the body / message text.
  final Color? messageColor;

  /// Style for the primary "Update Now" button.
  final ButtonStyle? primaryButtonStyle;

  /// Style for the secondary "Later" button.
  final ButtonStyle? secondaryButtonStyle;

  /// Text style for the dialog title.
  final TextStyle? titleTextStyle;

  /// Text style for the dialog message.
  final TextStyle? messageTextStyle;

  /// Text style for the "What's New" section.
  final TextStyle? releaseNotesTextStyle;

  /// Corner radius for the dialog. Defaults to 20.
  final double? borderRadius;

  /// Icon shown at the top of the dialog (e.g. a rocket or update icon).
  final Widget? icon;

  /// Custom decoration for the header area above the title.
  final BoxDecoration? headerDecoration;

  const UpdateTheme({
    this.backgroundColor,
    this.titleColor,
    this.messageColor,
    this.primaryButtonStyle,
    this.secondaryButtonStyle,
    this.titleTextStyle,
    this.messageTextStyle,
    this.releaseNotesTextStyle,
    this.borderRadius,
    this.icon,
    this.headerDecoration,
  });

  /// A preset dark theme for update dialogs.
  factory UpdateTheme.dark() => UpdateTheme(
        backgroundColor: const Color(0xFF1E1E2E),
        titleColor: Colors.white,
        messageColor: const Color(0xFFCDD6F4),
        borderRadius: 24,
        primaryButtonStyle: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF89B4FA),
          foregroundColor: const Color(0xFF1E1E2E),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
        secondaryButtonStyle: TextButton.styleFrom(
          foregroundColor: const Color(0xFF89B4FA),
        ),
      );

  /// A preset brand-coloured theme using the app's primary colour.
  factory UpdateTheme.branded(Color primaryColor) => UpdateTheme(
        borderRadius: 20,
        primaryButtonStyle: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          elevation: 2,
        ),
        secondaryButtonStyle: TextButton.styleFrom(
          foregroundColor: primaryColor,
        ),
      );
}
