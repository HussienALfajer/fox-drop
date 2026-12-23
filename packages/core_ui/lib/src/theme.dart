import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';

/// The theme of [app] by day (`Brightness.light`) or by night.
///
/// A widget reads its colours from [FoxColors]; Material's own scheme is
/// mapped onto the same roles for the widgets that read nothing else.
ThemeData foxTheme(FoxApp app, Brightness brightness) {
  final colors = switch (brightness) {
    Brightness.light => FoxColors.day,
    Brightness.dark => FoxColors.night,
  };
  return ThemeData(
    brightness: brightness,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: app.main(colors),
      onPrimary: app.onMain(colors),
      secondary: colors.pick,
      onSecondary: colors.onPick,
      // `bad` is a text colour that turns light at night; the solid red takes
      // white text by day and by night.
      error: colors.alarm,
      onError: colors.onAlarm,
      errorContainer: colors.badGround,
      onErrorContainer: colors.bad,
      surface: colors.surface,
      onSurface: colors.text,
      onSurfaceVariant: colors.text2,
      surfaceContainerHighest: colors.sunken,
      outline: colors.outline,
      outlineVariant: colors.line,
      scrim: colors.scrim,
      inverseSurface: colors.pick,
      onInverseSurface: colors.onPick,
    ),
    scaffoldBackgroundColor: colors.canvas,
    textTheme: _textTheme(app, colors.text),
    // White on the orange is allowed at 19 bold only, and the orange is never a
    // text colour (design method §5); Material's defaults do both.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(textStyle: FoxType.name),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(foregroundColor: colors.pick),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: colors.pick),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: colors.pick),
    ),
    extensions: [colors],
  );
}

TextTheme _textTheme(FoxApp app, Color color) {
  final smallest = app.smallestText;
  TextStyle style(TextStyle of) =>
      (of.fontSize! < smallest.fontSize! ? smallest : of).copyWith(
        color: color,
      );
  return TextTheme(
    displayLarge: style(FoxType.display),
    displayMedium: style(FoxType.display),
    displaySmall: style(FoxType.display),
    headlineLarge: style(FoxType.title),
    headlineMedium: style(FoxType.title),
    headlineSmall: style(FoxType.heading),
    titleLarge: style(FoxType.heading),
    titleMedium: style(FoxType.name),
    titleSmall: style(FoxType.strong),
    bodyLarge: style(FoxType.body),
    bodyMedium: style(FoxType.body),
    bodySmall: style(FoxType.caption),
    // Material's buttons read labelLarge.
    labelLarge: style(FoxType.strong),
    labelMedium: style(FoxType.label),
    labelSmall: style(FoxType.caption),
  );
}
