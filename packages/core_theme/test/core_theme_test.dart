import 'dart:io';

import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const modes = [Brightness.light, Brightness.dark];

  group('foxTheme', () {
    for (final surface in FoxSurface.values) {
      for (final brightness in modes) {
        test('${surface.name} ${brightness.name} carries its tokens', () {
          final theme = foxTheme(surface, brightness);
          final colors = FoxColors.of(surface, brightness);

          expect(theme.brightness, brightness);
          expect(theme.extension<FoxColors>(), same(colors));
          expect(
            theme.extension<FoxMetrics>(),
            same(FoxMetrics.of(surface, brightness)),
          );
          expect(theme.scaffoldBackgroundColor, colors.bgCanvas);
          expect(theme.colorScheme.primary, colors.buttonMainBackground);
          expect(theme.colorScheme.onPrimary, colors.buttonMainForeground);
          expect(theme.colorScheme.surface, colors.bgSurface);
          expect(theme.colorScheme.onSurface, colors.textPrimary);
          expect(theme.textTheme.bodyMedium?.color, colors.textPrimary);
          expect(
            theme.textTheme.bodyMedium?.fontFamily,
            'packages/core_theme/CoFo Sans Pro Arabic',
          );
        });
      }
    }

    test('every app opens on the ivory canvas in light', () {
      for (final surface in FoxSurface.values) {
        expect(
          foxTheme(surface, Brightness.light).scaffoldBackgroundColor,
          const Color(0xFFFFFAED),
        );
      }
    });
  });

  group('the extensions lerp between modes', () {
    test('FoxColors ends at each mode and ignores a missing one', () {
      const light = FoxColors.customerLight;
      const dark = FoxColors.customerDark;
      expect(light.lerp(dark, 0).bgCanvas, light.bgCanvas);
      expect(light.lerp(dark, 1).bgCanvas, dark.bgCanvas);
      expect(light.lerp(null, 0.5), same(light));
    });

    test('FoxMetrics keeps the sizes and lerps the shadows', () {
      const light = FoxMetrics.restaurantLight;
      const dark = FoxMetrics.restaurantDark;
      final half = light.lerp(dark, 0.5);
      expect(half.radiusCard, light.radiusCard);
      expect(half.shadowCard, hasLength(1));
    });
  });

  group('the type scale', () {
    test('nothing is smaller than 12 (phase 5)', () {
      for (final style in [
        FoxType.display,
        FoxType.figure,
        FoxType.section,
        FoxType.title,
        FoxType.button,
        FoxType.body,
        FoxType.bodyStrong,
        FoxType.label,
        FoxType.labelStrong,
        FoxType.caption,
        FoxType.captionStrong,
      ]) {
        expect(style.fontSize, greaterThanOrEqualTo(12));
      }
    });
  });

  group('the bundled font', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final assets = RegExp(
      r'asset: (\S+)\s+weight: (\d+)',
    ).allMatches(pubspec).map((m) => (path: m[1]!, weight: m[2]!)).toList();

    test('declares the four weights the type scale uses', () {
      expect(assets.map((a) => a.weight), ['400', '500', '700', '900']);
      expect(pubspec, contains('family: ${FoxType.fontFamily}'));
    });

    test('ships every file it declares', () {
      for (final asset in assets) {
        expect(File(asset.path).existsSync(), isTrue, reason: asset.path);
      }
    });
  });
}
