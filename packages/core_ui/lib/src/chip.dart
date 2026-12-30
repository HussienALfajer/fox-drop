import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

/// A quick filter that is on or off by itself: any number of them may be on at
/// once. With [oneOf] it is one short answer of several.
class FoxChip extends StatelessWidget {
  const FoxChip({
    super.key,
    required this.label,
    required this.chosen,
    required this.onPressed,
    this.oneOf = false,
  });

  final String label;
  final bool chosen;
  final VoidCallback? onPressed;

  /// Whether choosing it lets the others of its group go.
  final bool oneOf;

  static const _height = 40.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final still = MediaQuery.disableAnimationsOf(context);
    final time = still ? Duration.zero : FoxMotion.fade;
    return FoxPress(
      label: label,
      checked: chosen,
      oneOf: oneOf,
      onPressed: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: FoxSize.touch,
          minWidth: FoxSize.touch,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: AnimatedContainer(
            duration: time,
            curve: FoxMotion.out,
            constraints: const BoxConstraints(minHeight: _height),
            padding: EdgeInsetsDirectional.only(
              start: chosen ? FoxSpace.md : FoxSpace.lg,
              end: FoxSpace.lg,
            ),
            decoration: BoxDecoration(
              color: chosen ? colors.pick : colors.surface,
              borderRadius: BorderRadius.circular(FoxRadius.full),
              border: Border.all(
                color: chosen ? colors.pick : colors.outline,
                width: FoxStroke.thin,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSize(
                  duration: time,
                  curve: FoxMotion.out,
                  child: chosen
                      ? Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: FoxSpace.sm,
                          ),
                          child: FoxIcon(
                            FoxGlyph.check,
                            size: FoxSize.iconSm,
                            color: colors.onPick,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                Flexible(
                  child: Text(
                    label,
                    style: FoxType.label.copyWith(
                      color: chosen ? colors.onPick : colors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
