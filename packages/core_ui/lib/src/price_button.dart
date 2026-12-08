import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';

/// The tones of [FoxPriceButton].
enum FoxPriceButtonTone { primary, secondary }

/// The registry's «Price button»: the main action that carries an amount
/// («إرسال الطلب»), 56 high and as wide as its parent. The label (with an
/// optional [count]) sits at the start; the [amount], already formatted,
/// sits at the end in its own light capsule that hugs it.
class FoxPriceButton extends StatelessWidget {
  const FoxPriceButton({
    super.key,
    required this.label,
    required this.amount,
    required this.onPressed,
    this.count,
    this.tone = FoxPriceButtonTone.primary,
    this.loading = false,
    this.statesController,
    this.focusNode,
    this.autofocus = false,
  });

  final String label;
  final String amount;

  /// A number shown in a circle beside the label, such as the item count.
  final String? count;
  final VoidCallback? onPressed;
  final FoxPriceButtonTone tone;
  final bool loading;
  final WidgetStatesController? statesController;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => FoxPressable(
    onPressed: onPressed,
    blocked: loading,
    statesController: statesController,
    focusNode: focusNode,
    autofocus: autofocus,
    minTouch: null,
    builder: (context, states) => _draw(context, states),
  );

  Widget _draw(BuildContext context, Set<WidgetState> states) {
    final colors = foxColorsOf(context);
    final disabled = states.contains(WidgetState.disabled);
    final pressed = !disabled && states.contains(WidgetState.pressed);
    final direction = Directionality.of(context);
    final (fill, labelColor) = disabled
        ? (colors.bgTrack, colors.textSecondary)
        : switch (tone) {
            FoxPriceButtonTone.primary => (colors.bgBrand, colors.textOnBrand),
            FoxPriceButtonTone.secondary => (
              colors.bgSelected,
              colors.textOnSelected,
            ),
          };
    final (chip, chipText) = disabled
        ? (colors.bgSurface, colors.textSecondary)
        : (colors.bgOnSelected, colors.textPrimary);
    final hidden = loading ? 0.0 : 1.0;
    return CustomPaint(
      painter: FoxBoxPainter(
        borderRadius: foxBoxRadius(
          pressed ? FoxRadius.radiusXs : FoxRadius.radiusSm,
          direction,
        ),
        ringRadius: foxBoxRadius(FoxRadius.radiusMd, direction),
        fill: fill,
        ring: states.contains(WidgetState.focused)
            ? colors.borderSelected
            : null,
      ),
      child: SizedBox(
        height: FoxSize.size56,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: FoxSpace.space24,
                end: FoxSpace.space8,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: FoxSpace.space12,
                children: [
                  // The label gives way to the amount on a narrow screen.
                  Flexible(
                    child: Opacity(
                      opacity: hidden,
                      alwaysIncludeSemantics: true,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: FoxSpace.space8,
                        children: [
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: FoxTextStyles.titleMd.copyWith(
                                color: labelColor,
                              ),
                            ),
                          ),
                          if (count case final count?)
                            Container(
                              width: FoxSize.size24,
                              height: FoxSize.size24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: chip,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                count,
                                maxLines: 1,
                                style: FoxTextStyles.labelLg.copyWith(
                                  color: chipText,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Opacity(
                    opacity: hidden,
                    alwaysIncludeSemantics: true,
                    child: Container(
                      height: FoxSize.size40,
                      padding: const EdgeInsets.symmetric(
                        horizontal: FoxSpace.space16,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: chip,
                        borderRadius: foxBoxRadius(
                          FoxRadius.radiusXs,
                          direction,
                        ),
                      ),
                      child: Text(
                        amount,
                        maxLines: 1,
                        softWrap: false,
                        style: FoxTextStyles.headingMd.copyWith(
                          color: chipText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (loading) FoxLoadingDots(color: labelColor),
          ],
        ),
      ),
    );
  }
}
