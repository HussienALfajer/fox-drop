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
    for (final glyph in FoxGlyph.values.where((glyph) => !glyph.solid)) {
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

  testWidgets(
    'the star is filled with the ember at every size, or with the one '
    'colour where the ember is refused',
    (tester) async {
      final colors = FoxColors.day;
      for (final (icon, color) in [
        (const FoxIcon(FoxGlyph.star), colors.action),
        (const FoxIcon(FoxGlyph.star, size: FoxSize.iconSm), colors.action),
        (
          FoxIcon(FoxGlyph.star, color: colors.text2, ember: false),
          colors.text2,
        ),
      ]) {
        await tester.pumpWidget(stage(icon));
        expect(
          find.byType(FoxIcon),
          paints..path(color: color, style: PaintingStyle.fill),
        );
      }
    },
  );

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
    /// The first and the last point of each stroke.
    List<(String, String)> ends(String data) => [
      for (final stroke in data.split('M ').skip(1))
        if (stroke.trim().split(' ') case [
          final x,
          final y,
          ...,
          final u,
          final v,
        ])
          ('$x $y', '$u $v'),
    ];
    for (final glyph in _things.where((glyph) => glyph.gap.isNotEmpty)) {
      final (start, end) = ends(glyph.ember!).single;
      final [first, second] = ends(glyph.gap);
      expect((first.$1, second.$1), (start, end), reason: glyph.name);
      final line = ends(glyph.line).expand((stroke) => [stroke.$1, stroke.$2]);
      expect(line, containsAll([first.$2, second.$2]), reason: glyph.name);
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
