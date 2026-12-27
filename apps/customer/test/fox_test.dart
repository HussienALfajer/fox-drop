import 'dart:io';

import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

Widget _stage(
  FoxScene scene, {
  String typed = '',
  int refusals = 0,
  double size = 236,
  bool reducedMotion = false,
  bool hidden = false,
}) => MediaQuery(
  data: MediaQueryData(disableAnimations: reducedMotion),
  child: Directionality(
    textDirection: TextDirection.rtl,
    child: TickerMode(
      enabled: !hidden,
      child: Center(
        child: SizedBox.square(
          dimension: size,
          child: Fox(scene: scene, typed: typed, refusals: refusals),
        ),
      ),
    ),
  ),
);

/// Whether his drawing has come and is on the stage.
bool _drawn() => find
    .descendant(
      of: find.byKey(Fox.drawingKey),
      matching: find.byType(FittedBox),
    )
    .evaluate()
    .isNotEmpty;

/// Waits until his drawing is there: it loads outside the test's clock.
Future<void> _load(WidgetTester tester) async {
  final waited = Stopwatch()..start();
  while (!_drawn()) {
    if (waited.elapsed > const Duration(seconds: 20)) {
      fail('his drawing never came');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
}

/// Runs the clock until nothing asks for a frame, and says for how long.
Future<Duration> _rest(WidgetTester tester) async {
  const step = Duration(milliseconds: 20);
  var spent = Duration.zero;
  while (tester.binding.transientCallbackCount > 0) {
    await tester.pump(step);
    spent += step;
    if (spent > const Duration(seconds: 5)) fail('he never rests');
  }
  return spent;
}

bool _shut(WidgetTester tester) => tester
    .widget<Visibility>(find.byKey(Fox.shutKey, skipOffstage: false))
    .visible;

/// Where the whole of him stands now.
Matrix4 _body(WidgetTester tester) =>
    tester.widget<Transform>(find.byKey(Fox.bodyKey)).transform;

/// What was recorded when his drawing was last painted.
Object _picture(WidgetTester tester) {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(Fox.drawingKey),
  );
  Layer? layer = boundary.debugLayer;
  while (layer is ContainerLayer) {
    layer = layer.firstChild;
  }
  return (layer! as PictureLayer).picture!;
}

void main() {
  testWidgets('each scene shows its own drawing', (tester) async {
    for (final scene in FoxScene.values.where((scene) => !scene.awaited)) {
      await tester.pumpWidget(_stage(scene));
      await _load(tester);
      await _rest(tester);
      expect(tester.takeException(), isNull, reason: scene.name);
      expect(find.byKey(ValueKey(scene)), findsOneWidget, reason: scene.name);
    }
  });

  testWidgets('a scene whose drawing is still awaited shows nothing, and only '
      'such a scene does', (tester) async {
    for (final scene in FoxScene.values.where((scene) => scene.awaited)) {
      expect(File(scene.drawing).existsSync(), isFalse, reason: scene.name);
      await tester.pumpWidget(_stage(scene));
      await _rest(tester);
      expect(tester.takeException(), isNull, reason: scene.name);
      expect(find.byType(VectorGraphic), findsNothing, reason: scene.name);
    }
  });

  testWidgets('a scene without shut eyes never tries to blink', (tester) async {
    await tester.pumpWidget(_stage(FoxScene.locate));
    await _load(tester);
    await _rest(tester);
    expect(find.byKey(Fox.shutKey, skipOffstage: false), findsNothing);
    // The clock alone goes on: a blink would ask for a frame.
    await tester.binding.delayed(const Duration(seconds: 20));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('on the home one scene leaves the stage to the next', (
    tester,
  ) async {
    await tester.pumpWidget(_stage(FoxScene.locate));
    await _load(tester);
    await _rest(tester);
    await tester.pumpWidget(_stage(FoxScene.outsideZone));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byKey(const ValueKey(('leaving', FoxScene.locate))),
      findsOneWidget,
    );
    expect(_body(tester).getTranslation().y, greaterThan(0));
    await _load(tester);
    expect(await _rest(tester), lessThan(const Duration(seconds: 2)));
    expect(
      find.byKey(const ValueKey(('leaving', FoxScene.locate))),
      findsNothing,
    );
    expect(_body(tester).isIdentity(), isTrue);
  });

  testWidgets('each thing that happens moves him once, under two seconds', (
    tester,
  ) async {
    await tester.pumpWidget(_stage(FoxScene.numberAsk));
    await _load(tester);
    expect(await _rest(tester), lessThan(const Duration(seconds: 2)));

    for (final event in [
      _stage(FoxScene.numberAsk, typed: '944123456'),
      _stage(FoxScene.numberShort, typed: '944'),
      _stage(FoxScene.numberShort, typed: '944', refusals: 1),
      _stage(FoxScene.offline, refusals: 1),
      _stage(FoxScene.codeSent, refusals: 1),
      _stage(FoxScene.codeSent, typed: '4', refusals: 1),
    ]) {
      await tester.pumpWidget(event);
      final spent = await _rest(tester);
      expect(spent, greaterThan(const Duration(milliseconds: 100)));
      expect(spent, lessThan(const Duration(seconds: 2)));
      expect(_body(tester).isIdentity(), isTrue);
    }
  });

  testWidgets('at rest he only blinks', (tester) async {
    await tester.pumpWidget(_stage(FoxScene.numberAsk));
    await _load(tester);
    await _rest(tester);
    var blinks = 0;
    var was = false;
    for (var i = 0; i < 400; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.binding.transientCallbackCount, 0);
      expect(_body(tester).isIdentity(), isTrue);
      final shut = _shut(tester);
      if (shut && !was) blinks++;
      was = shut;
    }
    expect(blinks, inInclusiveRange(4, 9));
  });

  testWidgets('he stops blinking while his screen is hidden', (tester) async {
    await tester.pumpWidget(_stage(FoxScene.numberAsk));
    await _load(tester);
    await _rest(tester);
    await tester.pumpWidget(_stage(FoxScene.numberAsk, hidden: true));
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(_shut(tester), isFalse);
    }
  });

  testWidgets('with reduced motion he stands still, in the right state', (
    tester,
  ) async {
    await tester.pumpWidget(_stage(FoxScene.numberAsk, reducedMotion: true));
    await _load(tester);
    await tester.pumpWidget(
      _stage(FoxScene.codeWrong, typed: '482911', reducedMotion: true),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey(FoxScene.codeWrong)), findsOneWidget);
    expect(find.byKey(const ValueKey(FoxScene.numberAsk)), findsNothing);
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.binding.transientCallbackCount, 0);
      expect(_body(tester).isIdentity(), isTrue);
      expect(_shut(tester), isFalse);
    }
  });

  testWidgets('he is drawn once: moving and resizing him redraws nothing', (
    tester,
  ) async {
    await tester.pumpWidget(_stage(FoxScene.numberAsk));
    await _load(tester);
    await _rest(tester);
    final drawn = _picture(tester);

    await tester.pumpWidget(_stage(FoxScene.numberAsk, refusals: 1));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(_picture(tester), same(drawn));
    }
    await _rest(tester);
    for (final size in [220.0, 180.0, 120.0]) {
      await tester.pumpWidget(
        _stage(FoxScene.numberAsk, refusals: 1, size: size),
      );
      expect(_picture(tester), same(drawn));
    }
  });

  testWidgets('by night only the lost waves change colour', (tester) async {
    int recoloured() => tester
        .widgetList<VectorGraphic>(find.byType(VectorGraphic))
        .where((layer) => layer.colorFilter != null)
        .length;
    for (final (scene, brightness, waves) in [
      (FoxScene.offline, Brightness.light, 0),
      (FoxScene.offline, Brightness.dark, 3),
      (FoxScene.codeWrong, Brightness.dark, 0),
    ]) {
      await tester.pumpWidget(
        Theme(
          key: UniqueKey(),
          data: ThemeData(brightness: brightness),
          child: _stage(scene),
        ),
      );
      await _load(tester);
      expect(recoloured(), waves, reason: '$scene, $brightness');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('no timer stays after he is gone', (tester) async {
    await tester.pumpWidget(_stage(FoxScene.codeSent));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(_stage(FoxScene.offline));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
  });
}
