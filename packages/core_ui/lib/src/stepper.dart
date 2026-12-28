import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

/// How many, between «−» and «+». An end that is reached is off.
class FoxStepper extends StatelessWidget {
  const FoxStepper({
    super.key,
    required this.value,
    required this.spoken,
    required this.lessLabel,
    required this.moreLabel,
    required this.onLess,
    required this.onMore,
  });

  final int value;

  /// The number as a screen reader says it, such as «الكمية 2».
  final String spoken;
  final String lessLabel;
  final String moreLabel;
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  static const _number = 40.0;

  /// How wide it is when its number is [number] wide, for what stands beside it.
  static double widthOf(double number) =>
      FoxSize.touch * 2 +
      FoxStroke.thick * 2 +
      (number > _number ? number : _number);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      constraints: const BoxConstraints(minHeight: FoxSize.main),
      decoration: BoxDecoration(
        color: colors.sunken,
        borderRadius: BorderRadius.circular(FoxRadius.full),
      ),
      padding: const EdgeInsets.symmetric(horizontal: FoxStroke.thick),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Side(
            key: const Key('stepper-less'),
            glyph: FoxGlyph.minus,
            label: lessLabel,
            onPressed: onLess,
          ),
          Semantics(
            container: true,
            liveRegion: true,
            label: spoken,
            excludeSemantics: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: _number),
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: FoxType.name.copyWith(color: colors.text),
              ),
            ),
          ),
          _Side(
            key: const Key('stepper-more'),
            glyph: FoxGlyph.plus,
            label: moreLabel,
            onPressed: onMore,
          ),
        ],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
  });

  final FoxGlyph glyph;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return FoxPress(
      label: label,
      onPressed: onPressed,
      child: SizedBox.square(
        dimension: FoxSize.touch,
        child: Center(
          child: FoxIcon(
            glyph,
            color: onPressed == null ? colors.text2 : colors.text,
          ),
        ),
      ),
    );
  }
}
