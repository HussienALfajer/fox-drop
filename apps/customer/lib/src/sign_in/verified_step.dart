import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The number is verified: for a moment, before the customer goes back to
/// where they were (CU §5.2).
class VerifiedStep extends StatelessWidget {
  const VerifiedStep({super.key, required this.next});

  /// What comes next, or null while it is not known yet.
  final String? next;

  /// The tick is drawn in the last third, once the fox has his key up.
  static const _sealed = Duration(milliseconds: 940);
  static const _whole = 1.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: FoxSpace.md, bottom: FoxSpace.xl),
        child: Column(
          spacing: FoxSpace.xs,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _whole),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : _sealed,
              curve: const Interval(0.66, 1, curve: FoxMotion.out),
              builder: (context, drawn, _) => CustomPaint(
                size: const Size.square(FoxSize.tileLg),
                painter: _Seal(
                  color: colors.ok,
                  mark: colors.surface,
                  drawn: drawn,
                ),
              ),
            ),
            Text(
              AppLocalizations.of(context).customerSignInPhoneVerified,
              textAlign: TextAlign.center,
              style: FoxType.heading.copyWith(color: colors.text),
            ),
            // The line keeps its place until it is known.
            Text(
              next ?? '',
              textAlign: TextAlign.center,
              style: FoxType.body.copyWith(color: colors.text2),
            ),
          ],
        ),
      ),
    );
  }
}

/// A seal with a fine edge, a ring and a tick: a drawing, not an icon, so it
/// does not take the icons' line.
class _Seal extends CustomPainter {
  _Seal({required this.color, required this.mark, required this.drawn});

  final Color color;
  final Color mark;

  /// How much of the tick is there, from 0 to 1.
  final double drawn;

  /// The seal is drawn in a square of 72.
  static const _frame = 72.0;
  static const _teeth = 24;
  static const _tip = 32.5;
  static const _notch = 29.5;
  static const _ring = 24.0;
  static const _ringStroke = 1.0;
  static const _tickStroke = 5.5;
  static const _tick = [Offset(-11.5, 0.5), Offset(-3.5, 8.5), Offset(12, -8)];

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / _frame);
    final edge = Path();
    for (var i = 0; i < _teeth * 2; i++) {
      final at = Offset.fromDirection(
        math.pi * i / _teeth,
        i.isEven ? _tip : _notch,
      );
      i == 0 ? edge.moveTo(at.dx, at.dy) : edge.lineTo(at.dx, at.dy);
    }
    edge.close();
    canvas
      ..drawPath(edge, Paint()..color = color)
      // The same colour again as a line rounds the teeth.
      ..drawPath(
        edge,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = _ringStroke,
      )
      ..drawCircle(
        Offset.zero,
        _ring,
        Paint()
          ..color = mark.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = _ringStroke,
      );
    if (drawn == 0) return;
    final tick = (Path()..addPolygon(_tick, false)).computeMetrics().single;
    canvas.drawPath(
      tick.extractPath(0, tick.length * drawn),
      Paint()
        ..color = mark
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = _tickStroke,
    );
  }

  @override
  bool shouldRepaint(_Seal old) =>
      old.drawn != drawn || old.color != color || old.mark != mark;
}
