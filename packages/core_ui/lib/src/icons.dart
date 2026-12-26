import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';

/// The line icons of docs/brand/icons.md, on a square of 24 units, as SVG path
/// data with absolute `M`, `L`, `C` and `Z` commands. The things are the Solar
/// icons (Linear, by 480 Design, CC BY 4.0) with the ember («الجمرة»): one
/// short piece of the outline in a second colour. The marks have none.
enum FoxGlyph {
  search(
    'M 18.22 18.22 C 19.48 19.48 20.74 20.74 22 22 M 20.91 12.81 C 20.27 17.43 16.3 21 11.5 21 C 6.25 21 2 16.75 2 11.5 C 2 6.26 6.24 2.01 11.48 2',
    ember: 'M 14.6 2.52 C 17.74 3.6 20.14 6.29 20.81 9.61',
    gap: 'M 14.6 2.52 C 13.6 2.18 12.53 2 11.48 2 M 20.81 9.61 C 21.02 10.66 21.06 11.75 20.91 12.81',
  ),
  heart(
    'M 21.45 12.1 C 20.24 15.15 17.32 17.11 15.04 18.91 C 14 19.73 13 20.5 12 20.5 C 11 20.5 10 19.73 8.96 18.91 C 6.02 16.59 2 14 2 9.14 C 2 4.27 7.5 0.83 12 5.5 C 12.22 5.27 12.45 5.05 12.68 4.86',
    ember: 'M 15.74 3.36 C 18.98 2.81 21.84 5.44 21.99 8.85',
    gap: 'M 15.74 3.36 C 14.62 3.55 13.56 4.14 12.68 4.86 M 21.99 8.85 C 22.04 9.95 21.85 11.08 21.45 12.1',
  ),
  clock(
    'M 12 8 C 12 9.33 12 10.67 12 12 C 12.83 12.83 13.67 13.67 14.5 14.5 M 22 12.26 C 21.86 17.66 17.44 22 12 22 C 6.48 22 2 17.52 2 12 C 2 6.56 6.34 2.14 11.74 2',
    ember: 'M 14.89 2.42 C 18.09 3.39 20.61 5.91 21.58 9.11',
    gap: 'M 14.89 2.42 C 13.88 2.11 12.8 1.97 11.74 2 M 21.58 9.11 C 21.89 10.12 22.03 11.2 22 12.26',
  ),
  pin(
    'M 19.8 12.39 C 19.12 16.23 16.79 20.12 13.46 21.67 C 12.53 22.11 11.47 22.11 10.54 21.67 C 6.55 19.81 4 14.61 4 10.14 C 4 6.08 6.92 2.72 10.74 2.1 M 12 7 C 13.66 7 15 8.34 15 10 C 15 11.66 13.66 13 12 13 C 10.34 13 9 11.66 9 10 C 9 8.34 10.34 7 12 7 Z',
    ember: 'M 13.89 2.23 C 17.13 3.03 19.6 5.84 19.96 9.29',
    gap: 'M 13.89 2.23 C 12.87 1.98 11.78 1.93 10.74 2.1 M 19.96 9.29 C 20.07 10.32 19.98 11.37 19.8 12.39',
  ),
  bag(
    'M 9 9.5 L 9.01 9.5 M 15 9.5 L 15.01 9.5 M 9 6.52 C 9 6.18 9 5.84 9 5.5 C 9 3.84 10.34 2.5 12 2.5 C 13.66 2.5 15 3.84 15 5.5 C 15 5.84 15 6.18 15 6.52 M 9.87 6.5 C 7.96 6.52 6.87 6.62 6.02 7.2 C 5.83 7.33 5.65 7.48 5.49 7.64 C 4.6 8.5 4.33 9.84 3.79 12.53 C 3.02 16.39 2.64 18.31 3.52 19.68 C 3.69 19.93 3.87 20.16 4.08 20.36 C 5.25 21.5 7.22 21.5 11.15 21.5 C 11.72 21.5 12.28 21.5 12.85 21.5 C 16.78 21.5 18.75 21.5 19.92 20.36 C 20.13 20.16 20.31 19.93 20.47 19.68 C 21.07 18.77 21.09 17.6 20.81 15.77',
    ember: 'M 20.25 12.72 C 20.17 12.33 20.09 11.94 20.01 11.55 C 19.59 9.5 19.28 8.39 18.51 7.64 C 18.35 7.48 18.17 7.33 17.98 7.2 C 17.06 6.57 15.85 6.51 13.61 6.5 L 12.97 6.5',
    gap: 'M 20.25 12.72 C 20.46 13.73 20.65 14.75 20.81 15.77 M 12.97 6.5 L 9.87 6.5',
  ),
  phone(
    'M 12.45 12.45 C 15.11 15.07 16.1 14.03 16.1 14.03 C 16.25 13.87 16.4 13.71 16.56 13.55 C 17.19 12.88 18.17 12.75 18.97 13.21 C 19.61 13.58 20.25 13.95 20.88 14.31 C 22.11 15.02 22.38 16.75 21.42 17.76 C 20.95 18.26 20.47 18.76 20 19.25 C 19.64 19.63 19.19 19.91 18.68 19.96 C 17.05 20.12 13.06 19.95 8.82 15.48 C 4.81 11.26 4.09 7.65 4 5.97 C 3.97 5.31 4.26 4.72 4.69 4.26 C 4.8 4.15 4.9 4.04 5.01 3.93',
    ember: 'M 7.36 2.02 C 8.1 1.91 8.88 2.21 9.37 2.91 C 9.79 3.5 10.21 4.1 10.63 4.69 C 11.25 5.56 11.18 6.76 10.48 7.5 C 10.38 7.6 10.29 7.7 10.19 7.81 C 10.19 7.81 10 8 10 8.45 C 10 9.02 10.18 9.57 10.47 10.08',
    gap: 'M 7.36 2.02 C 6.36 2.17 5.72 3.22 5.01 3.93 M 10.47 10.08 C 10.96 10.96 11.75 11.75 12.45 12.45',
  ),
  alert(
    'M 12 8 C 12 9.67 12 11.33 12 13 M 12 16 L 12.01 16 M 10.84 3.24 C 9.12 4 7.71 6.51 5.31 10.76 C 5.19 10.98 5.07 11.19 4.95 11.41 C 2.52 15.71 1.31 17.86 2.41 19.43 C 3.5 21 6.21 21 11.64 21 C 11.88 21 12.12 21 12.36 21 C 17.79 21 20.5 21 21.59 19.43 C 22.32 18.38 22.03 17.07 21.03 15.04',
    ember: 'M 19.59 12.29 C 19.39 11.94 19.18 11.59 18.97 11.25 C 18.87 11.09 18.78 10.93 18.69 10.76 C 16.58 7.02 15.23 4.63 13.78 3.6',
    gap: 'M 19.59 12.29 C 20.1 13.19 20.57 14.11 21.03 15.04 M 13.78 3.6 C 13.45 3.36 13.11 3.2 12.76 3.1 C 12.14 2.93 11.43 2.98 10.84 3.24',
  ),
  trash(
    'M 20.5 6 C 14.83 6 9.17 6 3.5 6 M 18.83 8.5 C 18.68 10.8 18.53 13.1 18.37 15.4 C 18.2 18.05 18.11 19.38 17.24 20.19 C 16.38 21 15.05 21 12.39 21 C 12.13 21 11.87 21 11.61 21 C 8.95 21 7.62 21 6.76 20.19 C 5.89 19.38 5.8 18.05 5.63 15.4 C 5.47 13.1 5.32 10.8 5.17 8.5 M 9.5 11 C 9.67 12.67 9.83 14.33 10 16 M 14.5 11 C 14.33 12.67 14.17 14.33 14 16',
    ember: 'M 6.5 6 C 6.56 6 6.58 6 6.61 6 C 7.43 5.98 8.16 5.45 8.44 4.68 C 8.45 4.66 8.46 4.63 8.47 4.58 C 8.51 4.48 8.54 4.38 8.57 4.29 C 8.65 4.04 8.7 3.91 8.75 3.81 C 8.97 3.39 9.38 3.09 9.84 3.02 C 9.96 3 10.09 3 10.36 3 C 11.45 3 12.55 3 13.64 3 C 13.91 3 14.04 3 14.16 3.02 C 14.62 3.09 15.03 3.39 15.25 3.81 C 15.3 3.91 15.35 4.04 15.43 4.29 C 15.46 4.38 15.49 4.48 15.53 4.58 C 15.54 4.63 15.55 4.66 15.56 4.68 C 15.84 5.45 16.57 5.98 17.39 6 C 17.42 6 17.44 6 17.5 6',
  ),
  edit(
    'M 4 22 C 9.33 22 14.67 22 20 22 M 4.26 16.24 C 4.55 15.37 4.84 14.49 5.13 13.62 C 5.34 13 5.44 12.69 5.58 12.4 C 5.74 12.05 5.95 11.73 6.18 11.43 C 6.38 11.17 6.61 10.94 7.07 10.48 C 9.34 8.21 11.62 5.94 13.89 3.66 C 13.89 3.66 13.98 5.24 15.37 6.63 C 16.76 8.02 18.34 8.11 18.34 8.11 C 16.06 10.38 13.79 12.66 11.52 14.93 C 11.06 15.39 10.83 15.62 10.57 15.82 C 10.27 16.05 9.95 16.26 9.6 16.42 C 9.31 16.56 9 16.66 8.38 16.87 C 7.51 17.16 6.63 17.45 5.76 17.74 M 4.26 16.24 C 4.19 16.46 4.11 16.67 4.04 16.88 C 3.94 17.19 4.02 17.52 4.25 17.75 C 4.48 17.98 4.81 18.06 5.12 17.96 C 5.33 17.89 5.54 17.81 5.76 17.74 M 4.26 16.24 C 4.76 16.74 5.26 17.24 5.76 17.74',
    ember: 'M 13.89 3.66 C 14.14 3.42 14.38 3.17 14.63 2.92 C 15.86 1.69 17.85 1.69 19.08 2.92 C 20.31 4.15 20.31 6.14 19.08 7.37 C 18.83 7.62 18.58 7.86 18.34 8.11',
  ),
  scooter(
    'M 11 16 C 11 15.5 11 15 11 14.5 C 11 12.61 11 11.67 10.41 11.09 C 9.83 10.5 8.89 10.5 7 10.5 C 6.8 10.5 6.6 10.5 6.4 10.5 C 6.03 10.5 5.84 10.5 5.69 10.51 C 3.72 10.67 2.17 12.22 2.01 14.19 C 2 14.34 2 14.53 2 14.9 C 2 14.99 2 15.04 2 15.08 C 2.04 15.57 2.43 15.96 2.92 16 C 2.96 16 3.01 16 3.1 16 C 5.73 16 8.37 16 11 16 Z M 11 16 C 12.67 16 14.33 16 16 16 M 9.5 16 C 9.5 17.66 8.16 19 6.5 19 C 4.84 19 3.5 17.66 3.5 16 M 12 5 C 12.18 5 12.35 5 12.53 5 C 13.73 5 14.33 5 14.82 5.3 C 15.3 5.6 15.57 6.14 16.11 7.21 C 17.07 9.14 18.04 11.07 19 13 M 18.14 11 C 18.37 10.83 18.6 10.67 18.82 10.5 C 19.09 10.3 19.22 10.21 19.31 10.08 C 19.37 10 19.42 9.9 19.45 9.8 C 19.5 9.65 19.5 9.49 19.5 9.16 C 19.5 8.54 19.5 8.23 19.37 8 C 19.28 7.85 19.15 7.72 19 7.63 C 18.77 7.5 18.46 7.5 17.84 7.5 C 17.39 7.5 16.95 7.5 16.5 7.5',
    ember: 'M 19 13 C 20.66 13 22 14.34 22 16 C 22 17.66 20.66 19 19 19 C 17.34 19 16 17.66 16 16 C 16 14.34 17.34 13 19 13 Z',
  ),

