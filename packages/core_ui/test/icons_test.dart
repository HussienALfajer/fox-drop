import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final _things = [
  for (final glyph in FoxGlyph.values)
    if (glyph.ember != null) glyph,
];

void main() {
  foxGolden(
    'icons',
    () => [
      for (final (size, ember) in [
        (FoxSize.icon, true),
        (FoxSize.icon, false),
        (FoxSize.iconSm, true),
        (FoxSize.tile, true),
      ])
        Wrap(
          spacing: FoxSpace.sm,
          runSpacing: FoxSpace.sm,
          children: [
            for (final glyph in FoxGlyph.values)
              FoxIcon(glyph, size: size, ember: ember),
          ],
        ),
    ],
  );

  testWidgets('a thing carries the ember; a mark has one colour', (
    tester,
  ) async {
    final colors = FoxColors.day;
    for (final glyph in FoxGlyph.values) {
      await tester.pumpWidget(stage(FoxIcon(glyph, color: colors.text)));
      final drawn = paints..path(color: colors.text);
      if (_things.contains(glyph)) drawn.path(color: colors.action);
      expect(find.byType(FoxIcon), drawn, reason: glyph.name);
      expect(
        find.byType(FoxIcon),
        paintsExactlyCountTimes(#drawPath, _things.contains(glyph) ? 2 : 1),
        reason: glyph.name,
      );
    }
  });

  testWidgets('beside a text, and where the ember is refused, it is one whole '
      'line in one colour', (tester) async {
    for (final icon in [
      const FoxIcon(FoxGlyph.heart, size: FoxSize.iconSm),
      const FoxIcon(FoxGlyph.heart, ember: false),
    ]) {
      await tester.pumpWidget(stage(icon));
      expect(find.byType(FoxIcon), paintsExactlyCountTimes(#drawPath, 1));
    }
  });

  test('a gap joins both ends of its ember to the line', () {
    final point = RegExp(r'[ML] (\S+ \S+)|(\S+ \S+)(?= [MCLZ]|$)');
    Set<String> ends(String data) => {
      for (final match in point.allMatches(data)) match[1] ?? match[2]!,
    };
    for (final glyph in _things.where((glyph) => glyph.gap.isNotEmpty)) {
      final joined = ends(glyph.gap);
      expect(joined, hasLength(4), reason: glyph.name);
      expect(
        joined.difference(ends(glyph.ember!)).difference(ends(glyph.line)),
        isEmpty,
        reason: glyph.name,
      );
    }
  });

  testWidgets('its line has one width at every size', (tester) async {
    for (final size in [FoxSize.iconSm, FoxSize.icon, FoxSize.tile]) {
      await tester.pumpWidget(stage(FoxIcon(FoxGlyph.check, size: size)));
      expect(tester.getSize(find.byType(FoxIcon)), Size.square(size));
      expect(find.byType(FoxIcon), paints..path(strokeWidth: FoxStroke.icon));
    }
  });

  testWidgets('it takes the colour of the text around it, and is never read '
      'out', (tester) async {
    for (final color in [FoxColors.day.ok, FoxColors.day.bad]) {
      await tester.pumpWidget(
        stage(
          DefaultTextStyle(
            style: FoxType.body.copyWith(color: color),
            child: const FoxIcon(FoxGlyph.check),
          ),
        ),
      );
      expect(find.byType(FoxIcon), paints..path(color: color));
    }
    expect(
      find.descendant(
        of: find.byType(FoxIcon),
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
  });
}
