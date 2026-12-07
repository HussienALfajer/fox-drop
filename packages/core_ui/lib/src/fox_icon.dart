import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

/// One line icon of docs/design/06-icons.md: the SVG path data of its two
/// layers in the 24 grid, as exported from Figma (absolute `M`, `L`, `C`, `Q`
/// and `Z` commands only). The icons are the constants of `FoxIcons`.
@immutable
class FoxIconData {
  const FoxIconData({required this.glyph, required this.ember});

  /// The icon's outline but the ember.
  final String glyph;

  /// The short segment drawn in the second colour («الجمرة»).
  final String ember;
}

/// Draws a [FoxIconData] at [size]: the shape scales from the 24 grid, the
/// stroke stays `stroke/medium` on screen at every size, with round caps and
/// joins. The colours come as a pair, by the place (06-icons.md); the default
/// is the quiet pair, `icon/default` and `icon/brand` of the theme's
/// [FoxColors] (light without one). The icon is never mirrored in right to
/// left: the ember stays at the top right.
class FoxIcon extends StatelessWidget {
  const FoxIcon(
    this.icon, {
    super.key,
    this.size = FoxSize.size24,
    this.glyph,
    this.ember,
  });

  final FoxIconData icon;

  /// The side of the square the icon fills, in logical pixels.
  final double size;

  /// The glyph's colour; `icon/default` when null.
  final Color? glyph;

  /// The ember's colour; `icon/brand` when null. Give the glyph's colour for
  /// a one-colour icon (on an orange surface, or disabled).
  final Color? ember;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>() ?? FoxColors.light;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _FoxIconPainter(
          icon,
          glyph ?? colors.iconDefault,
          ember ?? colors.iconBrand,
        ),
      ),
    );
  }
}

class _FoxIconPainter extends CustomPainter {
  _FoxIconPainter(this.icon, this.glyph, this.ember);

  final FoxIconData icon;
  final Color glyph;
  final Color ember;

  // Parsed once per path data: the icons are constants.
  static final _paths = <String, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    // The paths are scaled, not the canvas, so the stroke is drawn at its
    // own width on screen at every size.
    final scale = size.shortestSide / 24;
    final matrix = Matrix4.diagonal3Values(scale, scale, 1).storage;
    Paint stroke(Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = FoxStroke.strokeMedium
      ..color = color;
    canvas
      ..drawPath(_path(icon.glyph).transform(matrix), stroke(glyph))
      ..drawPath(_path(icon.ember).transform(matrix), stroke(ember));
  }

  static Path _path(String data) => _paths.putIfAbsent(data, () {
    final path = Path();
    final parts = data.trim().split(RegExp(r'\s+'));
    var i = 0;
    double next() => double.parse(parts[i++]);
    while (i < parts.length) {
      switch (parts[i++]) {
        case 'M':
          path.moveTo(next(), next());
        case 'L':
          path.lineTo(next(), next());
        case 'C':
          path.cubicTo(next(), next(), next(), next(), next(), next());
        case 'Q':
          path.quadraticBezierTo(next(), next(), next(), next());
        case 'Z':
          path.close();
        case final command:
          throw FormatException('Unknown path command', command);
      }
    }
    return path;
  });

  @override
  bool shouldRepaint(_FoxIconPainter old) =>
      old.icon != icon || old.glyph != glyph || old.ember != ember;
}