  calendar(
    'M 22 13 L 22 13.75 C 22 17.52 22 19.41 20.83 20.58 C 19.66 21.75 17.77 21.75 14 21.75 L 10 21.75 C 6.23 21.75 4.34 21.75 3.17 20.58 C 2 19.41 2 17.52 2 13.75 L 2 11.75 C 2 7.98 2 6.09 3.17 4.92 C 4.34 3.75 6.23 3.75 10 3.75 L 11.3 3.75 M 2.04 8.75 L 18.5 8.75 M 7 3.79 L 7 2.25 M 17 12.75 L 17.01 12.75 M 12 12.75 L 12.01 12.75 M 7 12.75 L 7.01 12.75 M 17 16.77 L 17.01 16.77 M 12 16.77 L 12.01 16.77 M 7 16.77 L 7.01 16.77',
    ember: 'M 14.4 3.75 C 17.77 3.75 19.66 3.75 20.83 4.92 C 21.7 5.79 21.93 7.06 21.98 9.6',
    // The second closes the line across the page too, on its way.
    gap: 'M 14.4 3.75 L 11.3 3.75 M 21.98 9.6 L 21.96 8.75 L 18.5 8.75 L 21.96 8.75 L 21.98 9.6 C 22 10.6 22 11.8 22 13',
  ),

