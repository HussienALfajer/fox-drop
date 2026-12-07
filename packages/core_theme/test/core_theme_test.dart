import 'dart:convert';
import 'dart:io';

import 'package:core_theme/core_theme.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/fox_tokens_by_name.dart';

// The DTCG files the theme is generated from (packages/design-tokens/tokens).
Map<String, Object?> json(String file) =>
    jsonDecode(File('../design-tokens/tokens/$file').readAsStringSync())
        as Map<String, Object?>;

// Every token of a DTCG tree, by its dotted path.
Map<String, Map<String, Object?>> tokens(
  Map<String, Object?> tree, [
  String trail = '',
]) {
  if (tree.containsKey(r'$value')) return {trail: tree};
  return {
    for (final MapEntry(:key, :value) in tree.entries)
      if (!key.startsWith(r'$'))
        ...tokens(
          value! as Map<String, Object?>,
          trail.isEmpty ? key : '$trail.$key',
        ),
  };
}

void main() {
  final palette = tokens(json('palette.json'));
  final light = tokens(json('color.light.json'));
  final dark = tokens(json('color.dark.json'));
  final scale = tokens(json('scale.json'));
  final type = tokens(json('type.json'));
  final styles = tokens(json('text-styles.json'));
  final byPath = {...palette, ...scale, ...type};

  // A value, through its alias when it is a reference (`{palette.ivory}`).
  Object? value(Object? raw) {
    if (raw is String && raw.startsWith('{')) {
      return value(byPath[raw.substring(1, raw.length - 1)]![r'$value']);
    }
    return raw;
  }

  Color colour(Object? raw) {
    final srgb = value(raw)! as Map<String, Object?>;
    final hex = int.parse((srgb['hex']! as String).substring(1), radix: 16);
    final alpha = ((srgb['alpha'] as num? ?? 1) * 255).round();
    return Color(alpha << 24 | hex);
  }

  double dimension(Object? raw) =>
      ((value(raw)! as Map<String, Object?>)['value']! as num).toDouble();

  test('the canvas is ivory in light and black in dark', () {
    expect(FoxColors.light.bgCanvas, colour('{palette.ivory}'));
    expect(FoxColors.dark.bgCanvas, colour('{palette.black}'));
  });

  test('every colour role equals the JSON, in both modes', () {
    for (final (colors, mode) in [
      (FoxColors.light, light),
      (FoxColors.dark, dark),
    ]) {
      final roles = rolesOf(colors);
      expect(roles.keys.toSet(), mode.keys.toSet());
      for (final MapEntry(key: path, :value) in roles.entries) {
        expect(value, colour(mode[path]![r'$value']), reason: path);
      }
    }
  });

  test('every space, radius, stroke and size equals the JSON', () {
    expect(scales.keys.toSet(), scale.keys.toSet());
    for (final MapEntry(key: path, :value) in scales.entries) {
      expect(value, dimension(scale[path]![r'$value']), reason: path);
    }
  });

  test(
    'every text style equals the JSON, its height as line height / size',
    () {
      expect(textStyles.keys.toSet(), styles.keys.toSet());
      for (final MapEntry(key: path, value: style) in textStyles.entries) {
        final fields = styles[path]![r'$value']! as Map<String, Object?>;
        final size = dimension(fields['fontSize']);
        expect(style.fontFamily, value(fields['fontFamily']), reason: path);
        expect(style.fontSize, size, reason: path);
        expect(
          style.fontWeight!.value,
          value(fields['fontWeight']),
          reason: path,
        );
        expect(
          style.height! * size,
          closeTo(dimension(fields['lineHeight']), 1e-9),
          reason: path,
        );
        expect(style.letterSpacing, 0, reason: path);
      }
    },
  );

  test(
    'body/md-underline is underlined; its offset and thickness are kept',
    () {
      final decoration =
          ((styles['text.body.md-underline']![r'$extensions']!
                      as Map<String, Object?>)['com.figma']!
                  as Map<String, Object?>)['textDecoration']!
              as Map<String, Object?>;
      expect(
        FoxTextStyles.bodyMdUnderline.decoration,
        TextDecoration.underline,
      );
      expect(
        FoxTextStyles.bodyMdUnderlineOffset,
        dimension(decoration['offset']),
      );
      expect(
        FoxTextStyles.bodyMdUnderlineThickness,
        dimension(decoration['thickness']),
      );
    },
  );

  test('lerp gives either end at 0 and 1, and itself without another', () {
    const light = FoxColors.light;
    const dark = FoxColors.dark;
    expect(rolesOf(light.lerp(dark, 0)), rolesOf(light));
    expect(rolesOf(light.lerp(dark, 1)), rolesOf(dark));
    expect(light.lerp(null, 0.5), same(light));
    expect(
      light.lerp(dark, 0.5).bgCanvas,
      Color.lerp(light.bgCanvas, dark.bgCanvas, 0.5),
    );
  });

  test('copyWith changes only the roles it is given', () {
    const red = Color(0xFFFF0000);
    final changed = rolesOf(FoxColors.light.copyWith(bgCanvas: red));
    expect(changed, {...rolesOf(FoxColors.light), 'color.bg.canvas': red});
  });
}
