import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_board.dart';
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
  FoxBoard? board,
  double size = 340,
}) => DefaultAssetBundle(
  bundle: bundle ?? rootBundle,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: still),
    child: Directionality(
      textDirection: TextDirection.rtl,
      child: Center(
        child: SizedBox.square(
          dimension: size,
          child: Fox(
            scene: scene,
            typed: typed,
            refusals: refusals,
            board: board,
          ),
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
        if (!scene.awaited) scene.drawing,
        if (scene.blinks) scene.eyesShut,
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

  group('with his board', () {
    const asking = FoxBoard(ask: 'اسمك؟');
    const named = FoxBoard(ask: 'اسمك؟', first: 'ليان', last: 'الحلبي');

    FoxBoardPainter? board(WidgetTester tester) => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byKey(Fox.bodyKey),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((paint) => paint.painter)
        .whereType<FoxBoardPainter>()
        .singleOrNull;

    double aside(WidgetTester tester) => tester
        .widget<Transform>(find.byKey(Fox.bodyKey))
        .transform
        .getTranslation()
        .x
        .abs();

    testWidgets('a refusal shakes him where he stands, and he keeps it', (
      tester,
    ) async {
      await tester.pumpWidget(_stage(FoxScene.detailsAsk, board: asking));
      await _pump(tester, 1600);
      await tester.pumpWidget(_stage(FoxScene.detailsMissing, board: asking));
      expect(_leaving(tester, FoxScene.detailsAsk), isNull);
      var most = 0.0;
      await _pump(tester, 1200, () {
        final now = aside(tester);
        if (now > most) most = now;
        expect(board(tester), isNotNull);
      });
      expect(most, greaterThan(3));

      // The same mistake again.
      await tester.pumpWidget(
        _stage(FoxScene.detailsMissing, board: asking, refusals: 1),
      );
      await _pump(tester, 100);
      expect(aside(tester), greaterThan(0));
      await _pump(tester, 1000);

      await tester.pumpWidget(_stage(FoxScene.detailsAsk, board: named));
      expect(_leaving(tester, FoxScene.detailsMissing), isNull);
      await _pump(tester, 100);
      expect(_standing(tester), isNot(0));
      expect(aside(tester), 0);
    });

    testWidgets('nothing moves as each letter is typed', (tester) async {
      await tester.pumpWidget(_stage(FoxScene.detailsAsk, board: asking));
      await _pump(tester, 1600);
      for (final first in ['ل', 'لي', 'ليا', 'ليان']) {
        await tester.pumpWidget(
          _stage(
            FoxScene.detailsAsk,
            board: FoxBoard(ask: 'اسمك؟', first: first),
          ),
        );
        await tester.pump();
        expect(tester.binding.transientCallbackCount, 0);
        expect(board(tester)!.board.first, first);
      }
    });

    testWidgets('without an answer another drawing takes the stage, and it '
        'holds no board', (tester) async {
      await tester.pumpWidget(_stage(FoxScene.detailsAsk, board: named));
      await _pump(tester, 1600);
      await tester.pumpWidget(_stage(FoxScene.offline, board: named));
      expect(_leaving(tester, FoxScene.detailsAsk), isNotNull);
      expect(board(tester), isNull);
      await _pump(tester, 1600);
    });

    testWidgets('the last name needs him to be 130 high', (tester) async {
      for (final (size, small) in [(130.0, false), (129.0, true)]) {
        await tester.pumpWidget(
          _stage(FoxScene.detailsAsk, board: named, size: size),
        );
        await _pump(tester, 1600);
        expect(board(tester)!.small, small);
      }
    });

    testWidgets('with reduced motion he only changes', (tester) async {
      await tester.pumpWidget(
        _stage(FoxScene.detailsAsk, board: asking, still: true),
      );
      await tester.pump();
      await tester.pumpWidget(
        _stage(FoxScene.detailsMissing, board: asking, still: true),
      );
      await _pump(tester, 600, () {
        expect(tester.binding.transientCallbackCount, 0);
        expect(aside(tester), 0);
      });
    });
  });

  testWidgets('he never leaves an empty stage when he changes in place', (
    tester,
  ) async {
    final files = <String, ByteData>{};
    await tester.runAsync(() async {
      for (final scene in FoxScene.values) {
        for (final file in [
          if (!scene.awaited) scene.drawing,
          if (scene.blinks) scene.eyesShut,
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
