import 'package:flutter/material.dart';

import 'generated/tokens.g.dart';

/// The Material theme of [surface] in [brightness], built from the tokens.
///
/// An app passes the light and the dark theme to `MaterialApp` and picks the
/// mode from its «المظهر» setting: light by default, never the phone's.
/// Screens read the tokens Material has no slot for through
/// `Theme.of(context).extension<FoxColors>()` and `<FoxMetrics>()`.
ThemeData foxTheme(FoxSurface surface, Brightness brightness) {
  final colors = FoxColors.of(surface, brightness);
  final metrics = FoxMetrics.of(surface, brightness);
  // Material paints focus rings, the cursor, selection controls, text
  // buttons and field errors with primary and error, so both are text
  // colours that meet AA in each mode. The brand orange stays out of the
  // scheme: the main button gets it from its own tokens (owner exception).
  final scheme = ColorScheme(
    brightness: brightness,
    primary: colors.textBrand,
    onPrimary: colors.bgSurface,
    secondary: colors.bgBrand,
    onSecondary: colors.textOnBrand,
    error: colors.textDanger,
    onError: colors.bgSurface,
    surface: colors.bgSurface,
    onSurface: colors.textPrimary,
    onSurfaceVariant: colors.textSecondary,
    outline: colors.borderStrong,
    outlineVariant: colors.borderDefault,
  );
  const type = TextTheme(
    displaySmall: FoxType.display,
    headlineSmall: FoxType.figure,
    titleLarge: FoxType.section,
    titleMedium: FoxType.title,
    titleSmall: FoxType.labelStrong,
    bodyLarge: FoxType.body,
    bodyMedium: FoxType.body,
    bodySmall: FoxType.caption,
    labelLarge: FoxType.button,
    labelMedium: FoxType.label,
    labelSmall: FoxType.caption,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.bgCanvas,
    fontFamily: FoxType.fontFamily,
    package: FoxType.fontPackage,
    textTheme: type.apply(
      bodyColor: colors.textPrimary,
      displayColor: colors.textPrimary,
    ),
    extensions: [colors, metrics],
  );
}
