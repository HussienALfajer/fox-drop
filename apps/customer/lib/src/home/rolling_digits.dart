import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import 'spring.dart';

/// [text] in one line, read from the left, whose digits roll to their new
/// values. Each stands in a place as wide as the widest digit, so what is
/// beside it does not move while they roll. A screen reader hears the button
/// it is in.
class RollingDigits extends StatelessWidget {
  const RollingDigits(this.text, {super.key, required this.style});

  final String text;

  /// With its colour.
  final TextStyle style;

  static final _parts = RegExp(r'\d|\D+');
  static final _digit = RegExp(r'^\d$');
  static final _curve = SpringCurve(FoxMotion.sheet);

  static Size _sizeOf(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final size = painter.size;
    painter.dispose();
    return size;
  }

  static Size _place(BuildContext context, TextStyle style) {
    var (width, height) = (0.0, 0.0);
    for (var digit = 0; digit < 10; digit++) {
      final size = _sizeOf(context, '$digit', style);
      width = math.max(width, size.width);
      height = math.max(height, size.height);
    }
    // Not a whole number: the digits would stand apart.
    return Size(width, height.ceilToDouble());
  }

  /// How wide [text] stands, for what shares its line.
  static double widthOf(BuildContext context, String text, TextStyle style) {
    final digit = _place(context, style).width;
    return _parts
        .allMatches(text)
        .map((part) => part[0]!)
        .fold(
          0,
          (width, part) =>
              width +
              (_digit.hasMatch(part)
                  ? digit
                  : _sizeOf(context, part, style).width.ceilToDouble()),
        );
  }

  @override
  Widget build(BuildContext context) {
    final place = _place(context, style);
    final still = MediaQuery.disableAnimationsOf(context);
    final parts = [for (final part in _parts.allMatches(text)) part[0]!];
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          for (final (i, part) in parts.indexed)
            if (_digit.hasMatch(part))
              // Counted from the end: a longer number grows at its start.
              TweenAnimationBuilder<double>(
                key: ValueKey(parts.length - i),
                tween: Tween(end: double.parse(part)),
                duration: still ? Duration.zero : _curve.time,
                curve: _curve,
                builder: (context, value, _) =>
                    _Rolled(value: value, place: place, style: style),
              )
            else
              SizedBox(
                key: ValueKey(parts.length - i),
                width: _sizeOf(context, part, style).width.ceilToDouble(),
                child: Text(
                  part,
                  maxLines: 1,
                  softWrap: false,
                  textDirection: TextDirection.ltr,
                  style: style,
                ),
              ),
        ],
      ),
    );
  }
}

/// A digit, or two of them on the way from one to the other.
class _Rolled extends StatelessWidget {
  const _Rolled({
    required this.value,
    required this.place,
    required this.style,
  });

  final double value;
  final Size place;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final low = value.floor();
    final gone = value - low;
    Widget digit(int digit, double at) => Positioned(
      top: at * place.height,
      left: 0,
      right: 0,
      child: Text(
        '$digit',
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: style,
      ),
    );
    return SizedBox.fromSize(
      size: place,
      child: ClipRect(
        child: Stack(
          children: [
            // The spring goes a little past its end.
            if (low >= 0 && low <= 9) digit(low, -gone),
            if (gone > 0 && low + 1 <= 9 && low + 1 >= 0)
              digit(low + 1, 1 - gone),
          ],
        ),
      ),
    );
  }
}
