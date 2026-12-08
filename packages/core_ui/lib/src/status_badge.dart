import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';

/// The emphases of [FoxStatusBadge] (docs/design/06-components.md, "Badges").
enum FoxStatusBadgeEmphasis {
  /// A tinted pill: the usual state.
  subtle,

  /// A filled pill, for danger and neutral only: the one state that needs
  /// action now.
  solid,
}

/// The tones of [FoxStatusBadge].
enum FoxStatusBadgeTone { danger, warning, success, neutral }

/// The registry's «Status badge»: the state of an order, a restaurant or a
/// captain, as a pill of 24 with an optional [dot]. The [label] always says
/// the state in words: the colour and the dot only support it.
class FoxStatusBadge extends StatelessWidget {
  const FoxStatusBadge({
    super.key,
    required this.label,
    required this.tone,
    this.emphasis = FoxStatusBadgeEmphasis.subtle,
    this.dot = true,
  }) : assert(
         emphasis == FoxStatusBadgeEmphasis.subtle ||
             tone == FoxStatusBadgeTone.danger ||
             tone == FoxStatusBadgeTone.neutral,
         'solid exists for danger and neutral only',
       );

  final String label;
  final FoxStatusBadgeTone tone;
  final FoxStatusBadgeEmphasis emphasis;

  /// The registry's «Show dot».
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final (fill, ink) = switch ((emphasis, tone)) {
      (FoxStatusBadgeEmphasis.solid, FoxStatusBadgeTone.danger) => (
        colors.bgDanger,
        colors.textOnDanger,
      ),
      (FoxStatusBadgeEmphasis.solid, _) => (
        colors.bgSelected,
        colors.textOnSelected,
      ),
      (_, FoxStatusBadgeTone.danger) => (
        colors.bgDangerSubtle,
        colors.textDanger,
      ),
      (_, FoxStatusBadgeTone.warning) => (
        colors.bgWarningSubtle,
        colors.textWarning,
      ),
      (_, FoxStatusBadgeTone.success) => (
        colors.bgSuccessSubtle,
        colors.textSuccess,
      ),
      (_, FoxStatusBadgeTone.neutral) => (colors.bgTrack, colors.textPrimary),
    };
    return SizedBox(
      height: FoxSize.size24,
      child: DecoratedBox(
        decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: FoxSpace.space8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: FoxSpace.space6,
            children: [
              if (dot)
                SizedBox.square(
                  dimension: FoxSize.size6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ink,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: FoxTextStyles.labelMd.copyWith(color: ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
