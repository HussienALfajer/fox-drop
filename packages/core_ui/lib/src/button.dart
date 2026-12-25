import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

enum FoxButtonKind {
  /// The one main action of a screen.
  main,

  /// An action beside it, such as sending the code again.
  second,

  /// An underlined text, such as editing the number.
  quiet,
}

/// A button with a text. A null [onPressed] shows it disabled; a [busyLabel]
/// shows three dots in place of the text and takes no tap.
class FoxButton extends StatelessWidget {
  const FoxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = FoxButtonKind.main,
    this.glyph,
    this.busyLabel,
    this.wide = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final FoxButtonKind kind;
  final FoxGlyph? glyph;

  /// What a screen reader says while the button works, or null at rest.
  final String? busyLabel;

  /// Whether it fills the width it is given.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final busy = busyLabel != null;
    final off = onPressed == null && !busy;
    final (ground, ink) = switch (kind) {
      FoxButtonKind.quiet => (null, off ? colors.text2 : colors.text),
      _ when off => (colors.sunken, colors.text2),
      FoxButtonKind.main => (
        theme.colorScheme.primary,
        theme.colorScheme.onPrimary,
      ),
      FoxButtonKind.second => (colors.pick, colors.onPick),
    };
    final style = (kind == FoxButtonKind.main ? FoxType.name : FoxType.label)
        .copyWith(
          color: ink,
          decoration: kind == FoxButtonKind.quiet && !off
              ? TextDecoration.underline
              : null,
          decorationColor: ink,
        );
    final text = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: FoxSpace.sm,
      children: [
        if (glyph case final glyph?) FoxIcon(glyph, size: FoxSize.iconSm),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    return FoxPress(
      label: busyLabel ?? label,
      onPressed: busy ? null : onPressed,
      child: DefaultTextStyle(
        style: style,
        child: Container(
          width: wide ? double.infinity : null,
          constraints: BoxConstraints(
            minWidth: FoxSize.touch,
            minHeight: kind == FoxButtonKind.main
                ? FoxSize.main
                : FoxSize.touch,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: kind == FoxButtonKind.quiet ? FoxSpace.sm : FoxSpace.xl,
            vertical: FoxSpace.sm,
          ),
          decoration: BoxDecoration(
            color: ground,
            borderRadius: BorderRadius.circular(FoxRadius.full),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            // The text keeps its place under the dots, so the size stays.
            child: busy
                ? Stack(
                    alignment: Alignment.center,
                    children: [
                      Visibility.maintain(visible: false, child: text),
                      _Dots(ink),
                    ],
                  )
                : text,
          ),
        ),
      ),
    );
  }
}

/// Three dots that rise one after the other while something is on its way.
class _Dots extends StatefulWidget {
  const _Dots(this.color);

  final Color color;

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  static const _count = 3;
  late final _beat = AnimationController(
    vsync: this,
    duration: FoxMotion.close * 2,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _beat.reset();
    } else if (!_beat.isAnimating) {
      _beat.repeat();
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  /// Up and down once in a beat, each dot a sixth of it after the last.
  double _lift(int dot) {
    final at = (_beat.value - dot / 6) % 1;
    return Curves.easeInOut.transform(1 - (2 * at - 1).abs());
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _beat,
    builder: (context, _) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: FoxSpace.sm,
      children: [
        for (var dot = 0; dot < _count; dot++)
          Transform.translate(
            offset: _beat.isAnimating
                ? Offset(0, FoxSpace.xs * (1 - 2 * _lift(dot)))
                : Offset.zero,
            child: Container(
              width: FoxSpace.sm,
              height: FoxSpace.sm,
              decoration: BoxDecoration(
                color: widget.color,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    ),
  );
}
