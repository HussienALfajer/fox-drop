import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_icon.dart';
import 'generated/fox_icons.dart';

/// The theme's [FoxColors]; light when the theme has none.
FoxColors foxColorsOf(BuildContext context) =>
    Theme.of(context).extension<FoxColors>() ?? FoxColors.light;

/// The family's corners (docs/design/rules.md, "Shape"): [radius] on three
/// corners and a square bottom end corner, the bottom left in right to left.
BorderRadius foxBoxRadius(double radius, TextDirection direction) =>
    foxBoxRadiusDirectional(radius).resolve(direction);

/// [foxBoxRadius] before the direction is known: for a decoration.
BorderRadiusDirectional foxBoxRadiusDirectional(double radius) =>
    BorderRadiusDirectional.only(
      topStart: Radius.circular(radius),
      topEnd: Radius.circular(radius),
      bottomStart: Radius.circular(radius),
      bottomEnd: const Radius.circular(FoxRadius.radiusNone),
    );

/// The cards' mark (06-components.md, "Cards"): a filled orange quarter
/// circle of 20 whose round corner points into the card. Placed by the card
/// in its square bottom end corner, so it flips with the direction.
class FoxEmber extends StatelessWidget {
  const FoxEmber({super.key});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: FoxSize.size20,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: foxColorsOf(context).bgBrand,
        borderRadius: const BorderRadiusDirectional.only(
          topStart: Radius.circular(FoxSize.size20),
        ),
      ),
    ),
  );
}

/// The frame of the cards (06-components.md, "Cards"): the family's shape
/// with [fill] and an [outline] drawn inside, the ember in the square corner
/// and, when [selected], the check at the top end.
class FoxCardFrame extends StatelessWidget {
  const FoxCardFrame({
    super.key,
    required this.fill,
    required this.padding,
    required this.child,
    this.outline,
    this.outlineWidth = FoxStroke.strokeThin,
    this.selected = false,
    double? sides,
  }) : sides = sides ?? padding;

  final Color fill;
  final Color? outline;
  final double outlineWidth;
  final bool selected;

  /// The padding at the top and the bottom.
  final double padding;

