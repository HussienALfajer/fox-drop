import 'dart:ui' show Tristate;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _places = <FoxNavPlace>[
  (glyph: FoxGlyph.pin, label: 'الرئيسية'),
  (glyph: FoxGlyph.search, label: 'البحث'),
  (glyph: FoxGlyph.bag, label: 'طلباتي'),
  (glyph: FoxGlyph.heart, label: 'حسابي'),
];

Key _key(int place) => ValueKey('place-$place');

/// The bar at the bottom of a phone, as an app shows it.
class _Phone extends StatefulWidget {
  const _Phone({this.pressed});

  final List<int>? pressed;

  @override
  State<_Phone> createState() => _PhoneState();
}

class _PhoneState extends State<_Phone> {
  int _chosen = 0;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: FoxNavBar(
      places: _places,
      chosen: _chosen,
      keyOf: _key,
      onChosen: (n) {
        widget.pressed?.add(n);
        setState(() => _chosen = n);
      },
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool reducedMotion = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: foxTheme(FoxApp.customer, Brightness.light),
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reducedMotion,
        ),
        child: Directionality(textDirection: TextDirection.rtl, child: page!),
      ),
      home: Scaffold(body: child),
    ),
  );
}

/// The ball: the one shape in its colour, or on its way to the ember's.
RenderBox _ball(WidgetTester tester) {
  final box = find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        switch (widget.decoration) {
          BoxDecoration(:final color?, boxShadow: null, border: null) =>
            color != FoxColors.day.surface,
          _ => false,
        },
  );
  return tester.renderObject<RenderBox>(box);
}

Rect _ballRect(WidgetTester tester) {
  final box = _ball(tester);
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

double _middle(WidgetTester tester, int place) =>
    tester.getCenter(find.byKey(_key(place))).dx;

void main() {
  foxGolden(
    'nav_bar',
    () => [
      for (var chosen = 0; chosen < _places.length; chosen++)
        // The picture's own height is no phone's.
        MediaQuery(
          data: const MediaQueryData(
            size: Size(600, 844),
            disableAnimations: true,
          ),
          child: FoxNavBar(places: _places, chosen: chosen, onChosen: (_) {}),
        ),
    ],
  );

  testWidgets('the first stands apart at the start, the others follow it', (
    tester,
  ) async {
    await _pump(tester, const _Phone());
    final rects = [
      for (var n = 0; n < 4; n++) tester.getRect(find.byKey(_key(n))),
    ];
    // Right to left: the first is at the right.
    expect(rects[0].right, 390 - FoxSpace.lg);
    expect(rects[3].left, FoxSpace.lg);
    expect(rects[0].left - rects[1].right, FoxSpace.sm);
    expect(rects[1].left, moreOrLessEquals(rects[2].right));
    expect(_ballRect(tester).center.dx, moreOrLessEquals(_middle(tester, 0)));
  });

  testWidgets('every place is at least 48 on a small phone, with large text', (
    tester,
  ) async {
    await _pump(
      tester,
      const _Phone(),
      size: const Size(360, 640),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
    for (var n = 0; n < 4; n++) {
      final size = tester.getSize(find.byKey(_key(n)));
      expect(size.shortestSide, greaterThanOrEqualTo(FoxSize.touch));
    }
  });

  testWidgets('a screen reader hears a tab, its place and the chosen one', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final pressed = <int>[];
    await _pump(tester, _Phone(pressed: pressed));
    for (final (n, place) in _places.indexed) {
      final node = tester.getSemantics(find.bySemanticsLabel(place.label));
      expect(node.role, SemanticsRole.tab);
      expect(node.value, contains('${n + 1}'));
      expect(node.value, contains('4'));
      expect(
        node.flagsCollection.isSelected,
        n == 0 ? Tristate.isTrue : Tristate.isFalse,
      );
    }
    tester.semantics.tap(find.semantics.byLabel('طلباتي'));
    await tester.pumpAndSettle();
    expect(pressed, [2]);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('طلباتي'))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    semantics.dispose();
  });

  testWidgets('the ball closes to an ember, flies over and opens there', (
    tester,
  ) async {
    await _pump(tester, const _Phone());
    final whole = _ballRect(tester);
    await tester.tap(find.byKey(_key(3)));
    await tester.pump();
    await tester.pump(FoxMotion.close * 0.4);
    final flying = _ballRect(tester);
    expect(flying.width, lessThan(whole.width / 3));
    expect(flying.center.dy, lessThan(whole.center.dy - 6));
    expect(flying.center.dx, lessThan(_middle(tester, 0)));
    expect(flying.center.dx, greaterThan(_middle(tester, 3)));
    await tester.pumpAndSettle();
    final there = _ballRect(tester);
    expect(there.center.dx, moreOrLessEquals(_middle(tester, 3)));
    expect(there.size, whole.size);
  });

  testWidgets('pressed again on its way, it goes on from where it is', (
    tester,
  ) async {
    await _pump(tester, const _Phone());
    for (final next in [3, 1, 2, 0, 2]) {
      await tester.tap(find.byKey(_key(next)));
      final before = _ballRect(tester);
      await tester.pump();
      final after = _ballRect(tester);
      expect((after.center - before.center).distance, lessThan(0.5));
      expect(after.width, moreOrLessEquals(before.width, epsilon: 0.5));
      await tester.pump(const Duration(milliseconds: 130));
    }
    await tester.pumpAndSettle();
    expect(_ballRect(tester).center.dx, moreOrLessEquals(_middle(tester, 2)));
  });

  testWidgets('with reduced motion it is there at once', (tester) async {
    await _pump(tester, const _Phone(), reducedMotion: true);
    await tester.tap(find.byKey(_key(2)));
    await tester.pump();
    expect(_ballRect(tester).center.dx, moreOrLessEquals(_middle(tester, 2)));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the chosen one can be pressed again', (tester) async {
    final pressed = <int>[];
    await _pump(tester, _Phone(pressed: pressed));
    await tester.tap(find.byKey(_key(0)));
    await tester.pumpAndSettle();
    expect(pressed, [0]);
  });
}
