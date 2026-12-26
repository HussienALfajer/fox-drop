import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import 'fox_motion.dart';
import 'fox_scene.dart';

/// The colours of the drawings, for what the app adds to them. They belong to
/// the fox and not to the interface, so night leaves them as they are, but for
/// the waves: they stand on the page itself, where navy is lost at night.
abstract final class FoxInk {
  static const nightWave = Color(0xFF3F8CEE);
  static const navy = Color(0xFF00204E);
  static const blue = Color(0xFF094DA6);
  static const cream = Color(0xFFFEEFD8);
  static const warm = Color(0xFFFE6B20);

  /// On his board: a name, the question in its place, and the badge.
  static const name = Color(0xFF03428E);
  static const question = Color(0xFF5B6B8C);
  static const refused = Color(0xFFC4281C);
}

/// What he holds that follows the digits typed: the dots and the caret on his
/// phone, the places of a short number, the dots of the message; and the stars
/// of a verified number. Drawn in the drawings' frame of 1024.
class FoxTypedPainter extends CustomPainter {
  FoxTypedPainter({
    required this.scene,
    required this.typed,
    required this.of,
    this.held,
    this.touch,
  }) : super(repaint: Listenable.merge([held, touch]));

  final FoxScene scene;

  /// The digits typed, and how many a whole number or code has.
  final String typed;
  final int of;

  /// How long he has been holding them, in milliseconds ([FoxAct.held]); at
  /// rest when null.
  final Animation<double>? held;

  /// How long ago the last digit was typed, in milliseconds.
  final Animation<double>? touch;

  static const touchLength = 420.0;

