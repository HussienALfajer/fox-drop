import 'dart:convert';
import 'dart:io';

import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// What a painter drew: each path with its paint, as it lands on the screen
// (the canvas's scale applied).
class _Recorder implements Canvas {
  double _scale = 1;
  final List<({Rect bounds, double width, Color color})> strokes = [];

  @override
  void scale(double sx, [double? sy]) => _scale *= sx;

  @override
  void drawPath(Path path, Paint paint) {
    expect(paint.style, PaintingStyle.stroke);
    expect(paint.strokeCap, StrokeCap.round);
    expect(paint.strokeJoin, StrokeJoin.round);
    final b = path.getBounds();
    strokes.add((
      bounds: Rect.fromLTRB(
        b.left * _scale,
        b.top * _scale,
        b.right * _scale,
        b.bottom * _scale,
      ),
      width: paint.strokeWidth * _scale,
      // Paint keeps a colour in float32: compare its 8-bit value.
      color: Color(paint.color.toARGB32()),
    ));
  }

  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

// Pumps `icon` and records what its painter draws at its size.
Future<_Recorder> _paint(
  WidgetTester tester,
  FoxIcon icon, {
  TextDirection direction = TextDirection.ltr,
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      // A theme changed between two pumps takes effect at once.
      themeAnimationDuration: Duration.zero,
      home: Directionality(
        textDirection: direction,
        child: Center(child: icon),
      ),
    ),
  );
  expect(
    find.descendant(of: find.byType(FoxIcon), matching: find.byType(Transform)),
    findsNothing,
  );
  final custom = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(FoxIcon),
      matching: find.byType(CustomPaint),
    ),
  );
  final size = tester.getSize(find.byType(FoxIcon));
  expect(size, Size.square(icon.size));
  final recorder = _Recorder();
  custom.painter!.paint(recorder, size);
  return recorder;
}

void main() {
  test('there are the 18 icons of icons.json, by their Figma names', () {
    final json =
        jsonDecode(
              File('../design-tokens/tokens/icons.json').readAsStringSync(),
            )
            as Map<String, Object?>;
    final names = (json['icons']! as Map<String, Object?>).keys.toSet();
    expect(FoxIcons.all.length, 18);
    expect(FoxIcons.all.keys.toSet(), names);
    expect(FoxIcons.all['chevron-left'], same(FoxIcons.chevronLeft));
  });

  testWidgets('the stroke is stroke/medium on screen at 16 and at 24', (
    tester,
  ) async {
    for (final size in [16.0, 24.0, 40.0]) {
      final drawn = await _paint(tester, FoxIcon(FoxIcons.search, size: size));
      expect(drawn.strokes, hasLength(2));
      for (final stroke in drawn.strokes) {
        expect(stroke.width, closeTo(FoxStroke.strokeMedium, 1e-9));
      }
    }
  });

  testWidgets('the shape scales with the size', (tester) async {
    final at24 = await _paint(tester, const FoxIcon(FoxIcons.plus, size: 24));
    final at16 = await _paint(tester, const FoxIcon(FoxIcons.plus, size: 16));
    // plus: the glyph from 4 to 20 in the 24 grid.
    expect(at24.strokes.first.bounds.left, closeTo(4, 1e-6));
    expect(at16.strokes.first.bounds.left, closeTo(4 * 16 / 24, 1e-6));
  });

  testWidgets('the ember stays at the top right in right to left', (
    tester,
  ) async {
    const icon = FoxIcon(FoxIcons.search, size: 24);
    final ltr = await _paint(tester, icon);
    final rtl = await _paint(tester, icon, direction: TextDirection.rtl);
    final ember = rtl.strokes.last.bounds;
    expect(ember, ltr.strokes.last.bounds);
    expect(rtl.strokes.first.bounds, ltr.strokes.first.bounds);
    expect(ember.center.dx, greaterThan(12));
    expect(ember.center.dy, lessThan(12));
  });

  testWidgets('the default pair is the quiet one of the theme', (tester) async {
    final drawn = await _paint(
      tester,
      const FoxIcon(FoxIcons.heart),
      theme: ThemeData(extensions: const [FoxColors.dark]),
    );
    expect(drawn.strokes.first.color, FoxColors.dark.iconDefault);
    expect(drawn.strokes.last.color, FoxColors.dark.iconBrand);

    final plain = await _paint(tester, const FoxIcon(FoxIcons.heart));
    expect(plain.strokes.first.color, FoxColors.light.iconDefault);
    expect(plain.strokes.last.color, FoxColors.light.iconBrand);
  });

  testWidgets('a pair given is drawn as given, glyph then ember', (
    tester,
  ) async {
    final drawn = await _paint(
      tester,
      FoxIcon(
        FoxIcons.check,
        glyph: FoxColors.light.textOnBrand,
        ember: FoxColors.light.textOnBrand,
      ),
    );
    expect(drawn.strokes.map((stroke) => stroke.color), [
      FoxColors.light.textOnBrand,
      FoxColors.light.textOnBrand,
    ]);
  });
}
