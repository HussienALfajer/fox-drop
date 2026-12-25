import 'package:customer/src/fox/fox_parts.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Counts the circles a painter draws, by colour.
class _Counter implements Canvas {
  final Map<int, int> filled = {};

  @override
  void drawCircle(Offset c, double radius, Paint paint) {
    if (paint.style == PaintingStyle.fill && radius > 0) {
      filled.update(paint.color.toARGB32(), (n) => n + 1, ifAbsent: () => 1);
    }
  }

  @override
  Object? noSuchMethod(Invocation invocation) => null;
}

int _count(FoxScene scene, String typed, int of, Color color) {
  final canvas = _Counter();
  FoxTypedPainter(
    scene: scene,
    typed: typed,
    of: of,
  ).paint(canvas, const Size.square(340));
  return canvas.filled[color.toARGB32()] ?? 0;
}

void main() {
  test('his phone shows a dot for each digit of the number', () {
    for (final (typed, dots) in [('', 0), ('9', 1), ('944123456', 9)]) {
      expect(_count(FoxScene.numberAsk, typed, 9, FoxInk.blue), dots);
    }
    // Never more than a whole number has.
    expect(_count(FoxScene.numberAsk, '94412345678', 9, FoxInk.blue), 9);
  });

  test('a short number fills some of the nine places, never all', () {
    for (final (typed, of, places) in [
      ('', 9, 0),
      ('944123', 9, 6),
      ('94412345', 9, 8),
      ('532123456', 10, 8),
      ('944123456', 9, 9),
    ]) {
      expect(
        _count(FoxScene.numberShort, typed, of, FoxInk.navy),
        places,
        reason: '$typed of $of',
      );
    }
  });

  test('a dot of the message takes colour for each digit of the code', () {
    for (final (typed, dots) in [('', 0), ('48', 2), ('482913', 6)]) {
      expect(_count(FoxScene.codeSent, typed, 6, FoxInk.warm), dots);
      expect(_count(FoxScene.codeSent, typed, 6, FoxInk.navy), 6 - dots);
    }
  });
}