  /// The padding at the start and the end; [padding] when null.
  final double sides;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final radius = foxBoxRadius(FoxRadius.radiusSm, Directionality.of(context));
    return CustomPaint(
      painter: FoxBoxPainter(
        borderRadius: radius,
        ringRadius: radius,
        fill: fill,
        outline: outline,
        outlineWidth: outlineWidth,
      ),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: padding, horizontal: sides),
            child: child,
          ),
          const PositionedDirectional(end: 0, bottom: 0, child: FoxEmber()),
          if (selected)
            PositionedDirectional(
              top: padding,
              end: sides,
              child: SizedBox.square(
                dimension: FoxSize.size20,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.bgBrand,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: FoxIcon(
                      FoxIcons.check,
                      size: FoxSize.size16,
                      glyph: colors.textOnBrand,
                      ember: colors.textOnBrand,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// How a chip of either kind looks in [states] (06-components.md, "Chips").
FoxChipLook foxChipLook(
  FoxColors colors,
  Set<WidgetState> states, {
  required bool selected,
}) {
  final disabled = states.contains(WidgetState.disabled);
  final pressed = !disabled && states.contains(WidgetState.pressed);
  final focused = states.contains(WidgetState.focused);
  final ring = focused ? colors.borderSelected : null;
  if (disabled) {
    return FoxChipLook(
      selected: selected,
      fill: colors.bgTrack,
      label: colors.textSecondary,
      ember: colors.textSecondary,
      ring: ring,
    );
  }
  // A selected chip has no pressed drawing of its own (06 "Open").
  if (selected) {
    return FoxChipLook(
      selected: true,
      fill: colors.bgSelected,
      label: colors.textOnSelected,
      ember: colors.iconBrand,
      ring: ring,
    );
  }
  return FoxChipLook(
    selected: false,
    fill: pressed ? colors.bgTrack : colors.bgSurface,
    outline: colors.borderDefault,
    label: colors.textPrimary,
    ember: colors.iconBrand,
    pressed: pressed,
    ring: ring,
  );
}

/// The colours and shape of a chip, from [foxChipLook].
class FoxChipLook {
  const FoxChipLook({
    required this.selected,
    required this.fill,
    required this.label,
    required this.ember,
    this.outline,
    this.pressed = false,
    this.ring,
  });

  /// The buttons' shape when selected, a pill otherwise.
  final bool selected;
  final Color fill;
  final Color? outline;
  final Color label;
  final Color ember;
  final bool pressed;
  final Color? ring;

  FoxBoxPainter painter(TextDirection direction) {
    final BorderRadius shape = selected
        ? foxBoxRadius(FoxRadius.radiusSm, direction)
        : const BorderRadius.all(Radius.circular(FoxRadius.radiusFull));
    final BorderRadius ringShape = selected
        ? foxBoxRadius(FoxRadius.radiusMd, direction)
        : const BorderRadius.all(Radius.circular(FoxRadius.radiusFull));
    return FoxBoxPainter(
      borderRadius: shape,
      ringRadius: ringShape,
      fill: fill,
      outline: outline,
      outlineWidth: FoxStroke.strokeThin,
      ring: ring,
    );
  }
}

/// Draws a box of the family: its [fill], its [outline] drawn inside the box
/// (so the size never changes), and the focus [ring] outside it.
class FoxBoxPainter extends CustomPainter {
  FoxBoxPainter({
    required this.borderRadius,
    required this.ringRadius,
    this.fill,
    this.fillOutset = EdgeInsets.zero,
    this.outline,
    this.outlineWidth = FoxStroke.strokeMedium,
    this.ring,
    this.ringOutset = const EdgeInsets.all(FoxSpace.space4),
  });

  /// The box's corners, resolved for the text direction.
  final BorderRadius borderRadius;

  final Color? fill;

  /// How far the fill reaches outside the box: a link's pressed highlight.
  final EdgeInsets fillOutset;
  final Color? outline;
  final double outlineWidth;

  /// The focus ring's colour; null when the box is not focused.
  final Color? ring;

  /// The ring's corners, the square one included.
  final BorderRadius ringRadius;

  /// How far the ring's outer edge sits outside the box.
  final EdgeInsets ringOutset;

  @override
  void paint(Canvas canvas, Size size) {
    final box = borderRadius.toRRect(Offset.zero & size);
    if (fill case final fill?) {
      canvas.drawRRect(
        borderRadius.toRRect(fillOutset.inflateRect(Offset.zero & size)),
        Paint()..color = fill,
      );
    }
    if (outline case final outline?) {
      canvas.drawRRect(
        box.deflate(outlineWidth / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineWidth
          ..color = outline,
      );
    }
    if (ring case final ring?) {
      canvas.drawRRect(
        ringRadius
            .toRRect(ringOutset.inflateRect(Offset.zero & size))
            .deflate(FoxStroke.strokeThick / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = FoxStroke.strokeThick
          ..color = ring,
      );
    }
  }

  @override
  bool shouldRepaint(FoxBoxPainter old) =>
      old.borderRadius != borderRadius ||
      old.fill != fill ||
      old.fillOutset != fillOutset ||
      old.outline != outline ||
      old.outlineWidth != outlineWidth ||
      old.ring != ring ||
      old.ringRadius != ringRadius ||
      old.ringOutset != ringOutset;
}

/// The three dots of a loading control, in its label's colour.
class FoxLoadingDots extends StatelessWidget {
  const FoxLoadingDots({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget dot(double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: FoxSpace.space6,
      children: [dot(FoxSize.size6), dot(FoxSize.size8), dot(FoxSize.size6)],
    );
  }
}

/// Shows [content], or the loading dots over it with the content hidden by
/// opacity: the control keeps its size and its label is still read.
class FoxLoadingSwap extends StatelessWidget {
  const FoxLoadingSwap({
    super.key,
    required this.loading,
    required this.color,
    required this.content,
  });

  final bool loading;
  final Color color;
  final Widget content;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Opacity(
        opacity: loading ? 0 : 1,
        alwaysIncludeSemantics: true,
        child: content,
      ),
      if (loading) FoxLoadingDots(color: color),
    ],
  );
}

/// The interaction shared by the family: taps, the keyboard, focus, the
/// states and the semantics. [builder] draws the control for the current
/// [WidgetState]s: `disabled` when [onPressed] is null, `pressed` while a
/// finger is down, `focused` while the keyboard focus is shown. A given
/// [statesController] can force a state (the goldens do).
///
/// A control smaller than [minTouch] is laid out at that size with the drawn
/// control centred in it, so its touch area is at least 48 (rules.md,
/// "Components"); null leaves the size alone.
class FoxPressable extends StatefulWidget {
  const FoxPressable({
    super.key,
    required this.onPressed,
    required this.builder,
    this.blocked = false,
    this.statesController,
    this.focusNode,
    this.autofocus = false,
    this.link = false,
    this.semanticLabel,
    this.selected,
    this.minTouch = FoxSize.size48,
  });

  final VoidCallback? onPressed;

  /// Looks enabled but takes no tap: a loading control.
  final bool blocked;

  final Widget Function(BuildContext context, Set<WidgetState> states) builder;
  final WidgetStatesController? statesController;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Read as a link instead of a button.
  final bool link;

  /// The label read for a control without text, such as an icon button.
  final String? semanticLabel;

  /// Read as selected or not: a chip. Null for a control without selection.
  final bool? selected;
  final double? minTouch;

  @override
  State<FoxPressable> createState() => _FoxPressableState();
}

class _FoxPressableState extends State<FoxPressable> {
  WidgetStatesController? _owned;

  WidgetStatesController get _states =>
      widget.statesController ?? (_owned ??= WidgetStatesController());

  bool get _active => widget.onPressed != null && !widget.blocked;

  @override
  void initState() {
    super.initState();
    _states.addListener(_changed);
    _states.update(WidgetState.disabled, widget.onPressed == null);
  }

  @override
  void didUpdateWidget(FoxPressable old) {
    super.didUpdateWidget(old);
    if (old.statesController != widget.statesController) {
      (old.statesController ?? _owned)?.removeListener(_changed);
      _states.addListener(_changed);
    }
    _states.update(WidgetState.disabled, widget.onPressed == null);
    if (!_active) _states.update(WidgetState.pressed, false);
  }

  @override
  void dispose() {
    _states.removeListener(_changed);
    _owned?.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _press(bool down) => _states.update(WidgetState.pressed, down);

  @override
  Widget build(BuildContext context) {
    Widget child = widget.builder(context, _states.value);
    if (widget.minTouch case final min?) {
      child = ConstrainedBox(
        constraints: BoxConstraints(minWidth: min, minHeight: min),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      );
    }
    final enabled = widget.onPressed != null;
    return Semantics(
      container: true,
      button: !widget.link,
      link: widget.link,
      enabled: enabled,
      label: widget.semanticLabel,
      selected: widget.selected,
      child: FocusableActionDetector(
        enabled: enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _active
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (shown) =>
            _states.update(WidgetState.focused, shown),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (_active) widget.onPressed!();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _active ? (_) => _press(true) : null,
          onTapUp: _active ? (_) => _press(false) : null,
          onTapCancel: _active ? () => _press(false) : null,
          onTap: _active ? widget.onPressed : null,
          child: child,
        ),
      ),
    );
  }
}
