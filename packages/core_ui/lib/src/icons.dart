import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';

/// The drawn icons, each on a square of [_grid] units.
enum FoxGlyph { close, down, check, alert, refresh }

const double _grid = 24;

/// An icon in the colour of the text around it. It is never read out: the text
/// or the button beside it says what it means.
class FoxIcon extends StatelessWidget {
  const FoxIcon(this.glyph, {super.key, this.size = FoxSize.icon, this.color});

  final FoxGlyph glyph;

  /// [FoxSize.icon], or [FoxSize.iconSm] whose line is drawn thicker.
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(
        glyph,
        color:
            color ??
            DefaultTextStyle.of(context).style.color ??
            Theme.of(context).extension<FoxColors>()!.text,
        line: size < FoxSize.icon ? FoxStroke.iconSm : FoxStroke.icon,
      ),
    ),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, {required this.color, required this.line});

  final FoxGlyph glyph;
  final Color color;

  /// In units of the grid.
  final double line;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _grid);
    canvas.drawPath(
      _path(glyph),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = line
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color || old.line != line;
}

Path _path(FoxGlyph glyph) {
  final path = Path();
  void line(List<(double, double)> points) {
    path.moveTo(points.first.$1, points.first.$2);
    for (final (x, y) in points.skip(1)) {
      path.lineTo(x, y);
    }
  }

  switch (glyph) {
    case FoxGlyph.close:
      line([(6, 6), (18, 18)]);
      line([(18, 6), (6, 18)]);
    case FoxGlyph.down:
      line([(7, 10), (12, 15), (17, 10)]);
    case FoxGlyph.check:
      line([(5, 12.5), (9.5, 17), (19, 7.5)]);
    case FoxGlyph.alert:
      path.addOval(const Rect.fromLTRB(3.5, 3.5, 20.5, 20.5));
      line([(12, 7.5), (12, 13)]);
      line([(12, 16.4), (12, 16.5)]);
    case FoxGlyph.refresh:
      path
        ..moveTo(5, 12)
        ..arcToPoint(
          const Offset(7.3, 6.8),
          radius: const Radius.circular(FoxSpace.sm - FoxStroke.thin),
          largeArc: true,
          clockwise: false,
        )
        ..lineTo(5, 9);
      line([(5, 4.5), (5, 9), (9.5, 9)]);
  }
  return path;
}
