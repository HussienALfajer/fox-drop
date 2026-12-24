import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _orange = Color(0xffff6e31);
const _blue = Color(0xff03428e);
const _ivory = Color(0xfffffaed);
const _white = Color(0xffffffff);
const _black = Color(0xff0e0e0e);
const _red = Color(0xffc4281c);

FoxColors _colors(ThemeData theme) => theme.extension<FoxColors>()!;

void main() {
  test('the day and the night carry their own colours', () {
    final day = foxTheme(FoxApp.customer, Brightness.light);
    final night = foxTheme(FoxApp.customer, Brightness.dark);

    expect(day.brightness, Brightness.light);
    expect(day.scaffoldBackgroundColor, _ivory);
    expect(day.colorScheme.onSurface, _blue);
    expect(_colors(day).canvas, _ivory);
    expect(_colors(day).text, _blue);

    expect(night.brightness, Brightness.dark);
    expect(night.scaffoldBackgroundColor, _black);
    expect(night.colorScheme.onSurface, _ivory);
    expect(_colors(night).canvas, _black);
    expect(_colors(night).text, _ivory);
  });

  test('the main action is orange for the customer and the restaurant', () {
    for (final app in [FoxApp.customer, FoxApp.merchant]) {
      for (final brightness in Brightness.values) {
        final scheme = foxTheme(app, brightness).colorScheme;
        expect(scheme.primary, _orange);
        expect(scheme.onPrimary, _white);
      }
    }
  });

  test('the main action is the pick colour for the captain, never orange', () {
    final day = foxTheme(FoxApp.captain, Brightness.light).colorScheme;
    final night = foxTheme(FoxApp.captain, Brightness.dark).colorScheme;
    expect((day.primary, day.onPrimary), (_blue, _white));
    expect((night.primary, night.onPrimary), (_ivory, _black));
  });

  test('an error is the solid red with white text, by day and by night', () {
    for (final brightness in Brightness.values) {
      final scheme = foxTheme(FoxApp.customer, brightness).colorScheme;
      expect((scheme.error, scheme.onError), (_red, _white));
    }
  });

  test('the text is the brand type, without letter spacing', () {
    final theme = foxTheme(FoxApp.customer, Brightness.light).textTheme;
    for (final style in [
      theme.displayLarge!,
      theme.headlineMedium!,
      theme.titleMedium!,
      theme.bodyMedium!,
      theme.labelLarge!,
      theme.labelSmall!,
    ]) {
      expect(style.fontFamily, 'CoFo Sans Pro Arabic');
      // CoFo has no «₺».
      expect(style.fontFamilyFallback, ['FoxDrop Lira']);
      expect(style.letterSpacing, 0);
      expect(style.color, _blue);
    }
  });

  test('no text of the captain’s theme is smaller than 16', () {
    expect(FoxApp.captain.smallestText.fontSize, 16);
    final theme = foxTheme(FoxApp.captain, Brightness.light).textTheme;
    for (final style in [
      theme.bodySmall!,
      theme.labelLarge!,
      theme.labelMedium!,
      theme.labelSmall!,
    ]) {
      expect(style.fontSize, greaterThanOrEqualTo(16));
    }
  });

  test('the colours interpolate between the day and the night', () {
    const day = FoxColors.day;
    const night = FoxColors.night;
    expect(day.lerp(night, 0).canvas, day.canvas);
    expect(day.lerp(night, 1).canvas, night.canvas);
    expect(
      day.lerp(night, 0.5).canvas,
      Color.lerp(day.canvas, night.canvas, 0.5),
    );
    expect(day.lerp(night, 1).float, night.float);
    expect(day.lerp(null, 0.5), same(day));
  });
}
