import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';

/// The tones of [FoxIconButton] (docs/design/06-components.md, "Icon
/// button").
enum FoxIconButtonTone {
  /// The main action of a card: add an item.
  brand,

  /// On the canvas, over a photo and on a coloured surface.
  surface,

  /// A secondary action inside a card or a field: edit, bin.
  ghost,
}

/// The sides of [FoxIconButton]: 32 and 40.
enum FoxIconButtonSize { sm, md }

/// The registry's «Icon button»: one icon in the family's box, read by its
/// [semanticLabel]. Disabled when [onPressed] is null.
class FoxIconButton extends StatelessWidget {
  const FoxIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.tone = FoxIconButtonTone.brand,
    this.size = FoxIconButtonSize.sm,
    this.statesController,
    this.focusNode,
    this.autofocus = false,
  });

  final FoxIconData icon;

  /// What the button does, read by a screen reader.
  final String semanticLabel;
  final VoidCallback? onPressed;
  final FoxIconButtonTone tone;
  final FoxIconButtonSize size;
  final WidgetStatesController? statesController;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => FoxPressable(
    onPressed: onPressed,
    semanticLabel: semanticLabel,
    statesController: statesController,
    focusNode: focusNode,
    autofocus: autofocus,
    builder: (context, states) => _draw(context, states),
  );

  Widget _draw(BuildContext context, Set<WidgetState> states) {
    final colors = foxColorsOf(context);
    final disabled = states.contains(WidgetState.disabled);
    final pressed = !disabled && states.contains(WidgetState.pressed);
    final direction = Directionality.of(context);
    final (side, iconSize) = switch (size) {
      FoxIconButtonSize.sm => (FoxSize.size32, FoxSize.size20),
      FoxIconButtonSize.md => (FoxSize.size40, FoxSize.size24),
    };
    final (Color? fill, Color? outline, Color glyph, Color ember) = disabled
        ? (
            tone == FoxIconButtonTone.ghost ? null : colors.bgTrack,
            null,
            colors.textSecondary,
            colors.textSecondary,
          )
        : switch (tone) {
            FoxIconButtonTone.brand => (
              colors.bgBrand,
              null,
              colors.textOnBrand,
              colors.textOnBrand,
            ),
            FoxIconButtonTone.surface => (
              colors.bgSurface,
              colors.borderDefault,
              colors.textPrimary,
              colors.iconBrand,
            ),
            FoxIconButtonTone.ghost => (
              pressed ? colors.bgTrack : null,
              null,
              colors.textPrimary,
              colors.iconBrand,
            ),
          };
    return CustomPaint(
      painter: FoxBoxPainter(
        borderRadius: foxBoxRadius(
          pressed ? FoxRadius.radiusXs : FoxRadius.radiusSm,
          direction,
        ),
        ringRadius: foxBoxRadius(FoxRadius.radiusMd, direction),
        fill: fill,
        outline: outline,
        outlineWidth: FoxStroke.strokeThin,
        ring: states.contains(WidgetState.focused)
            ? colors.borderSelected
            : null,
      ),
      child: SizedBox.square(
        dimension: side,
        child: Center(
          child: FoxIcon(icon, size: iconSize, glyph: glyph, ember: ember),
        ),
      ),
    );
  }
}