  // The marks: an ember would take half of such a small shape.
  plus('M 4 12 L 20 12 M 12 4 L 12 20'),
  minus('M 4 12 L 20 12'),
  close('M 5 5 L 19 19 M 19 5 L 5 19'),
  check('M 5 13 L 9 17 L 19 7'),
  chevronLeft('M 15 5 L 9 12 L 15 19'),
  chevronRight('M 9 5 L 15 12 L 9 19'),
  chevronDown('M 5 9 L 12 15 L 19 9'),
  arrowRight('M 4 12 L 20 12 M 14 6 L 20 12 L 14 18'),
  refresh(
    'M 5 12 C 5 15.87 8.13 19 12 19 C 15.87 19 19 15.87 19 12 C 19 8.13 15.87 5 12 5 C 9.93 5 7.8 6 6.4 7.5 L 5 9 M 5 4.5 L 5 9 L 9.5 9',
  );

  const FoxGlyph(this.line, {this.ember, this.gap = ''});

  final String line;
  final String? ember;

  /// What joins the ember to the line where it stands apart: an icon in one
  /// colour is drawn whole.
  final String gap;
}

/// An icon beside a text or alone. It is never read out: the text or the button
/// says what it means. It is never mirrored in right to left.
class FoxIcon extends StatelessWidget {
  const FoxIcon(
    this.glyph, {
    super.key,
    this.size = FoxSize.icon,
    this.color,
    this.ember = true,
  });

