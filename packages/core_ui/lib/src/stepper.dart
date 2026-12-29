import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

/// How many, between «−» and «+». An end that is reached is off.
class FoxStepper extends StatelessWidget {
  const FoxStepper({
    super.key,
    required this.value,
    required this.spoken,
    required this.lessLabel,
    required this.moreLabel,
    required this.onLess,
    required this.onMore,
  }) : _small = false;

  /// The orange one on a row, over a photo or beside it: «+» alone at 0, and
  /// from 1 it opens from behind «+», which stays where it is at the end. «−»
  /// is the trash at 1.
  const FoxStepper.small({
    super.key,
    required this.value,
    required this.spoken,
    required this.lessLabel,
    required this.moreLabel,
    required this.onLess,
    required this.onMore,
  }) : _small = true;

  /// How wide the small one is when open, with a number of up to two digits.
  static const smallWidth = FoxSize.touch * 2 + _smallNumber;
  static const _smallNumber = 28.0;

  final bool _small;
  final int value;

  /// The number as a screen reader says it, such as «الكمية 2».
  final String spoken;
  final String lessLabel;
  final String moreLabel;
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  static const _number = 40.0;

  /// How wide it is when its number is [number] wide, for what stands beside it.
  static double widthOf(double number) =>
      FoxSize.touch * 2 +
      FoxStroke.thick * 2 +
      (number > _number ? number : _number);

  @override
  Widget build(BuildContext context) {
    if (_small) return _Small(this);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      constraints: const BoxConstraints(minHeight: FoxSize.main),
      decoration: BoxDecoration(
        color: colors.sunken,
        borderRadius: BorderRadius.circular(FoxRadius.full),
      ),
      padding: const EdgeInsets.symmetric(horizontal: FoxStroke.thick),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Side(
            side: 'less',
            glyph: FoxGlyph.minus,
            label: lessLabel,
            onPressed: onLess,
          ),
          Semantics(
            container: true,
            liveRegion: true,
            label: spoken,
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: _number),
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: FoxType.name.copyWith(color: colors.text),
              ),
            ),
          ),
          _Side(
            side: 'more',
            glyph: FoxGlyph.plus,
            label: moreLabel,
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}

class _Small extends StatefulWidget {
  const _Small(this.stepper);

  final FoxStepper stepper;

  @override
  State<_Small> createState() => _SmallState();
}

class _SmallState extends State<_Small> with SingleTickerProviderStateMixin {
  /// How far it is open, from 0 to 1, a little past it as it springs.
  late final _way = AnimationController.unbounded(
    vsync: this,
    value: widget.stepper.value > 0 ? 1 : 0,
  )..addListener(_closed);

  /// It is seen once there is room for it behind «+».
  late final Animation<double> _seen = _way.drive(
    CurveTween(curve: const _FromHalf()),
  );

  /// Below this share it is closed.
  static const _shut = 0.02;

  /// What it holds, and while it closes what it held last.
  late int _value = widget.stepper.value;
  bool get _open => _value > 0;

  void _closed() {
    if (widget.stepper.value > 0 || !_open || _way.value > _shut) return;
    _way.stop();
    setState(() => _value = 0);
  }

