import 'dart:ui' as ui;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// How strong the mark is on each line of its picture, from its top to its
/// bottom: the strongest ink found there, from 0 to 255.
Future<List<int>> _strength(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('picture')),
  );
  final (width, bytes) = (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return (image.width, bytes!);
  }))!;
  return [
    for (var row = 0; row < bytes.lengthInBytes ~/ (4 * width); row++)
      [
        for (var x = 0; x < width; x++)
          bytes.getUint8((row * width + x) * 4 + 3),
      ].reduce((a, b) => a > b ? a : b),
  ];
}

Widget _picture(Widget loader, {bool reducedMotion = false}) => stage(
  Center(
    child: RepaintBoundary(key: const ValueKey('picture'), child: loader),
  ),
  reducedMotion: reducedMotion,
);

void main() {
  foxGolden(
    'loader',
    () => [
      for (final full in [0.0, 0.35, 0.7, 1.0])
        Row(
          spacing: FoxSpace.lg,
          children: [
            FoxLoader(label: 'جارٍ التحميل', pulled: full),
            FoxLoader(
              label: 'جارٍ التحميل',
              pulled: full,
              width: FoxSize.touch,
            ),
          ],
        ),
      const FoxLoader(label: 'جارٍ التحميل', width: FoxSize.touch),
    ],
  );

  testWidgets('the mark is faint, and fills with its colour from below', (
    tester,
  ) async {
    for (final full in [0.0, 0.5, 1.0]) {
      await tester.pumpWidget(
        _picture(FoxLoader(label: 'جارٍ', pulled: full, width: FoxSize.tileLg)),
      );
      final rows = await _strength(tester);
      final edge = (rows.length * (1 - full)).round();
      for (final (row, ink) in rows.indexed) {
        // The line of the level itself is half and half, and so is the point.
        if ((row - edge).abs() < 2 || row < 2 || row > rows.length - 9) {
          continue;
        }
        expect(
          ink,
          row > edge ? 255 : inInclusiveRange(20, 120),
          reason: 'row $row of ${rows.length}, $full full',
        );
      }
    }
  });

  testWidgets('by itself it fills, fades, and fills again, without a jump', (
    tester,
  ) async {
    await tester.pumpWidget(
      _picture(const FoxLoader(label: 'جارٍ', width: FoxSize.touch)),
    );
    var was = await _strength(tester);
    var rises = 0;
    var rising = false;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 80));
      final now = await _strength(tester);
      final bottom = now[now.length - 4];
      final before = was[was.length - 4];
      if (bottom > before + 20 && !rising) rises++;
      rising = bottom > before;
      // It fades: what was whole is never gone in one step.
      expect(before - bottom, lessThan(120));
      was = now;
    }
    expect(rises, greaterThanOrEqualTo(2));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('it is never under 24 wide, and keeps the shape of the mark', (
    tester,
  ) async {
    for (final width in [8.0, FoxSize.icon, FoxSize.touch]) {
      await tester.pumpWidget(
        stage(
          Center(
            child: FoxLoader(label: 'جارٍ', width: width),
          ),
        ),
      );
      final size = tester.getSize(find.byType(FoxLoader));
      expect(size.width, width < FoxSize.icon ? FoxSize.icon : width);
      expect(size.height / size.width, closeTo(1661 / 1253, 0.01));
    }
  });

  testWidgets('it is orange by day and by night, or the colour it is given', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        stage(
          const FoxLoader(label: 'جارٍ', pulled: 1),
          brightness: brightness,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byType(FoxLoader),
        paints
          ..path()
          ..path(color: FoxColors.day.action),
      );
    }
    await tester.pumpWidget(
      stage(FoxLoader(label: 'جارٍ', pulled: 1, color: FoxColors.day.onAction)),
    );
    expect(
      find.byType(FoxLoader),
      paints
        ..path()
        ..path(color: FoxColors.day.onAction),
    );
  });

  testWidgets('with reduced motion the mark stays whole and only its strength '
      'changes, slowly', (tester) async {
    await tester.pumpWidget(
      _picture(
        const FoxLoader(label: 'جارٍ', width: FoxSize.touch),
        reducedMotion: true,
      ),
    );
    final seen = <int>{};
    var before = -1;
    for (var i = 0; i < 40; i++) {
      final rows = await _strength(tester);
      final ink = rows.sublist(4, rows.length - 4);
      final strongest = ink.reduce((a, b) => a > b ? a : b);
      // Each line holds the edge of a shape, softened, so a little is allowed.
      expect(ink, everyElement(greaterThan(strongest * 0.8)));
      if (before >= 0) expect((strongest - before).abs(), lessThan(30));
      before = strongest;
      seen.add(strongest);
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(seen.length, greaterThan(5));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a screen reader hears what is awaited, never the picture', (
    tester,
  ) async {
    await tester.pumpWidget(stage(const FoxLoader(label: 'جارٍ التحميل')));
    expect(find.bySemanticsLabel('جارٍ التحميل'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pulled, it follows the finger and asks for no frame; let go, '
      'it goes on by itself', (tester) async {
    await tester.pumpWidget(stage(const FoxLoader(label: 'جارٍ', pulled: 0.4)));
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(stage(const FoxLoader(label: 'جارٍ')));
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    // From the full mark: a finger's width of time later nothing has faded.
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byType(FoxLoader),
      paints
        ..path()
        ..clipRect()
        ..path(color: FoxColors.day.action),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('it stops while its screen is covered', (tester) async {
    Widget covered({required bool covered}) => stage(
      TickerMode(
        enabled: !covered,
        child: const FoxLoader(label: 'جارٍ'),
      ),
    );
    await tester.pumpWidget(covered(covered: false));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(covered(covered: true));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });
}
