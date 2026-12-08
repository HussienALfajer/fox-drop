import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';
import 'generated/fox_icons.dart';

/// The heights of [FoxQuantityStepper]: `sm` 36 in a cart row and on a card,
/// `lg` 44 on the item screen.
enum FoxQuantityStepperSize { sm, lg }

/// The registry's «Quantity stepper»: the add button, opened
/// (docs/design/06-components.md, "Quantity stepper"). A frame in the
/// buttons' shape holds a minus, the [quantity] and a plus. At one the minus
/// is a red bin that calls [onRemove]; at [max] the plus turns to the track
/// and does nothing. Disabled when every callback is null.
///
/// Each inner button is its own control: its own pressed look, focus ring,
/// spoken label and a 48 touch area, so the stepper is laid out 48 high and
/// a little wider than its frame, which is centred in it.
class FoxQuantityStepper extends StatelessWidget {
  const FoxQuantityStepper({
    super.key,
    required this.quantity,
    required this.incrementLabel,
    required this.decrementLabel,
    required this.removeLabel,
    this.max,
    this.onIncrement,
    this.onDecrement,
    this.onRemove,
    this.size = FoxQuantityStepperSize.sm,
    this.incrementStatesController,
    this.decrementStatesController,
  });

  final int quantity;

  /// The limit: at it the plus does nothing. Null for none.
  final int? max;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  /// Called by the minus at one: the item leaves the cart.
  final VoidCallback? onRemove;
  final FoxQuantityStepperSize size;

  /// The spoken labels of the plus, the minus and the bin.
  final String incrementLabel;
  final String decrementLabel;
  final String removeLabel;

  /// Force a state on the plus or the minus (the goldens do).
  final WidgetStatesController? incrementStatesController;
  final WidgetStatesController? decrementStatesController;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final disabled =
        onIncrement == null && onDecrement == null && onRemove == null;
    final atOne = quantity <= 1;
    final atMax = max != null && quantity >= max!;
    final (frame, button, gap, iconSize, style, quantityWidth) = switch (size) {
      FoxQuantityStepperSize.sm => (
        FoxSize.size36,
        FoxSize.size28,
        FoxSpace.space4,
        FoxSize.size16,
        FoxTextStyles.titleSm,
        FoxSize.size20,
      ),
      FoxQuantityStepperSize.lg => (
        FoxSize.size44,
        FoxSize.size36,
        FoxSpace.space8,
        FoxSize.size20,
        FoxTextStyles.headingMd,
        FoxSize.size28,
      ),
    };
    const pad = FoxSpace.space4;
    const touch = FoxSize.size48;
    final frameWidth = pad * 2 + button * 2 + gap * 2 + quantityWidth;
    // How far each 48 touch area reaches past the frame's sides.
    final reach = touch / 2 - pad - button / 2;
    final outside = reach > 0 ? reach : FoxSpace.space0;
    final direction = Directionality.of(context);
    final frameRadius = foxBoxRadius(FoxRadius.radiusSm, direction);

    Widget inner({
      required String label,
      required VoidCallback? onPressed,
      required WidgetStatesController? states,
      required _Inner look,
    }) => FoxPressable(
      onPressed: onPressed,
      semanticLabel: label,
      statesController: states,
      builder: (context, states) {
        final off = states.contains(WidgetState.disabled);
        final pressed = !off && states.contains(WidgetState.pressed);
        final corner = pressed ? FoxRadius.radiusXs : FoxRadius.radiusSm;
        return CustomPaint(
          painter: FoxBoxPainter(
            borderRadius: look.square
                ? foxBoxRadius(corner, direction)
                : BorderRadius.circular(corner),
            ringRadius: look.square
                ? foxBoxRadius(FoxRadius.radiusMd, direction)
                : BorderRadius.circular(FoxRadius.radiusMd),
            fill: look.fill,
            ring: states.contains(WidgetState.focused)
                ? colors.borderSelected
                : null,
          ),
          child: SizedBox.square(
            dimension: button,
            child: Center(
              child: FoxIcon(
                look.icon,
                size: iconSize,
                glyph: look.glyph,
                ember: look.ember,
              ),
            ),
          ),
        );
      },
    );

    final onMinus = atOne ? onRemove : onDecrement;
    // A button without its callback takes the disabled look, so it never
    // looks active while it does nothing.
    final minus = disabled || onMinus == null
        ? _Inner(
            icon: atOne ? FoxIcons.trash : FoxIcons.minus,
            glyph: colors.textSecondary,
            ember: colors.textSecondary,
          )
        : atOne
        ? _Inner(
            icon: FoxIcons.trash,
            fill: colors.bgDangerSubtle,
            glyph: colors.textDanger,
            ember: colors.textPrimary,
          )
        : _Inner(
            icon: FoxIcons.minus,
            fill: colors.bgInset,
            glyph: colors.textPrimary,
            ember: colors.iconBrand,
          );
    final plus = disabled || (onIncrement == null && !atMax)
        ? _Inner(
            icon: FoxIcons.plus,
            glyph: colors.textSecondary,
            ember: colors.textSecondary,
            square: true,
          )
        : atMax
        ? _Inner(
            icon: FoxIcons.plus,
            fill: colors.bgTrack,
            glyph: colors.textSecondary,
            ember: colors.textSecondary,
            square: true,
          )
        : _Inner(
            icon: FoxIcons.plus,
            fill: colors.bgBrand,
            glyph: colors.textOnBrand,
            ember: colors.textOnBrand,
            square: true,
          );
    final buttonStart = outside + pad + button / 2 - touch / 2;

    return SizedBox(
      width: frameWidth + outside * 2,
      height: touch,
      child: Stack(
        children: [
          PositionedDirectional(
            start: outside,
            top: (touch - frame) / 2,
            width: frameWidth,
            height: frame,
            child: CustomPaint(
              painter: FoxBoxPainter(
                borderRadius: frameRadius,
                ringRadius: frameRadius,
                fill: disabled ? colors.bgTrack : colors.bgSurface,
                outline: disabled ? null : colors.borderDefault,
                outlineWidth: FoxStroke.strokeThin,
              ),
            ),
          ),
          Center(
            // A large text or a long quantity shrinks to the box rather
            // than being cut.
            child: SizedBox(
              width: quantityWidth,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$quantity',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: style.copyWith(
                    color: disabled ? colors.textSecondary : colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            start: buttonStart,
            top: 0,
            child: inner(
              label: atOne ? removeLabel : decrementLabel,
              onPressed: onMinus,
              states: decrementStatesController,
              look: minus,
            ),
          ),
          PositionedDirectional(
            end: buttonStart,
            top: 0,
            child: inner(
              label: incrementLabel,
              onPressed: atMax ? null : onIncrement,
              states: incrementStatesController,
              look: plus,
            ),
          ),
        ],
      ),
    );
  }
}

// How one inner button looks: the minus has the radius on four corners, the
// plus the square bottom end corner of the brand icon button.
class _Inner {
  const _Inner({
    required this.icon,
    required this.glyph,
    required this.ember,
    this.fill,
    this.square = false,
  });

  final FoxIconData icon;
  final Color? fill;
  final Color glyph;
  final Color ember;
  final bool square;
}