  @override
  void didUpdateWidget(_Small old) {
    super.didUpdateWidget(old);
    final value = widget.stepper.value;
    final opens = value > 0;
    if (opens) _value = value;
    if (opens == old.stepper.value > 0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _value = value;
      _way.value = opens ? 1 : 0;
      return;
    }
    _way.animateWith(
      SpringSimulation(
        FoxMotion.soft,
        _way.value,
        opens ? 1 : 0,
        _way.velocity,
        snapToEnd: true,
      ),
    );
  }

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final stepper = widget.stepper;
    final closing = stepper.value == 0;
    final off = stepper.onMore == null;
    return CustomPaint(
      painter: _Ground(
        way: _way,
        color: switch ((_open, off)) {
          (true, _) => colors.action,
          (false, true) => colors.sunken,
          (false, false) => colors.surface,
        },
        edge: _open ? null : colors.line,
        ring: colors.canvas,
        direction: Directionality.of(context),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_open)
            IgnorePointer(
              ignoring: closing,
              child: ExcludeSemantics(
                excluding: closing,
                // smooth: one icon and one number.
                child: FadeTransition(
                  opacity: _seen,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Side(
                        side: 'less',
                        glyph: _value == 1 ? FoxGlyph.trash : FoxGlyph.minus,
                        label: stepper.lessLabel,
                        color: colors.onAction,
                        size: FoxSize.iconSm,
                        onPressed: stepper.onLess,
                      ),
                      Semantics(
                        container: true,
                        liveRegion: true,
                        label: stepper.spoken,
                        excludeSemantics: true,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: FoxStepper._smallNumber,
                          ),
                          child: Text(
                            '$_value',
                            textAlign: TextAlign.center,
                            style: FoxType.name.copyWith(
                              color: colors.onAction,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          _Side(
            side: 'more',
            glyph: FoxGlyph.plus,
            label: stepper.moreLabel,
            color: switch ((_open, off)) {
              (true, false) => colors.onAction,
              (_, true) => colors.text2,
              (false, false) => colors.text,
            },
            // On the orange a quieter ink alone would not say that it is off.
            ground: _open && off ? colors.sunken : null,
            size: FoxSize.iconSm,
            onPressed: stepper.onMore,
          ),
        ],
      ),
    );
  }
}

/// From 0 at the half of the way to 1 at its end.
class _FromHalf extends Curve {
  const _FromHalf();

  @override
  double transform(double t) => ((t - 0.5) * 2).clamp(0, 1);
}

/// The ground of the small one, from the circle behind «+» to its whole width.
class _Ground extends CustomPainter {
  _Ground({
    required this.way,
    required this.color,
    required this.edge,
    required this.ring,
    required this.direction,
  }) : super(repaint: way);

  final Animation<double> way;
  final Color color;
  final Color? edge;

  /// What parts it from a photo under it.
  final Color ring;
  final TextDirection direction;

  static const _ring = FoxSpace.xs;

  @override
  void paint(Canvas canvas, Size size) {
    final shut = size.height;
    final width = shut + (size.width - shut) * (way.value < 0 ? 0 : way.value);
    final around = RRect.fromRectAndRadius(
      direction == TextDirection.rtl
          ? Rect.fromLTWH(0, 0, width, size.height)
          : Rect.fromLTWH(size.width - width, 0, width, size.height),
      const Radius.circular(FoxRadius.full),
    );
    final ground = around.deflate(_ring);
    canvas
      ..drawRRect(around, Paint()..color = ring)
      ..drawRRect(ground, Paint()..color = color);
    if (edge case final edge?) {
      canvas.drawRRect(
        ground.deflate(FoxStroke.thin / 2),
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = FoxStroke.thin,
      );
    }
  }

  @override
  bool shouldRepaint(_Ground old) =>
      color != old.color ||
      edge != old.edge ||
      ring != old.ring ||
      direction != old.direction;
}

class _Side extends StatelessWidget {
  const _Side({
    required this.side,
    required this.glyph,
    required this.label,
    required this.onPressed,
    this.color,
    this.ground,
    this.size = FoxSize.icon,
  });

  /// `less` or `more`, for the key of what is pressed.
  final String side;
  final FoxGlyph glyph;
  final String label;
  final VoidCallback? onPressed;

  /// The text's colour when null, and quieter when it is off.
  final Color? color;

  /// A disc behind the icon, or null for none.
  final Color? ground;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return FoxPress(
      key: Key('stepper-$side'),
      label: label,
      onPressed: onPressed,
      child: SizedBox.square(
        dimension: FoxSize.touch,
        child: Center(
          child: Container(
            width: FoxSize.chip,
            height: FoxSize.chip,
            alignment: Alignment.center,
            decoration: ground == null
                ? null
                : BoxDecoration(color: ground, shape: BoxShape.circle),
            child: FoxIcon(
              glyph,
              size: size,
              color: color ?? (onPressed == null ? colors.text2 : colors.text),
            ),
          ),
        ),
      ),
    );
  }
}
