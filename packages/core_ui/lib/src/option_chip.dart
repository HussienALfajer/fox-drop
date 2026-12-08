import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';
import 'generated/fox_icons.dart';

/// The registry's «Option chip»: a choice inside an item, an add-on or a
/// size (docs/design/06-components.md, "Chips"). 44 high, with a mark that
/// fills with orange and a check when [selected], the label and an optional
/// [price]. It shares the chip's states and keeps its width in all of them.
class FoxOptionChip extends StatelessWidget {
  const FoxOptionChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.price,
    this.selected = false,
    this.statesController,
    this.focusNode,
    this.autofocus = false,
  });

  final String label;

  /// Shown at the end when not null («Show price»): «+15 ₺».
  final String? price;

  /// Called when the chip is tapped: the caller flips [selected].
  final VoidCallback? onPressed;
  final bool selected;
  final WidgetStatesController? statesController;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => FoxPressable(
    onPressed: onPressed,
    selected: selected,
    statesController: statesController,
    focusNode: focusNode,
    autofocus: autofocus,
    builder: (context, states) {
      final colors = foxColorsOf(context);
      final look = foxChipLook(colors, states, selected: selected);
      final disabled = states.contains(WidgetState.disabled);
      // On the track the price takes text/primary (06-components.md,
      // "Chips").
      final priceColor = disabled || selected || look.pressed
          ? look.label
          : colors.textAccent;
      return CustomPaint(
        painter: look.painter(Directionality.of(context)),
        child: SizedBox(
          height: FoxSize.size44,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: FoxSpace.space16,
              end: FoxSpace.space12,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: FoxSpace.space8,
              children: [
                _Mark(selected: selected, disabled: disabled),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: FoxTextStyles.titleSm.copyWith(color: look.label),
                  ),
                ),
                if (price case final price?)
                  Text(
                    price,
                    maxLines: 1,
                    softWrap: false,
                    style: FoxTextStyles.labelLg.copyWith(color: priceColor),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

// The round mark: an outline when free, orange with a check when selected.
class _Mark extends StatelessWidget {
  const _Mark({required this.selected, required this.disabled});

  final bool selected;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    return SizedBox.square(
      dimension: FoxSize.size20,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected
              ? colors.bgBrand
              : disabled
              ? null
              : colors.bgSurface,
          border: selected
              ? null
              : Border.all(
                  color: colors.borderStrong,
                  width: FoxStroke.strokeMedium,
                ),
        ),
        child: selected
            ? Center(
                child: FoxIcon(
                  FoxIcons.check,
                  size: FoxSize.size16,
                  glyph: colors.textOnBrand,
                  ember: colors.textOnBrand,
                ),
              )
            : null,
      ),
    );
  }
}
