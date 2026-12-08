import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';

/// The heights of [FoxChip]: 32 and 36.
enum FoxChipSize { sm, md }

/// The registry's «Chip»: a filter or a category in a row («الكل»,
/// «مشاوي»). A chip chooses; it never runs an action (docs/design/
/// 06-components.md, "Chips"). Unselected it is a pill; [selected] takes the
/// buttons' shape on `bg/selected`, and keeps it while pressed. Its width is
/// the same in every state. Disabled when [onPressed] is null.
class FoxChip extends StatelessWidget {
  const FoxChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.selected = false,
    this.size = FoxChipSize.md,
    this.icon,
    this.statesController,
    this.focusNode,
    this.autofocus = false,
  });

  final String label;

  /// Called when the chip is tapped: the caller flips [selected].
  final VoidCallback? onPressed;
  final bool selected;
  final FoxChipSize size;

  /// Shown before the label when not null («Show icon»).
  final FoxIconData? icon;
  final WidgetStatesController? statesController;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => FoxPressable(
    onPressed: onPressed,
    selected: selected,
    statesController: statesController,
    focusNode: focusNode,
    autofocus: autofocus,
    builder: (context, states) {
      final colors = foxColorsOf(context);
      final look = foxChipLook(colors, states, selected: selected);
      final (height, sides, style) = switch (size) {
        FoxChipSize.sm => (
          FoxSize.size32,
          FoxSpace.space12,
          FoxTextStyles.labelMd,
        ),
        FoxChipSize.md => (
          FoxSize.size36,
          FoxSpace.space16,
          FoxTextStyles.labelLg,
        ),
      };
      return CustomPaint(
        painter: look.painter(Directionality.of(context)),
        child: SizedBox(
          height: height,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: sides),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: FoxSpace.space6,
              children: [
                if (icon case final icon?)
                  FoxIcon(
                    icon,
                    size: FoxSize.size16,
                    glyph: look.label,
                    ember: look.ember,
                  ),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: style.copyWith(color: look.label),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
