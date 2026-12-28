import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'round_button.dart';

/// What rises over a screen to be chosen from: a title, a close button and the
/// content, which takes the height that is left.
class FoxSheet extends StatelessWidget {
  const FoxSheet({
    super.key,
    required this.title,
    required this.closeLabel,
    required this.onClose,
    required this.child,
    this.fill = true,
  });

  /// Whether it takes all the height it may, for a list that scrolls by itself.
  /// When false it is as high as its content, which scrolls once the screen is
  /// too short for it.
  final bool fill;

  final String title;
  final String closeLabel;
  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(FoxRadius.xl),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          FoxSpace.lg,
          FoxSpace.lg,
          FoxSpace.lg,
          0,
        ),
        child: Column(
          mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: FoxSpace.sm,
          children: [
            Row(
              spacing: FoxSpace.sm,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: FoxType.heading.copyWith(color: colors.text),
                    ),
                  ),
                ),
                FoxRoundButton(
                  glyph: FoxGlyph.close,
                  label: closeLabel,
                  onPressed: onClose,
                ),
              ],
            ),
            if (fill)
              Expanded(child: child)
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    bottom: FoxSpace.lg + MediaQuery.paddingOf(context).bottom,
                  ),
                  child: child,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Opens a [FoxSheet] over the screen, which stays in sight above it. It closes
/// by its button, a tap beside it, a drag down or the back gesture.
Future<T?> showFoxSheet<T>(
  BuildContext context, {
  required String title,
  required String closeLabel,
  required WidgetBuilder builder,
  bool fill = true,
}) {
  final colors = Theme.of(context).extension<FoxColors>()!;
  return showModalBottomSheet<T>(
    context: context,
    // Over the tabs' bar too, whichever part of the screen asks.
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: colors.surface.withValues(alpha: 0),
    elevation: 0,
    barrierColor: colors.scrim,
    barrierLabel: closeLabel,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: FoxMotion.close,
            reverseDuration: FoxMotion.swap,
            curve: FoxMotion.out,
          ),
    builder: (context) => Padding(
      padding: EdgeInsets.only(
        top: FoxSpace.xxl,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: FoxSheet(
        title: title,
        closeLabel: closeLabel,
        onClose: () => Navigator.of(context).pop(),
        fill: fill,
        child: builder(context),
      ),
    ),
  );
}