  int get _count => math.min(typed.length, of);
  double get _held => held?.value ?? double.infinity;
  double get _touch => touch?.value ?? double.infinity;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1024);
    switch (scene) {
      case FoxScene.numberAsk:
        _phone(canvas);
      case FoxScene.numberShort:
        _places(canvas);
      case FoxScene.codeSent:
        _message(canvas);
      case FoxScene.numberVerified:
        _stars(canvas);
      case FoxScene.numberNotOnWhatsapp ||
          FoxScene.offline ||
          FoxScene.codeAttemptsSpent ||
          FoxScene.codeNotSent ||
          FoxScene.appNotVerified ||
          FoxScene.codeNotArrived ||
          FoxScene.codeWrong ||
          FoxScene.codeExpired ||
          FoxScene.detailsAsk ||
          FoxScene.detailsMissing:
        break;
    }
    canvas.restore();
  }

  void _phone(Canvas canvas) {
    final gap = 122.5 / of;
    final ink = Paint()..color = FoxInk.blue;
    for (var i = 0; i < _count; i++) {
      final grown = i == _count - 1 ? foxSpring(FoxMotion.lead, _touch) : 1.0;
      canvas.drawCircle(
        Offset(742.3 + i * gap, 325.8),
        math.min(5.3, gap * 0.4) * grown,
        ink,
      );
    }
    canvas.drawRRect(
      RRect.fromLTRBR(
        739 + _count * gap,
        311,
        745.5 + _count * gap,
        340,
        const Radius.circular(3),
      ),
      ink,
    );
    // The same key lights up on his phone.
    final key = _count == 0 ? null : int.tryParse(typed[_count - 1]);
    final t = _touch / touchLength;
    if (key == null || t >= 1) return;
    final (column, row) = key == 0 ? (1, 3) : ((key - 1) % 3, (key - 1) ~/ 3);
    canvas.drawCircle(
      Offset(752.1 + column * 53.1, 393.6 + row * 49),
      22 * (t < 0.35 ? 0.8 + 1.2 * t : 1.22 - 0.34 * (t - 0.35)),
      Paint()
        ..color = FoxInk.warm.withValues(alpha: t < 0.35 ? 1 : (1 - t) / 0.65),
    );
  }

  /// Nine places stand for a whole number, of whatever length: they are full
  /// only when it is.
  int get _full =>
      typed.length >= of ? 9 : math.min(8, (typed.length * 9 / of).round());

  void _places(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTRB(719.4, 285.8, 912.1, 486.7),
      Paint()..color = FoxInk.cream,
    );
    final full = Paint()..color = FoxInk.navy;
    final missing = Paint()
      ..color = FoxInk.warm
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.35;
    for (var i = 0; i < 9; i++) {
      final at = Offset(752.1 + i % 3 * 63.3, 319.3 + i ~/ 3 * 67.4);
      if (i < _full) {
        canvas.drawCircle(at, 30.2, full);
        continue;
      }
      final grown = foxSpring(FoxMotion.settle, _held - (i - _full) * 90);
      final ring = Rect.fromCircle(center: at, radius: 27 * grown);
      const dashes = 8;
      const turn = 2 * math.pi / dashes;
      for (var dash = 0; dash < dashes && grown > 0; dash++) {
        canvas.drawArc(ring, dash * turn, turn * 0.65, false, missing);
      }
    }
  }

  static const _dotCentres = [425.0, 494.0, 563.5, 632.5, 702.0, 771.0];

  void _message(Canvas canvas) {
    for (final (i, x) in _dotCentres.indexed) {
      final arrived = _count > 0
          ? 1.0
          : foxSpring(FoxMotion.lead, _held - i * 90);
      final t = (_touch / 260).clamp(0.0, 1.0);
      final pressed = i == _count - 1 ? math.sin(t * math.pi) * 0.5 : 0.0;
      canvas.drawCircle(
        Offset(x, 579),
        19.5 * (arrived + pressed),
        Paint()..color = i < _count ? FoxInk.warm : FoxInk.navy,
      );
    }
  }

  static const _starsAt = [
    (35.9, 259.7, 32.7),
    (238.4, 287.4, 24.5),
    (31.0, 481.8, 21.2),
  ];

  void _stars(Canvas canvas) {
    final fill = Paint()..color = FoxInk.cream;
    final edge = Paint()
      ..color = FoxInk.navy
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 7.35;
    for (final (i, (x, y, radius)) in _starsAt.indexed) {
      final r = radius * foxSpring(FoxMotion.settle, _held - 200 - i * 110);
      if (r <= 0) continue;
      final near = r * 0.18;
      final star = Path()
        ..moveTo(x, y - r)
        ..quadraticBezierTo(x + near, y - near, x + r, y)
        ..quadraticBezierTo(x + near, y + near, x, y + r)
        ..quadraticBezierTo(x - near, y + near, x - r, y)
        ..quadraticBezierTo(x - near, y - near, x, y - r)
        ..close();
      canvas
        ..drawPath(star, fill)
        ..drawPath(star, edge);
    }
  }

  @override
  bool shouldRepaint(FoxTypedPainter old) =>
      old.scene != scene || old.typed != typed || old.of != of;
}

/// How something he holds looks, [ms] after it began to move.
({double opacity, double scale, double turns}) foxPartAt(
  FoxPart part,
  double ms,
) => switch (part) {
  FoxPart.badge || FoxPart.cross => (
    opacity: 1,
    scale: foxSpring(FoxMotion.settle, ms),
    turns: 0,
  ),
  FoxPart.arrow => (
    opacity: 1,
    scale: 1,
    turns: _arrow.transform((ms / 900).clamp(0, 1)) % 1,
  ),
  FoxPart.near => (opacity: _wave(ms, 1), scale: 1, turns: 0),
  // The far wave stays weak: the connection is lost.
  FoxPart.far => (opacity: _wave(ms - 120, 0.22), scale: 1, turns: 0),
  FoxPart.still => (opacity: 1, scale: 1, turns: 0),
};

const _arrow = Cubic(0.5, 0, 0.2, 1);

double _wave(double ms, double rest) {
  final t = (ms / 1100).clamp(0.0, 1.0);
  final (from, to, at) = switch (t) {
    < 1 / 3 => (rest, 0.15, t * 3),
    < 2 / 3 => (0.15, 1.0, t * 3 - 1),
    _ => (1.0, rest, t * 3 - 2),
  };
  return from + (to - from) * Curves.easeInOut.transform(at);
}
