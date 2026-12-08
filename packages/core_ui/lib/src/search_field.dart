import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'field_core.dart';
import 'fox_box_shape.dart';
import 'fox_icon.dart';
import 'generated/fox_icons.dart';

/// The registry's «Search field»: search only, 44 high, with the search icon
/// at the start and a clear button at the end while there is text
/// (docs/design/06-components.md, "Fields"). No label: the [placeholder]
/// says what is searched. The registry's `Show shortcut` is a keyboard hint
/// of the web panel and is not built here. Disabled when [enabled] is false.
class FoxSearchField extends StatelessWidget {
  const FoxSearchField({
    super.key,
    required this.clearLabel,
    this.placeholder,
    this.controller,
    this.focusNode,
    this.statesController,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
  });

  /// The clear button's spoken label.
  final String clearLabel;
  final String? placeholder;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Can force `focused` (the goldens do).
  final WidgetStatesController? statesController;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    return FoxFieldCore(
      controller: controller,
      focusNode: focusNode,
      statesController: statesController,
      enabled: enabled,
      placeholder: placeholder,
      style: FoxTextStyles.titleSm.copyWith(color: colors.textPrimary),
      placeholderStyle: FoxTextStyles.bodyLg.copyWith(
        color: colors.textSecondary,
      ),
      cursorWidth: FoxStroke.strokeThick,
      cursorHeight: FoxSize.size20,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      builder: (context, state, editable, controller) {
        final clear = enabled && state.hasText;
        return CustomPaint(
          painter: foxFieldPainter(context, state),
          child: SizedBox(
            height: FoxSize.size44,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: FoxSpace.space16,
                end: clear ? FoxSpace.space0 : FoxSpace.space12,
              ),
              child: Row(
                spacing: FoxSpace.space8,
                children: [
                  FoxIcon(
                    FoxIcons.search,
                    size: FoxSize.size20,
                    glyph: enabled ? colors.textPrimary : colors.textSecondary,
                    ember: enabled ? colors.iconBrand : colors.textSecondary,
                  ),
                  Expanded(child: editable),
                  if (clear)
                    _Clear(
                      label: clearLabel,
                      onPressed: () {
                        controller.clear();
                        onChanged?.call('');
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// The clear button: the close icon 12 from the field's end, in a touch area
// 48 wide and as high as the field, 44 (a 48 one would make it taller).
class _Clear extends StatelessWidget {
  const _Clear({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FoxPressable(
    onPressed: onPressed,
    semanticLabel: label,
    minTouch: null,
    builder: (context, states) {
      final colors = foxColorsOf(context);
      final radius = foxBoxRadius(
        FoxRadius.radiusXs,
        Directionality.of(context),
      );
      return SizedBox(
        width: FoxSize.size48,
        height: FoxSize.size44,
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Padding(
            // The 32 highlight centred on the icon, 12 from the end.
            padding: const EdgeInsetsDirectional.only(end: FoxSpace.space6),
            child: CustomPaint(
              painter: FoxBoxPainter(
                borderRadius: radius,
                ringRadius: radius,
                fill: states.contains(WidgetState.pressed)
                    ? colors.bgTrack
                    : null,
                ring: states.contains(WidgetState.focused)
                    ? colors.borderSelected
                    : null,
                ringOutset: EdgeInsets.zero,
              ),
              child: const SizedBox.square(
                dimension: FoxSize.size32,
                child: Center(
                  child: FoxIcon(FoxIcons.close, size: FoxSize.size20),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
