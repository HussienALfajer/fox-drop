import 'dart:io';

import 'package:customer/src/food/food_art.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

const _codes = [
  'shawarma',
  'burger',
  'kebab',
  'pizza',
  'falafel',
  'knafeh',
  'chicken',
  'juice',
];

Widget _stage(Widget child, {bool still = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: still),
  child: Directionality(
    textDirection: TextDirection.rtl,
    child: Center(child: SizedBox.square(dimension: 54, child: child)),
  ),
);

/// Every movement on the stage now, from the whole down to the parts, by name.
List<(String, Matrix4)> _moves(WidgetTester tester) => [
  for (final moved in tester.widgetList<Transform>(
    find.byWidgetPredicate(
      (widget) => widget is Transform && widget.key is ValueKey<String>,
    ),
  ))
    ((moved.key! as ValueKey<String>).value, moved.transform),
];

bool _atRest(WidgetTester tester) =>
    _moves(tester).every((move) => move.$2.isIdentity());

/// Runs the clock until nothing asks for a frame, and says for how long.
Future<int> _rest(WidgetTester tester) async {
  var ms = 0;
  while (tester.binding.transientCallbackCount > 0) {
    await tester.pump(const Duration(milliseconds: 10));
    ms += 10;
    if (ms > 5000) fail('it never rests');
  }
  return ms;
}

void main() {
  testWidgets('every layer is there, is a drawing, and is shown by its food', (
    tester,
  ) async {
    final shown = <String>{};
    for (final code in _codes) {
      await tester.pumpWidget(_stage(FoodArt(code: code)));
      for (final layer in tester.widgetList<VectorGraphic>(
        find.byType(VectorGraphic),
      )) {
        final file = (layer.loader as AssetBytesLoader).assetName;
        final info = await tester.runAsync(
          () => vg.loadPicture(AssetBytesLoader(file), null),
        );
        expect(info!.size, const Size.square(120), reason: file);
        info.picture.dispose();
        shown.add(file);
      }
    }
    expect(
      shown,
      Directory('assets/food')
          .listSync()
          .map((file) => 'assets/food/${file.uri.pathSegments.last}')
          .toSet(),
    );
  });

  testWidgets('a press plays its movement once, under a second, to rest', (
    tester,
  ) async {
    for (final code in _codes) {
      await tester.pumpWidget(_stage(FoodArt(code: code)));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0, reason: code);
      expect(_atRest(tester), isTrue, reason: code);

      await tester.pumpWidget(_stage(FoodArt(code: code, plays: 1)));
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(milliseconds: 330));
      expect(_atRest(tester), isFalse, reason: code);
      expect(await _rest(tester), lessThan(670), reason: code);
      expect(_atRest(tester), isTrue, reason: code);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('it moves without a jump, and a press in the middle neither '
      'breaks nor begins it again', (tester) async {
    for (final code in _codes) {
      await tester.pumpWidget(_stage(FoodArt(code: code)));
      await tester.pumpWidget(_stage(FoodArt(code: code, plays: 1)));
      await tester.pump(const Duration(milliseconds: 1));
      var before = _moves(tester);
      for (var ms = 0; ms < 900; ms += 4) {
        if (ms == 300) {
          await tester.pumpWidget(_stage(FoodArt(code: code, plays: 2)));
        }
        await tester.pump(const Duration(milliseconds: 4));
        final now = _moves(tester);
        for (var i = 0; i < now.length; i++) {
          final (name, move) = now[i];
          // The bubbles go under and rise again, and the slice, which is the
          // same upside down, ends turned by half: nobody sees either.
          if (name.startsWith('bubble') || name == 'slice') continue;
          const at = Offset(60, 0);
          final apart =
              MatrixUtils.transformPoint(move, at) -
              MatrixUtils.transformPoint(before[i].$2, at);
          expect(apart.distance, lessThan(3), reason: '$code, $name at $ms');
        }
        before = now;
      }
      expect(tester.binding.transientCallbackCount, 0, reason: code);
      expect(_atRest(tester), isTrue, reason: code);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a food the app has no drawing of takes one small hop, picture '
      'and all', (tester) async {
    const picture = ColoredBox(key: ValueKey('picture'), color: Colors.red);
    for (final code in ['sushi', null]) {
      Widget art(int plays) =>
          _stage(FoodArt(code: code, plays: plays, picture: picture));
      await tester.pumpWidget(art(0));
      expect(find.byType(VectorGraphic), findsNothing);
      final rest = tester.getRect(find.byKey(const ValueKey('picture')));
      expect(rest.size, const Size.square(54));

      await tester.pumpWidget(art(1));
      await tester.pump(const Duration(milliseconds: 1));
      var highest = 0.0;
      var ms = 0;
      while (tester.binding.transientCallbackCount > 0) {
        await tester.pump(const Duration(milliseconds: 10));
        final now = tester.getRect(find.byKey(const ValueKey('picture')));
        if (rest.top - now.top > highest) highest = rest.top - now.top;
        ms += 10;
      }
      expect(highest, inInclusiveRange(2, 8));
      expect(ms, lessThan(1000));
      expect(tester.getRect(find.byKey(const ValueKey('picture'))), rest);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('all of them is a mix of four, which move one after another', (
    tester,
  ) async {
    await tester.pumpWidget(_stage(const FoodMix()));
    expect(find.byType(FoodArt), findsNWidgets(4));
    await tester.pumpWidget(_stage(const FoodMix(plays: 1)));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 40));
    expect(_atRest(tester), isFalse);
    expect(await _rest(tester), lessThan(960));
    expect(_atRest(tester), isTrue);
  });

  testWidgets('with reduced motion nothing plays', (tester) async {
    for (final plays in [0, 1]) {
      await tester.pumpWidget(
        _stage(
          Column(
            children: [
              Expanded(
                child: FoodArt(code: 'pizza', plays: plays),
              ),
              Expanded(child: FoodMix(plays: plays)),
            ],
          ),
          still: true,
        ),
      );
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      expect(_atRest(tester), isTrue);
    }
  });

  testWidgets('another food in its place is at rest', (tester) async {
    await tester.pumpWidget(_stage(const FoodArt(code: 'pizza')));
    await tester.pumpWidget(_stage(const FoodArt(code: 'pizza', plays: 1)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(_stage(const FoodArt(code: 'juice', plays: 1)));
    await tester.pump();
    expect(_atRest(tester), isTrue);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
