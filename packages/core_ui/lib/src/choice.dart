import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'press.dart';
import 'text_field.dart';

/// One of a few, side by side under their label. The circle is always there, so
/// the word never moves when it is chosen.
///
/// As with `FoxTextField`, the caller shows [error] under it.
class FoxChoice<T> extends StatelessWidget {
  const FoxChoice({
    super.key,
    required this.label,
    required this.options,
    required this.chosen,
    required this.onChosen,
    this.error,
    this.busy = false,
  });

  final String label;

  /// Each value with its word.
  final List<(T, String)> options;
  final T? chosen;

  /// Not called for the one already chosen.
  final ValueChanged<T> onChosen;

  /// Why none of them will do, for a screen reader.
  final String? error;
  final bool busy;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: FoxSpace.xs,
      children: [
        FoxFieldLabel(label),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: FoxSpace.sm,
            children: [
              for (final (value, word) in options)
                Expanded(
                  child: _Option(
                    word,
                    chosen: value == chosen,
                    error: error,
                    onPressed: busy
                        ? null
                        : () {
                            if (value != chosen) onChosen(value);
                          },
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option(
    this.word, {
    required this.chosen,
    required this.error,
    required this.onPressed,
  });

  final String word;
  final bool chosen;
  final String? error;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final still = MediaQuery.disableAnimationsOf(context);
    final bad = error != null;
    final ink = chosen ? colors.onPick : colors.text;
    return FoxPress(
      label: word,
      checked: chosen,
      oneOf: true,
      error: error,
      onPressed: onPressed,
      child: AnimatedContainer(
        duration: still ? Duration.zero : FoxMotion.fade,
        constraints: const BoxConstraints(minHeight: FoxSize.touch),
        padding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.md,
          vertical: FoxSpace.sm,
        ),
        decoration: BoxDecoration(
          color: chosen ? colors.pick : colors.sunken,
          borderRadius: BorderRadius.circular(FoxRadius.lg),
        ),
        // Over the ground and not in it, so its width moves nothing.
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(FoxRadius.lg),
          border: Border.all(
            color: bad
                ? colors.bad
                : chosen
                ? colors.pick
                : colors.outline,
            width: bad ? FoxStroke.thick : FoxStroke.thin,
          ),
        ),
        child: Row(
          spacing: FoxSpace.sm,
          children: [
            Container(
              width: FoxSize.icon,
              height: FoxSize.icon,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: chosen ? null : colors.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: chosen ? colors.onPick : colors.outline,
                  width: chosen ? FoxStroke.thick : FoxStroke.icon,
                ),
              ),
              child: chosen
                  ? Container(
                      width: FoxSpace.md,
                      height: FoxSpace.md,
                      decoration: BoxDecoration(
                        color: colors.onPick,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
            Expanded(
              child: Text(word, style: FoxType.strong.copyWith(color: ink)),
            ),
          ],
        ),
      ),
    );
  }
}
