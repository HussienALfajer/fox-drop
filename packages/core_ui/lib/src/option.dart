import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

/// One of a list to choose from, on a row of its own with what it adds to the
/// price: a circle where one is taken, a tick box where [several] are. The
/// whole row is pressed.
class FoxOption extends StatelessWidget {
  const FoxOption({
    super.key,
    required this.label,
    required this.chosen,
    required this.onPressed,
    this.several = false,
    this.price,
    this.priceShown,
    this.reason,
  });

  final String label;
  final bool chosen;
  final bool several;

  /// What it adds, such as «+150 ₺».
  final String? price;

  /// Shows the price in place of its plain text, in the style given to it: an
  /// amount that rolls. [price] is still what is read out.
  final Widget Function(TextStyle style)? priceShown;

  /// Why it cannot be chosen, under its name.
  final String? reason;

  /// Null when it cannot be chosen.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final off = onPressed == null;
    final priceStyle = FoxType.label.copyWith(
      color: chosen && !off ? colors.text : colors.text2,
    );
    final shown =
        priceShown?.call(priceStyle) ??
        switch (price) {
          final price? => Text(price, style: priceStyle),
          null => null,
        };
    return FoxPress(
      label: label,
      value: price == null && reason == null
          ? null
          : [?price, ?reason].join('، '),
      checked: chosen,
      oneOf: !several,
      radius: FoxRadius.sm,
      held: colors.sunken,
      onPressed: onPressed,
      child: Container(
        constraints: const BoxConstraints(minHeight: _height),
        padding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.lg,
          vertical: FoxSpace.sm,
        ),
        child: Row(
          spacing: FoxSpace.md,
          children: [
            OptionMark(chosen: chosen, several: several, off: off),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: (chosen && !off ? FoxType.strong : FoxType.body)
                        .copyWith(color: off ? colors.text2 : colors.text),
                  ),
                  if (reason case final reason?)
                    Text(
                      reason,
                      style: FoxType.caption.copyWith(color: colors.text2),
                    ),
                ],
              ),
            ),
            if (shown != null)
              // A long one shrinks before it takes the room of the words.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * _most,
                ),
                child: FittedBox(fit: BoxFit.scaleDown, child: shown),
              ),
          ],
        ),
      ),
    );
  }

  static const _height = 52.0;
  static const _most = 0.34;
}

/// The circle of a [FoxOption], or the tick box it shares with `FoxTick`.
class OptionMark extends StatefulWidget {
  const OptionMark({
    super.key,
    required this.chosen,
    required this.several,
    this.off = false,
    this.bad = false,
  });

  final bool chosen;
  final bool several;
  final bool off;

  /// Whether it is refused as it is.
  final bool bad;

  @override
  State<OptionMark> createState() => _OptionMarkState();
}

class _OptionMarkState extends State<OptionMark>
    with SingleTickerProviderStateMixin {
  static const _dot = 10.0;

  late final _fill = AnimationController.unbounded(
    vsync: this,
    value: widget.chosen ? 1 : 0,
  );

  @override
  void didUpdateWidget(OptionMark old) {
    super.didUpdateWidget(old);
    if (old.chosen == widget.chosen) return;
    final to = widget.chosen ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _fill.value = to;
    } else {
      _fill.animateWith(
        SpringSimulation(
          widget.chosen ? FoxMotion.settle : FoxMotion.lead,
          _fill.value,
          to,
          0,
          snapToEnd: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  BoxDecoration _shape(Color? color, [Color? edge]) => BoxDecoration(
    color: color,
    shape: widget.several ? BoxShape.rectangle : BoxShape.circle,
    borderRadius: widget.several ? BorderRadius.circular(FoxRadius.sm) : null,
    border: edge == null
        ? null
        : Border.all(color: edge, width: FoxStroke.thick),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final alpha = widget.off ? 0.5 : 1.0;
    final edge = widget.bad ? colors.bad : colors.outline;
    return SizedBox.square(
      dimension: FoxSize.icon,
      child: AnimatedBuilder(
        animation: _fill,
        builder: (context, _) {
          final fill = _fill.value;
          // Soon in its full colour, so that only its size is seen to move.
          final shown = (fill * 4).clamp(0.0, 1.0) * alpha;
          return Stack(
            fit: StackFit.expand,
            children: [
              // Gone once it is covered, else it shows through what is off.
              if (fill < 1)
                DecoratedBox(
                  decoration: _shape(null, edge.withValues(alpha: alpha)),
                ),
              if (fill > 0)
                Transform.scale(
                  scale: fill,
                  child: DecoratedBox(
                    decoration: _shape(
                      colors.action.withValues(alpha: shown),
                      widget.bad ? colors.bad : null,
                    ),
                    child: Center(
                      child: widget.several
                          ? FoxIcon(
                              FoxGlyph.check,
                              size: FoxSize.iconSm,
                              color: colors.onAction.withValues(alpha: shown),
                            )
                          : SizedBox.square(
                              dimension: _dot,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colors.onAction.withValues(
                                    alpha: shown,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
