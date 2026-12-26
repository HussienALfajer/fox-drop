import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import 'fox_motion.dart';
import 'fox_parts.dart';

/// What is written on the board he holds while the customer gives their name.
@immutable
class FoxBoard {
  const FoxBoard({
    required this.ask,
    this.first = '',
    this.last = '',
    this.failed = false,
  });

  /// What it says while there is no first name.
  final String ask;
  final String first;
  final String last;

  /// The save failed on our side: a red badge stands on its corner.
  final bool failed;

  @override
  bool operator ==(Object other) =>
      other is FoxBoard &&
      other.ask == ask &&
      other.first == first &&
      other.last == last &&
      other.failed == failed;

  @override
  int get hashCode => Object.hash(ask, first, last, failed);
}

/// The empty part of the board, in the drawings' frame of 1024. It is the same
/// in both drawings that hold one.
const foxBoardPlace = Rect.fromLTWH(264.2, 639, 493.6, 190.5);

/// A line on the board: its words, and where they stand in the frame of 1024.
class FoxBoardLine {
  FoxBoardLine._(this.text, this.color, this._painter, this.place);

  final String text;
  final Color color;
  final TextPainter _painter;
  final Rect place;
}

/// Under this share of its size a name is too small to read.
const _least = 0.55;

/// The lines of [board]: the first name with the last name under it, or the
/// question. [small] leaves room for one line alone.
List<FoxBoardLine> foxBoardLines(FoxBoard board, {required bool small}) {
  final first = board.first.trim();
  final last = board.last.trim();
  final height = foxBoardPlace.height;
  final lines = [
    if (first.isEmpty)
      _fit(board.ask, height * 0.46, FoxInk.question, FoxType.medium)
    else if (small || last.isEmpty)
      _fit(first, height * 0.6, FoxInk.name, FoxType.bold)
    else ...[
      _fit(first, height * 0.46, FoxInk.name, FoxType.bold),
      _fit(last, height * 0.3, FoxInk.name, FoxType.medium),
    ],
  ];
  final whole = lines.fold(0.0, (sum, line) => sum + line.painter.height);
  var top = foxBoardPlace.center.dy - whole / 2;
  return [
    for (final (:text, :color, :painter) in lines)
      FoxBoardLine._(
        text,
        color,
        painter,
        Rect.fromLTWH(
          foxBoardPlace.center.dx - painter.width / 2,
          (top += painter.height) - painter.height,
          painter.width,
          painter.height,
        ),
      ),
  ];
}

({String text, Color color, TextPainter painter}) _fit(
  String text,
  double size,
  Color color,
  FontWeight weight,
) {
  TextPainter lay(double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: FoxType.strong.copyWith(
        fontSize: size,
        fontWeight: weight,
        height: 1.25,
        color: color,
      ),
    ),
    textDirection: TextDirection.rtl,
    maxLines: 1,
  )..layout();

  final room = foxBoardPlace.width * 0.92;
  final painter = lay(size);
  if (painter.width <= room) {
    return (text: text, color: color, painter: painter);
  }
  final share = room / painter.width;
  final lastWord = text.lastIndexOf(' ');
  painter.dispose();
  if (share < _least && lastWord > 0) {
    return _fit(text.substring(0, lastWord).trimRight(), size, color, weight);
  }
  return (text: text, color: color, painter: lay(size * share));
}

/// Writes on his board, and puts the badge on it, in the frame of 1024. The
/// words are his and not the interface's: they keep their size when the
/// system's text grows, and their colour at night.
class FoxBoardPainter extends CustomPainter {
  FoxBoardPainter({required this.board, required this.small, this.held})
    : super(repaint: held);

  final FoxBoard board;

  /// He is too small for two lines.
  final bool small;

  /// How long he has been holding it, in milliseconds; at rest when null.
  final Animation<double>? held;

  static const _badge = Offset(783, 599);
  static const _badgeRadius = 72.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1024);
    for (final line in foxBoardLines(board, small: small)) {
      line._painter
        ..paint(canvas, line.place.topLeft)
        ..dispose();
    }
    if (board.failed) _paintBadge(canvas);
    canvas.restore();
  }

  void _paintBadge(Canvas canvas) {
    final grown = foxSpring(FoxMotion.settle, held?.value ?? double.infinity);
    final radius = _badgeRadius * grown;
    if (radius <= 0) return;
    final white = Paint()..color = FoxInk.cream;
    canvas
      ..drawCircle(_badge, radius, Paint()..color = FoxInk.refused)
      ..drawCircle(
        _badge,
        radius,
        Paint()
          ..color = FoxInk.navy
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.35,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: _badge - Offset(0, radius * 0.18),
            width: radius * 0.26,
            height: radius * 0.76,
          ),
          Radius.circular(radius * 0.13),
        ),
        white,
      )
      ..drawCircle(
        _badge + Offset(0, radius * 0.5),
        math.max(0, radius * 0.16),
        white,
      );
  }

  @override
  bool shouldRepaint(FoxBoardPainter old) =>
      old.board != board || old.small != small;
}
