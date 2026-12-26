import 'package:customer/src/fox/fox_board.dart';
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

List<String> _words(FoxBoard board, {bool small = false}) => [
  for (final line in foxBoardLines(board, small: small)) line.text,
];

int _badges(FoxBoard board) {
  final canvas = _Counter();
  FoxBoardPainter(
    board: board,
    small: false,
  ).paint(canvas, const Size.square(340));
  return canvas.filled[FoxInk.refused.toARGB32()] ?? 0;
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

  group('his board', () {
    test('asks for the name, then shows it, with the last name under it', () {
      const ask = 'اسمك؟';
      expect(_words(const FoxBoard(ask: ask)), [ask]);
      expect(_words(const FoxBoard(ask: ask, last: 'الحلبي')), [ask]);
      expect(_words(const FoxBoard(ask: ask, first: '  ')), [ask]);
      expect(_words(const FoxBoard(ask: ask, first: ' ليان ')), ['ليان']);
      const both = FoxBoard(ask: ask, first: 'ليان', last: 'الحلبي');
      expect(_words(both), ['ليان', 'الحلبي']);
      // Small, there is no room for a second line.
      expect(_words(both, small: true), ['ليان']);
    });

    test('the question is paler than a name', () {
      Color ink(FoxBoard board) =>
          foxBoardLines(board, small: false).single.color;
      expect(
        ink(const FoxBoard(ask: 'اسمك؟')),
        isNot(ink(const FoxBoard(ask: 'اسمك؟', first: 'ليان'))),
      );
    });

    test('a name of any length stays inside it', () {
      final inside = foxBoardPlace.inflate(0.5);
      for (final (first, last) in [
        ('لي', ''),
        ('ا' * 30, ''),
        ('W' * 30, 'W' * 30),
        ('عبد الرحمن عبد الرحيم الحلبي', 'آل عبد الكريم العبد الله'),
      ]) {
        for (final small in [false, true]) {
          final lines = foxBoardLines(
            FoxBoard(ask: 'اسمك؟', first: first, last: last),
            small: small,
          );
          for (final line in lines) {
            expect(line.place.left, greaterThanOrEqualTo(inside.left));
            expect(line.place.right, lessThanOrEqualTo(inside.right));
            expect(line.place.top, greaterThanOrEqualTo(inside.top));
            expect(line.place.bottom, lessThanOrEqualTo(inside.bottom));
          }
        }
      }
    });

    test('a name too long to read loses its last words, not its size', () {
      const long = 'عبد الرحمن عبد الرحيم الحلبي';
      final line = foxBoardLines(
        const FoxBoard(ask: 'اسمك؟', first: long),
        small: false,
      ).single;
      expect(long, startsWith(line.text));
      expect(line.text.length, lessThan(long.length));
      expect(line.text, isNot(endsWith(' ')));
    });

    test('a red badge stands on it only when we failed', () {
      expect(_badges(const FoxBoard(ask: 'اسمك؟', first: 'ليان')), 0);
      expect(
        _badges(const FoxBoard(ask: 'اسمك؟', first: 'ليان', failed: true)),
        1,
      );
    });
  });

  test('a dot of the message takes colour for each digit of the code', () {
    for (final (typed, dots) in [('', 0), ('48', 2), ('482913', 6)]) {
      expect(_count(FoxScene.codeSent, typed, 6, FoxInk.warm), dots);
      expect(_count(FoxScene.codeSent, typed, 6, FoxInk.navy), 6 - dots);
    }
  });
}
