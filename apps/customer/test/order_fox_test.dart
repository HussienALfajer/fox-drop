import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_head.dart';
import 'package:customer/src/fox/fox_parts.dart';
import 'package:customer/src/fox/order_fox.dart';
import 'package:customer/src/fox/order_motion.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';
import 'package:vector_graphics_compiler/vector_graphics_compiler.dart'
    show encodeSvg;

const _names = {
  OrderStage.waiting: 'waiting',
  OrderStage.cooking: 'cooking',
  OrderStage.ready: 'ready',
  OrderStage.riding: 'riding',
  OrderStage.atDoor: 'at-door',
};

Widget _stage(
  Widget child, {
  bool still = false,
  Brightness brightness = Brightness.light,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: ThemeData(brightness: brightness),
  builder: (context, page) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: still),
    child: page!,
  ),
  home: Center(child: child),
);

Widget _fox(OrderStage stage) =>
    SizedBox.square(dimension: 276, child: OrderFox(stage));

/// Waits until every drawing has come: they load outside the test's clock.
Future<void> _load(WidgetTester tester) async {
  final waited = Stopwatch()..start();
  bool come() => find
      .byType(VectorGraphic)
      .evaluate()
      .every(
        (drawing) => find
            .descendant(
              of: find.byElementPredicate((element) => element == drawing),
              matching: find.byType(FittedBox),
            )
            .evaluate()
            .isNotEmpty,
      );
  while (!come()) {
    if (waited.elapsed > const Duration(seconds: 20)) {
      fail('a drawing never came');
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
}

/// Whether he asks for a frame, once the rest between two of them is over.
Future<bool> _asks(WidgetTester tester) async {
  await tester.binding.delayed(const Duration(milliseconds: 10));
  return tester.binding.transientCallbackCount > 0;
}

Future<ByteData> _picture(WidgetTester tester, Key key) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  return (await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    return image.toByteData(format: ui.ImageByteFormat.rawRgba);
  }))!;
}

/// A drawing of `docs/brand/`, compiled as the app's are.
class _Source extends BytesLoader {
  const _Source(this.file);

  final String file;

  @override
  Future<ByteData> loadBytes(BuildContext? context) async =>
      ByteData.sublistView(
        encodeSvg(
          xml: File(file).readAsStringSync(),
          debugName: file,
          enableMaskingOptimizer: false,
          enableClippingOptimizer: false,
          enableOverdrawOptimizer: false,
        ),
      );
}

class _Whole extends CustomPainter {
  _Whole(this.drawing);

  final PictureInfo drawing;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..scale(size.width / drawing.size.width)
    ..drawPicture(drawing.picture);

  @override
  bool shouldRepaint(_Whole old) => false;
}

