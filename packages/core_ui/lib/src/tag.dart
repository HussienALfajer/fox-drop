import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';

/// The tones of [FoxTag] (docs/design/06-components.md, "Badges").
enum FoxTagTone {
  /// A `border/strong` outline: on any surface.
  outline,

  /// A `bg/inset` fill: an inset on a white card.
  filled,
}

/// The registry's «Tag»: a fact about an item («توصيل 25 دقيقة»), a pill of
/// 28 with an optional leading [icon]. Read, never pressed.
class FoxTag extends StatelessWidget {
  const FoxTag({
    super.key,
    required this.label,
    this.tone = FoxTagTone.outline,
    this.icon,
  });

  final String label;
  final FoxTagTone tone;

  /// The registry's «Icon», shown when not null («Show icon»).
  final FoxIconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    return SizedBox(
      height: FoxSize.size28,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: tone == FoxTagTone.filled ? colors.bgInset : null,
          shape: StadiumBorder(
            side: tone == FoxTagTone.outline
                ? BorderSide(
                    color: colors.borderStrong,
                    width: FoxStroke.strokeThin,
                  )
                : BorderSide.none,
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: FoxSpace.space12,
            end: FoxSpace.space8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: FoxSpace.space4,
            children: [
              if (icon case final icon?) FoxIcon(icon, size: FoxSize.size16),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: FoxTextStyles.labelMd.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
