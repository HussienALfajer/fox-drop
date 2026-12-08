import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';
import 'generated/fox_icons.dart';

/// The sides of [FoxStepBadge]: 28 and 40.
enum FoxStepBadgeSize { md, lg }

/// Where a step stands. The registry's `State` of «Step badge»: the badge's
/// content, not an interaction.
enum FoxStepBadgeState {
  /// «You are here»: the buttons' shape in orange.
  current,

  /// A circle with a check.
  done,

  /// A circle with the number in `text/primary`.
  upcoming,
}

/// The registry's «Step badge»: one step of an order or of a task
/// (06-components.md, "Badges").
class FoxStepBadge extends StatelessWidget {
  const FoxStepBadge({
    super.key,
    required this.number,
    this.size = FoxStepBadgeSize.md,
    this.state = FoxStepBadgeState.upcoming,
  });

  final String number;
  final FoxStepBadgeSize size;
  final FoxStepBadgeState state;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final (side, radius, style, iconSize) = switch (size) {
      FoxStepBadgeSize.md => (
        FoxSize.size28,
        FoxRadius.radiusXs,
        FoxTextStyles.headingXs,
        FoxSize.size16,
      ),
      FoxStepBadgeSize.lg => (
        FoxSize.size40,
        FoxRadius.radiusSm,
        FoxTextStyles.headingLg,
        FoxSize.size24,
      ),
    };
    final decoration = switch (state) {
      FoxStepBadgeState.current => BoxDecoration(
        color: colors.bgBrand,
        borderRadius: foxBoxRadiusDirectional(radius),
      ),
      FoxStepBadgeState.done => BoxDecoration(
        color: colors.bgSelected,
        shape: BoxShape.circle,
      ),
      FoxStepBadgeState.upcoming => BoxDecoration(
        color: colors.bgTrack,
        shape: BoxShape.circle,
      ),
    };
    return SizedBox.square(
      dimension: side,
      child: DecoratedBox(
        decoration: decoration,
        child: Center(
          child: state == FoxStepBadgeState.done
              ? FoxIcon(
                  FoxIcons.check,
                  size: iconSize,
                  glyph: colors.textOnSelected,
                  ember: colors.iconBrand,
                )
              : Text(
                  number,
                  maxLines: 1,
                  style: style.copyWith(
                    color: state == FoxStepBadgeState.current
                        ? colors.textOnBrand
                        : colors.textPrimary,
                  ),
                ),
        ),
      ),
    );
  }
}
