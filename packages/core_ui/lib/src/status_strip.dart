import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';
import 'generated/fox_icons.dart';

/// The tones of [FoxStatusStrip] (docs/design/06-components.md, "Badges").
enum FoxStatusStripTone { danger, warning, success, neutral }

/// Where [FoxStatusStrip] sits: `inline` in the page with the buttons'
/// shape, `top` across the screen's full width from under the status bar,
/// square (rules.md, "A message strip is the library Status strip").
enum FoxStatusStripPlacement { inline, top }

/// The registry's «Status strip»: a message about the whole screen or order,
/// full width in the buttons' shape. The icon follows the tone: a check for
/// `success`, the alert icon for the others. An optional [action] at the
/// end, in the message's colour, calls [onAction].
class FoxStatusStrip extends StatelessWidget {
  const FoxStatusStrip({
    super.key,
    required this.message,
    required this.tone,
    this.placement = FoxStatusStripPlacement.inline,
    this.action,
    this.onAction,
  }) : assert(
         action == null || onAction != null,
         'an action needs its callback',
       );

  final String message;
  final FoxStatusStripTone tone;
  final FoxStatusStripPlacement placement;

  /// The action's label, shown when not null («Show action»).
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final (fill, ink) = switch (tone) {
      FoxStatusStripTone.danger => (colors.bgDangerSubtle, colors.textDanger),
      FoxStatusStripTone.warning => (
        colors.bgWarningSubtle,
        colors.textWarning,
      ),
      FoxStatusStripTone.success => (
        colors.bgSuccessSubtle,
        colors.textSuccess,
      ),
      FoxStatusStripTone.neutral => (colors.bgTrack, colors.textPrimary),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: FoxSize.size48),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: switch (placement) {
            FoxStatusStripPlacement.inline => foxBoxRadiusDirectional(
              FoxRadius.radiusSm,
            ),
            FoxStatusStripPlacement.top => null,
          },
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: FoxSpace.space16,
            end: action == null ? FoxSpace.space12 : FoxSpace.space0,
          ),
          // Stretched rows: the action's touch area takes the strip's whole
          // height.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: FoxSpace.space8,
              children: [
                // A status glyph takes a blue ember (06-icons.md).
                Center(
                  child: FoxIcon(
                    tone == FoxStatusStripTone.success
                        ? FoxIcons.check
                        : FoxIcons.alert,
                    size: FoxSize.size20,
                    glyph: ink,
                    ember: colors.textPrimary,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: FoxSpace.space12,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        message,
                        style: FoxTextStyles.titleSm.copyWith(color: ink),
                      ),
                    ),
                  ),
                ),
                if (action case final action?)
                  _Action(label: action, color: ink, onPressed: onAction!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// The strip's action: its label in the message's colour, with a 48 touch
// area that reaches the strip's end edge.
class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FoxPressable(
    onPressed: onPressed,
    minTouch: null,
    builder: (context, states) {
      final colors = foxColorsOf(context);
      final pressed = states.contains(WidgetState.pressed);
      return CustomPaint(
        painter: FoxBoxPainter(
          borderRadius: foxBoxRadius(
            FoxRadius.radiusXs,
            Directionality.of(context),
          ),
          ringRadius: foxBoxRadius(
            FoxRadius.radiusXs,
            Directionality.of(context),
          ),
          fill: pressed ? colors.bgTrack : null,
          ring: states.contains(WidgetState.focused)
              ? colors.borderSelected
              : null,
          ringOutset: EdgeInsets.zero,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: FoxSpace.space4,
            end: FoxSpace.space12,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: FoxSize.size32),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                style: FoxTextStyles.labelLg.copyWith(
                  color: pressed ? colors.textPrimary : color,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
