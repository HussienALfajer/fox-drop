import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';

/// The sizes of [FoxNumberCard]: `lg` has wider sides and a larger numeral.
enum FoxNumberCardSize { md, lg }

/// The tones of [FoxNumberCard] (docs/design/06-components.md, "Cards").
enum FoxNumberCardTone { surface, dark, danger }

/// The registry's «Number card»: the card with fixed content, for one figure
/// read at a glance: a [caption], one large [value] with an optional [unit],
/// and an optional [note]. Never for a list.
class FoxNumberCard extends StatelessWidget {
  const FoxNumberCard({
    super.key,
    required this.caption,
    required this.value,
    this.unit,
    this.note,
    this.size = FoxNumberCardSize.md,
    this.tone = FoxNumberCardTone.surface,
  });

  final String caption;
  final String value;

  /// Shown after the value when not null («Show unit»).
  final String? unit;

  /// Shown under the value when not null («Show note»).
  final String? note;
  final FoxNumberCardSize size;
  final FoxNumberCardTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final (sides, captionStyle, valueStyle, unitStyle) = switch (size) {
      FoxNumberCardSize.md => (
        FoxSpace.space16,
        FoxTextStyles.labelMd,
        FoxTextStyles.numeralSm,
        FoxTextStyles.headingXs,
      ),
      FoxNumberCardSize.lg => (
        FoxSpace.space20,
        FoxTextStyles.labelLg,
        FoxTextStyles.numeralLg,
        FoxTextStyles.headingSm,
      ),
    };
    final (fill, outline, quiet, ink) = switch (tone) {
      FoxNumberCardTone.surface => (
        colors.bgSurface,
        colors.borderDefault,
        colors.textSecondary,
        colors.textPrimary,
      ),
      FoxNumberCardTone.dark => (
        colors.bgSelected,
        null,
        colors.textOnSelected,
        colors.textOnSelected,
      ),
      FoxNumberCardTone.danger => (
        colors.bgDangerSubtle,
        colors.borderDanger,
        colors.textSecondary,
        colors.textDanger,
      ),
    };
    return FoxCardFrame(
      fill: fill,
      outline: outline,
      padding: FoxSpace.space16,
      sides: sides,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: FoxSpace.space2,
        children: [
          Text(caption, style: captionStyle.copyWith(color: quiet)),
          // A long value in a narrow card shrinks with its unit rather than
          // overflowing; the two stay on one baseline.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: FoxSpace.space6,
              children: [
                Text(value, style: valueStyle.copyWith(color: ink)),
                if (unit case final unit?)
                  Text(unit, style: unitStyle.copyWith(color: quiet)),
              ],
            ),
          ),
          if (note case final note?)
            Text(note, style: FoxTextStyles.bodySm.copyWith(color: quiet)),
        ],
      ),
    );
  }
}
