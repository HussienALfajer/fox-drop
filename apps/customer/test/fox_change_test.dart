import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_parts.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_graphics/vector_graphics.dart';

Widget _stage(
  FoxScene scene, {
  String typed = '',
  int refusals = 0,
  AssetBundle? bundle,
  bool still = false,
}) => DefaultAssetBundle(
  bundle: bundle ?? rootBundle,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: SizedBox.square(
          dimension: 340,
          child: Fox(scene: scene, typed: typed, refusals: refusals),
        ),
      ),
    ),
  ),
);

/// How far below his ground the drawing that leaves is; null once it is gone.
double? _leaving(WidgetTester tester, FoxScene scene) {
  final found = find.byKey(ValueKey(('leaving', scene)));
  if (found.evaluate().isEmpty) return null;
  final box = tester.renderObject<RenderBox>(
    find.descendant(of: found, matching: find.byType(Stack)).first,
  );
  return box.localToGlobal(Offset.zero).dy -
      tester.getTopLeft(find.byType(Fox)).dy;
}

double _standing(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(Fox.bodyKey))
    .transform
    .getTranslation()
    .y;

Future<void> _pump(WidgetTester tester, int ms, [void Function()? each]) async {
  for (var spent = 0; spent < ms; spent += 20) {
    await tester.pump(const Duration(milliseconds: 20));
    each?.call();
  }
}

/// Answers from memory, so a drawing takes frames to come only where the test
/// says so.
class _SlowBundle extends CachingAssetBundle {
  _SlowBundle(this.files);

  final Map<String, ByteData> files;

  @override
  Future<ByteData> load(String key) =>
      Future.delayed(const Duration(milliseconds: 40), () => files[key]!);
}

void main() {
  testWidgets('every file of every scene is there and is a drawing', (
    tester,
  ) async {
    for (final scene in FoxScene.values) {
      for (final file in [
        scene.drawing,
        scene.eyesShut,
        for (final part in scene.parts) scene.layer(part),
      ]) {
        final info = await tester.runAsync(
          () => vg.loadPicture(AssetBytesLoader(file), null),
        );
        expect(info!.size, const Size.square(1024), reason: file);
        info.picture.dispose();
      }
    }
  });

  testWidgets('the one who left does not come back for another mistake', (
    tester,
  ) async {
    await tester.pumpWidget(_stage(FoxScene.numberAsk));
    await _pump(tester, 1600);
    await tester.pumpWidget(_stage(FoxScene.offline));
    await _pump(tester, 800);
    expect(_leaving(tester, FoxScene.numberAsk), greaterThan(340));

    await tester.pumpWidget(_stage(FoxScene.offline, refusals: 1));
    await _pump(tester, 1000, () {
      final left = _leaving(tester, FoxScene.numberAsk);
      expect(left ?? 1000, greaterThan(340));
    });
  });

  testWidgets('two quick changes show nobody twice and nobody jumps', (
    tester,
  ) async {
    await tester.pumpWidget(_stage(FoxScene.numberAsk));
    await _pump(tester, 1600);
    await tester.pumpWidget(_stage(FoxScene.offline));
    await _pump(tester, 200);
    // Offline has not come up yet: only the first one is seen, still leaving.
    final before = _leaving(tester, FoxScene.numberAsk)!;
    await tester.pumpWidget(_stage(FoxScene.codeSent));
    expect(_leaving(tester, FoxScene.offline), isNull);
    expect(_leaving(tester, FoxScene.numberAsk), closeTo(before, 1));

    // Offline again, in the middle of the rise of the next one.
    await _pump(tester, 440);
    final half = _standing(tester);
    expect(half, inExclusiveRange(5, 340));
    await tester.pumpWidget(_stage(FoxScene.offline));
    expect(_leaving(tester, FoxScene.codeSent), closeTo(half, 1));
  });

  testWidgets('a mistake while he rises does not bring him up at once', (
    tester,
  ) async {
    await tester.pumpWidget(_stage(FoxScene.numberAsk));
    await _pump(tester, 1600);
    await tester.pumpWidget(_stage(FoxScene.codeSent));
    await _pump(tester, 400);
    final before = _standing(tester);
    expect(before, greaterThan(100));
    await tester.pumpWidget(_stage(FoxScene.codeWrong));
    expect(_standing(tester), closeTo(before, 1));
    await _pump(tester, 1900);
    expect(_standing(tester), 0);
  });

  for (final still in [false, true]) {
    testWidgets('what he holds stays in place at the same mistake again'
        '${still ? ', without movement' : ''}', (tester) async {
      double held() => tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byKey(Fox.bodyKey),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((paint) => paint.painter)
          .whereType<FoxTypedPainter>()
          .single
          .held!
          .value;

      await tester.pumpWidget(_stage(FoxScene.numberAsk, still: still));
      await _pump(tester, 1600);
      await tester.pumpWidget(_stage(FoxScene.numberShort, still: still));
      await _pump(tester, 1600);
      expect(held(), double.infinity);

      await tester.pumpWidget(
        _stage(FoxScene.numberShort, refusals: 1, still: still),
      );
      expect(held(), double.infinity);
      await _pump(tester, 600, () => expect(held(), double.infinity));
    });
  }

  testWidgets('he never leaves an empty stage when he changes in place', (
    tester,
  ) async {
    final files = <String, ByteData>{};
    await tester.runAsync(() async {
      for (final scene in FoxScene.values) {
        for (final file in [
          scene.drawing,
          scene.eyesShut,
          for (final part in scene.parts) scene.layer(part),
        ]) {
          files[file] = await rootBundle.load(file);
        }
      }
    });
    final bundle = _SlowBundle(files);
    bool shown() => find
        .descendant(
          of: find.byKey(Fox.drawingKey),
          matching: find.byType(FittedBox),
        )
        .evaluate()
        .isNotEmpty;

    await tester.pumpWidget(_stage(FoxScene.numberAsk, bundle: bundle));
    await _pump(tester, 2000);
    expect(shown(), isTrue);
    for (final next in [
      FoxScene.numberShort,
      FoxScene.numberAsk,
      FoxScene.numberNotOnWhatsapp,
    ]) {
      await tester.pumpWidget(_stage(next, bundle: bundle));
      await tester.pump();
      expect(shown(), isTrue, reason: next.name);
      await _pump(tester, 500);
    }
  });
}