void main() {
  testWidgets('every layer and every head is there and is a drawing', (
    tester,
  ) async {
    final files = [
      for (final stage in OrderStage.values) ...[
        for (final (name, _) in stage.layers) stage.layer(name),
        FoxHead.fileOf(stage.head),
      ],
      // Those of the cart's bar too.
      for (final face in FoxFace.values) FoxHead.fileOf(face),
    ];
    for (final file in files) {
      final info = await tester.runAsync(
        () => vg.loadPicture(AssetBytesLoader(file), null),
      );
      expect(
        info!.size,
        Size.square(file.contains('head-') ? 512 : 552),
        reason: file,
      );
      info.picture.dispose();
    }
    expect(
      files.toSet(),
      Directory('assets/fox')
          .listSync()
          .map((file) => 'assets/fox/${file.uri.pathSegments.last}')
          .where((file) => file.contains(RegExp('/(order|head)-')))
          .toSet(),
      reason: 'a layer or a head that nothing shows',
    );
  });

  testWidgets('at rest the parts together are the drawing', (tester) async {
    for (final stage in OrderStage.values) {
      Future<ByteData> seen(Widget child) async {
        await tester.pumpWidget(
          _stage(
            RepaintBoundary(
              key: const ValueKey('picture'),
              child: ColoredBox(
                color: const Color(0xFFFFDDBF),
                child: SizedBox.square(dimension: 276, child: child),
              ),
            ),
            still: true,
          ),
        );
        await _load(tester);
        expect(tester.takeException(), isNull);
        return _picture(tester, const ValueKey('picture'));
      }

      final file =
          '../../docs/brand/character/order-stages/'
          'fox-order-${_names[stage]}.svg';
      final drawing = (await tester.runAsync(
        () => vg.loadPicture(_Source(file), null),
      ))!;
      final whole = await seen(
        FittedBox(
          child: SizedBox.square(
            dimension: 340,
            child: CustomPaint(painter: _Whole(drawing)),
          ),
        ),
      );
      final parts = await seen(OrderFox(stage));
      // Edges differ by a hair where layers meet, so squares of 6 dots are
      // compared: a part that is missing or 2 dots away is far over the limit.
      const side = 552;
      const square = 6;
      var most = 0.0;
      for (var top = 0; top < side; top += square) {
        for (var left = 0; left < side; left += square) {
          for (var colour = 0; colour < 3; colour++) {
            var apart = 0;
            for (var y = top; y < top + square; y++) {
              for (var x = left; x < left + square; x++) {
                final at = (y * side + x) * 4 + colour;
                apart += whole.getUint8(at) - parts.getUint8(at);
              }
            }
            most = math.max(most, apart.abs() / (square * square));
          }
        }
      }
      expect(most, inExclusiveRange(0, 30), reason: stage.name);
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('every loop ends where it began, and is as long as the brand '
      'says', () {
    for (final stage in OrderStage.values) {
      for (final move in [
        ?stage.whole,
        for (final (_, move) in stage.layers) ?move,
      ]) {
        final first = move.at(0);
        final last = move.at(1 - 1e-9);
        expect(last.dx, closeTo(first.dx, 1e-4), reason: stage.name);
        expect(last.dy, closeTo(first.dy, 1e-4), reason: stage.name);
        expect(last.scale, closeTo(first.scale, 1e-4), reason: stage.name);
        expect(last.opacity, closeTo(first.opacity, 1e-4), reason: stage.name);
        final turned = (last.turn - first.turn) % 360;
        expect(
          turned > 180 ? turned - 360 : turned,
          closeTo(0, 1e-3),
          reason: stage.name,
        );
      }
      expect(
        stage.length.inMilliseconds,
        stage == OrderStage.riding
            ? lessThan(2000)
            : inInclusiveRange(2000, 3200),
        reason: stage.name,
      );
    }
  });

  test('nothing jumps inside a loop but what cannot be seen', () {
    for (final stage in OrderStage.values) {
      for (final (name, move) in stage.layers) {
        if (move == null) continue;
        var before = move.at(0);
        for (var ms = 1; ms < stage.length.inMilliseconds; ms++) {
          final now = move.at(ms / stage.length.inMilliseconds);
          if (now.opacity > 0.02 || before.opacity > 0.02) {
            expect((now.dx - before.dx).abs(), lessThan(0.01), reason: name);
            expect((now.dy - before.dy).abs(), lessThan(0.01), reason: name);
          }
          expect((now.opacity - before.opacity).abs(), lessThan(0.05));
          before = now;
        }
      }
    }
  });

  testWidgets('he goes on for as long as the stage lasts', (tester) async {
    for (final stage in OrderStage.values) {
      await tester.pumpWidget(_stage(_fox(stage)));
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(await _asks(tester), isTrue, reason: stage.name);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('with reduced motion he stands as he is drawn, and changes at '
      'once', (tester) async {
    await tester.pumpWidget(_stage(_fox(OrderStage.riding), still: true));
    await _load(tester);
    expect(await _asks(tester), isFalse);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is OrderWheels,
      ),
      findsNothing,
    );
    await tester.pumpWidget(_stage(_fox(OrderStage.atDoor), still: true));
    await tester.pump();
    expect(await _asks(tester), isFalse);
    expect(find.byType(FoxLayer), findsNWidgets(4));
    for (final moved in tester.widgetList<Transform>(
      find.descendant(
        of: find.byType(OrderFox),
        matching: find.ancestor(
          of: find.byType(FoxLayer),
          matching: find.byType(Transform),
        ),
      ),
    )) {
      expect(moved.transform.isIdentity(), isTrue);
    }
  });

  testWidgets('his wheels turn while he rides', (tester) async {
    await tester.pumpWidget(_stage(_fox(OrderStage.riding)));
    await _load(tester);
    final wheels = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is OrderWheels,
    );
    double turned() =>
        (tester.widget<CustomPaint>(wheels).painter! as OrderWheels).loop.value;
    expect(wheels, paints..line());
    expect(turned(), 0);
    await tester.pump();
    await tester.pump(OrderStage.riding.length ~/ 4);
    expect(turned(), closeTo(0.25, 0.01));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the lines behind him are bare, and take the light colour at '
      'night', (tester) async {
    for (final brightness in Brightness.values) {
      for (final still in [false, true]) {
        await tester.pumpWidget(
          _stage(_fox(OrderStage.riding), still: still, brightness: brightness),
        );
        await tester.pump(kThemeAnimationDuration);
        final layers = {
          for (final layer in tester.widgetList<FoxLayer>(
            find.byType(FoxLayer),
          ))
            layer.asset.split('riding-').last: layer.color,
        };
        final color = brightness == Brightness.dark && !still
            ? FoxInk.edge
            : null;
        expect(layers, {
          'fox.svg': null,
          if (still) 'edge.svg': null,
          'line-1.svg': color,
          'line-2.svg': color,
        });
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('at the door no gap opens beside the bell when he leans back', (
    tester,
  ) async {
    const ground = Color(0xFF00FF00);
    await tester.pumpWidget(
      _stage(
        RepaintBoundary(
          key: const ValueKey('picture'),
          child: ColoredBox(color: ground, child: _fox(OrderStage.atDoor)),
        ),
      ),
    );
    await _load(tester);
    const side = 552;
    for (final at in [0.1, 0.15, 0.57]) {
      await tester.pump(OrderStage.atDoor.length * at);
      final picture = await _picture(tester, const ValueKey('picture'));
      for (final y in [180, 200, 220, 255]) {
        for (var x = 270; x < 320; x++) {
          final dot = (y * side + x) * 4;
          expect(
            picture.getUint8(dot),
            greaterThan(0),
            reason: 'the ground shows at $x, $y',
          );
        }
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('he stops in the background and goes on after it', (
    tester,
  ) async {
    await tester.pumpWidget(_stage(_fox(OrderStage.waiting)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(await _asks(tester), isTrue);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(await _asks(tester), isFalse);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(await _asks(tester), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('he stops under another screen', (tester) async {
    await tester.pumpWidget(_stage(_fox(OrderStage.cooking)));
    await tester.pump(const Duration(milliseconds: 300));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await tester.pumpAndSettle();
    expect(await _asks(tester), isFalse);
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(await _asks(tester), isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('he stops where he is once he is scrolled off the screen, in a '
      'list or in a row inside it', (tester) async {
    final list = ScrollController();
    final row = ScrollController();
    await tester.pumpWidget(
      _stage(
        SingleChildScrollView(
          controller: list,
          child: Column(
            children: [
              SingleChildScrollView(
                controller: row,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _fox(OrderStage.waiting),
                    const SizedBox(width: 2000, height: 10),
                  ],
                ),
              ),
              const SizedBox(height: 3000),
            ],
          ),
        ),
      ),
    );
    Matrix4 paper() => tester
        .widget<Transform>(
          find
              .ancestor(
                of: find.byWidgetPredicate(
                  (widget) =>
                      widget is FoxLayer && widget.asset.endsWith('paper.svg'),
                ),
                matching: find.byType(Transform),
              )
              .first,
        )
        .transform;
    await tester.pump(const Duration(milliseconds: 300));
    expect(await _asks(tester), isTrue);
    for (final scroll in [list, row]) {
      scroll.jumpTo(200);
      await tester.pump();
      await tester.pump();
      expect(
        await _asks(tester),
        isTrue,
        reason: 'a part of him is still seen',
      );
      scroll.jumpTo(700);
      await tester.pump();
      await tester.pump();
      expect(await _asks(tester), isFalse);
      final stopped = paper();
      expect(stopped.isIdentity(), isFalse);
      await tester.pump(const Duration(seconds: 1));
      scroll.jumpTo(0);
      await tester.pump();
      await tester.pump();
      expect(await _asks(tester), isTrue);
      expect(paper(), stopped);
    }
    await tester.pumpWidget(const SizedBox());
    list.dispose();
    row.dispose();
  });

  testWidgets('a change of stage in the middle of a loop shows no jump, and '
      'one stage stays', (tester) async {
    /// Where each layer of each stage is, and how much of it is seen.
    Map<Element, (Offset, double)> places() => {
      for (final layer in find.byType(FoxLayer).evaluate())
        layer: (
          (layer.renderObject! as RenderBox).localToGlobal(Offset.zero),
          () {
            var seen = 1.0;
            layer.visitAncestorElements((above) {
              if (above.widget case final Opacity opacity) {
                seen *= opacity.opacity;
              }
              return above.widget is! OrderFox;
            });
            return seen;
          }(),
        ),
    };

    await tester.pumpWidget(_stage(_fox(OrderStage.waiting)));
    await _load(tester);
    await tester.pump(const Duration(milliseconds: 700));
    var before = places();
    Future<void> run(int ms) async {
      for (var spent = 0; spent < ms; spent += 4) {
        await tester.pump(const Duration(milliseconds: 4));
        final now = places();
        for (final MapEntry(key: layer, value: (at, seen)) in now.entries) {
          final (wasAt, wasSeen) = before[layer] ?? (at, 0.0);
          if (seen > 0.05 && wasSeen > 0.05) {
            // The loop steps every third time here, the change every time.
            expect((at - wasAt).distance, lessThan(16));
          }
          expect((seen - wasSeen).abs(), lessThan(0.2));
        }
        for (final MapEntry(key: layer, value: (_, seen)) in before.entries) {
          if (!now.containsKey(layer)) expect(seen, lessThan(0.2));
        }
        before = now;
      }
    }

    await tester.pumpWidget(_stage(_fox(OrderStage.cooking)));
    await run(100);
    // The next one before this one has come.
    await tester.pumpWidget(_stage(_fox(OrderStage.riding)));
    await run(60);
    await tester.pumpWidget(_stage(_fox(OrderStage.atDoor)));
    await run(2000);
    expect(find.byType(FoxLayer), findsNWidgets(4));
    await tester.pumpWidget(const SizedBox());
  });
}