  final FoxGlyph glyph;

  /// [FoxSize.icon], or [FoxSize.iconSm], which is always in one colour.
  final double size;

  /// The colour of the text around it when null.
  final Color? color;

  /// False where the whole icon has one colour: on an orange ground, in the
  /// colour of a state, or disabled.
  final bool ember;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _GlyphPainter(
          glyph,
          color:
              color ?? DefaultTextStyle.of(context).style.color ?? colors.text,
          ember: ember && size >= FoxSize.icon ? colors.action : null,
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, {required this.color, required this.ember});

  final FoxGlyph glyph;
  final Color color;

  /// Null for an icon in one colour.
  final Color? ember;

  static const _grid = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    // The shape is scaled and not the canvas: the line keeps its width at
    // every size.
    final scale = size.width / _grid;
    final matrix = Matrix4.diagonal3Values(scale, scale, 1).storage;
    void draw(String data, Color color) => canvas.drawPath(
      _path(data).transform(matrix),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = FoxStroke.icon
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final piece = glyph.ember;
    final ember = this.ember;
    if (piece == null || ember == null) {
      draw('${glyph.line} ${piece ?? ''} ${glyph.gap}', color);
    } else {
      draw(glyph.line, color);
      draw(piece, ember);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color || old.ember != ember;
}

Path _path(String data) {
  final path = Path();
  final parts = data.trim().split(RegExp(r'\s+')).iterator;
  double next() => double.parse((parts..moveNext()).current);
  while (parts.moveNext()) {
    switch (parts.current) {
      case 'M':
        path.moveTo(next(), next());
      case 'L':
        path.lineTo(next(), next());
      case 'C':
        path.cubicTo(next(), next(), next(), next(), next(), next());
      case 'Z':
        path.close();
      case final other:
        throw FormatException('Not a path command', other);
    }
  }
  return path;
}
