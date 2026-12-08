import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';

/// The tones of [FoxCountBadge] (docs/design/06-components.md, "Badges").
enum FoxCountBadgeTone {
  /// White on orange: accepted for a number of one or two digits.
  brand,

  /// On `bg/selected`.
  dark,

  /// Only on a selected or a coloured surface.
  light,
}

/// The heights of [FoxCountBadge]: 20 and 24.
enum FoxCountBadgeSize { sm, md }

/// The registry's «Count badge»: a count on an icon or a tab, a pill as wide
/// as its number and never narrower than high. Read, never pressed.
class FoxCountBadge extends StatelessWidget {
  const FoxCountBadge({
    super.key,
    required this.count,
    this.tone = FoxCountBadgeTone.brand,
    this.size = FoxCountBadgeSize.md,
  });

  final String count;
  final FoxCountBadgeTone tone;
  final FoxCountBadgeSize size;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final (height, style) = switch (size) {
      FoxCountBadgeSize.sm => (FoxSize.size20, FoxTextStyles.labelSm),
      FoxCountBadgeSize.md => (FoxSize.size24, FoxTextStyles.labelLg),
    };
    final (fill, label) = switch (tone) {
      FoxCountBadgeTone.brand => (colors.bgBrand, colors.textOnBrand),
      FoxCountBadgeTone.dark => (colors.bgSelected, colors.textOnSelected),
      FoxCountBadgeTone.light => (colors.bgOnSelected, colors.textPrimary),
    };
    return ConstrainedBox(
      constraints: BoxConstraints.tightFor(
        height: height,
      ).copyWith(minWidth: height),
      child: DecoratedBox(
        decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: FoxSpace.space6),
          child: Center(
            widthFactor: 1,
            child: Text(
              count,
              maxLines: 1,
              softWrap: false,
              style: style.copyWith(color: label),
            ),
          ),
        ),
      ),
    );
  }
}
