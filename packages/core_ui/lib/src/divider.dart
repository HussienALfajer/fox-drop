import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';

/// The kinds of [FoxDivider] (docs/design/06-components.md, "Basics").
enum FoxDividerKind {
  /// Between the rows of one group.
  solid,

  /// Before a total, as on a paper receipt.
  dashed,
}

/// The registry's «Divider»: a 1 px `border/divider` line across the width.
/// It separates rows inside a card; groups are separated by space or cards.
class FoxDivider extends StatelessWidget {
  const FoxDivider({super.key, this.kind = FoxDividerKind.solid});

  final FoxDividerKind kind;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: FoxStroke.strokeThin,
    child: CustomPaint(
      painter: _LinePainter(foxColorsOf(context).borderDivider, kind),
    ),
  );
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.color, this.kind);

  final Color color;
  final FoxDividerKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    if (kind == FoxDividerKind.solid) {
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }
    // Dashes and gaps of 4, as the Figma line's dash pattern.
    for (var x = 0.0; x < size.width; x += FoxSpace.space4 * 2) {
      final end = x + FoxSpace.space4;
      canvas.drawRect(
        Rect.fromLTRB(x, 0, end < size.width ? end : size.width, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.color != color || old.kind != kind;
}
