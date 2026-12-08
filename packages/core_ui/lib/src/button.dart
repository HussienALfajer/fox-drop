import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';

/// The tones of [FoxButton] (docs/design/06-components.md, "Button").
enum FoxButtonTone {
  /// The one main action of a screen.
  primary,

  /// A strong action that is not the main one.
  secondary,

  /// A neutral action beside a filled one; the way back in a dialog.
  outline,

  /// A destructive action as it first appears in a screen.
  danger,

  /// Only the final confirmation of a destructive action, in a dialog.
  dangerSolid,

  /// A light action done in place. Never the main one.
  text,
}

/// The heights of [FoxButton]: 36, 44 and 52.
enum FoxButtonSize { sm, md, lg }

/// The registry's «Button»: a label, an optional leading [icon], six tones
/// and three sizes. Disabled when [onPressed] is null; [loading] shows three
/// dots and keeps the width. Pressed and focused come from the
/// [statesController] (or from the user).
class FoxButton extends StatelessWidget {
  const FoxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = FoxButtonTone.primary,
    this.size = FoxButtonSize.sm,
    this.icon,
    this.loading = false,
    this.statesController,
    this.focusNode,
    this.autofocus = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final FoxButtonTone tone;
  final FoxButtonSize size;

  /// Shown before the label, in the label's colour.
  final FoxIconData? icon;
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
    builder: (context, states) => _draw(context, states),
  );

  Widget _draw(BuildContext context, Set<WidgetState> states) {
    final colors = foxColorsOf(context);
    final disabled = states.contains(WidgetState.disabled);
    final pressed = !disabled && states.contains(WidgetState.pressed);
    final look = _look(colors, pressed: pressed, disabled: disabled);
    final direction = Directionality.of(context);
    final (height, padding, style, iconSize) = switch (size) {
      FoxButtonSize.sm => (
        FoxSize.size36,
        FoxSpace.space16,
        FoxTextStyles.labelLg,
        FoxSize.size20,
      ),
      FoxButtonSize.md => (
        FoxSize.size44,
        FoxSpace.space20,
        FoxTextStyles.titleSm,
        FoxSize.size20,
      ),
      FoxButtonSize.lg => (
        FoxSize.size52,
        FoxSpace.space24,
        FoxTextStyles.titleMd,
        FoxSize.size24,
      ),
    };
    // The primary label is 16 bold at every size; the text tone keeps 16 at
    // its sides at every size.
    final textStyle = tone == FoxButtonTone.primary
        ? FoxTextStyles.titleMd
        : style;
    final sides = tone == FoxButtonTone.text ? FoxSpace.space16 : padding;
    return CustomPaint(
      painter: FoxBoxPainter(
        borderRadius: foxBoxRadius(
          pressed ? FoxRadius.radiusXs : FoxRadius.radiusSm,
          direction,
        ),
        ringRadius: foxBoxRadius(FoxRadius.radiusMd, direction),
        fill: look.fill,
        outline: look.outline,
        ring: states.contains(WidgetState.focused)
            ? colors.borderSelected
            : null,
      ),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sides),
          child: FoxLoadingSwap(
            loading: loading,
            color: look.label,
            // A loose Flexible in a min-sized Row: in a narrow width a long
            // label gives way with an ellipsis, in an unbounded one (a button
            // in a Row) it takes its own width. The icon keeps its size at
            // every text scale (a WidgetSpan would scale it).
            content: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: FoxSpace.space8,
              children: [
                if (icon case final icon?)
                  FoxIcon(
                    icon,
                    size: iconSize,
                    glyph: look.label,
                    ember: look.ember,
                  ),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle.copyWith(color: look.label),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  _Look _look(
    FoxColors colors, {
    required bool pressed,
    required bool disabled,
  }) {
    if (disabled) {
      return _Look(
        fill: tone == FoxButtonTone.text ? null : colors.bgTrack,
        label: colors.textSecondary,
        ember: colors.textSecondary,
      );
    }
    return switch (tone) {
      // On an orange or red fill the icon is one colour (06-icons.md).
      FoxButtonTone.primary => _Look(
        fill: colors.bgBrand,
        label: colors.textOnBrand,
        ember: colors.textOnBrand,
      ),
      FoxButtonTone.secondary => _Look(
        fill: colors.bgSelected,
        label: colors.textOnSelected,
        ember: colors.iconBrand,
      ),
      FoxButtonTone.outline => _Look(
        fill: colors.bgSurface,
        outline: colors.borderSelected,
        label: colors.textPrimary,
        ember: colors.iconBrand,
      ),
      // A status glyph takes a blue ember: the ember never takes a status
      // colour.
      FoxButtonTone.danger => _Look(
        fill: colors.bgSurface,
        outline: colors.borderDanger,
        label: colors.textDanger,
        ember: colors.textPrimary,
      ),
      FoxButtonTone.dangerSolid => _Look(
        fill: colors.bgDanger,
        label: colors.textOnDanger,
        ember: colors.textOnDanger,
      ),
      // Without a fill, pressed shows the track and the label turns
      // text/primary on it (06-components.md, "Shape and states").
      FoxButtonTone.text => _Look(
        fill: pressed ? colors.bgTrack : null,
        label: pressed ? colors.textPrimary : colors.textAccent,
        ember: colors.iconBrand,
      ),
    };
  }
}

class _Look {
  const _Look({
    required this.label,
    required this.ember,
    this.fill,
    this.outline,
  });

  final Color? fill;
  final Color? outline;
  final Color label;
  final Color ember;
}
