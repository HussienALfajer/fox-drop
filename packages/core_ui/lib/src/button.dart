import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'loader.dart';
import 'press.dart';

enum FoxButtonKind {
  /// The one main action of a screen.
  main,

  /// An action beside it, such as sending the code again.
  second,

  /// A way out beside the main action, on a surface: an outline alone.
  outline,

  /// An underlined text, such as editing the number.
  quiet,
}

/// A button with a text. A null [onPressed] shows it disabled; a [busyLabel]
/// shows the mark that fills in place of the text and takes no tap.
class FoxButton extends StatelessWidget {
  const FoxButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = FoxButtonKind.main,
    this.glyph,
    this.busyLabel,
    this.wide = true,
    this.low = false,
    this.tight = false,
    this.shown,
    this.spoken,
  });

  final String label;
  final VoidCallback? onPressed;
  final FoxButtonKind kind;
  final FoxGlyph? glyph;

  /// What a screen reader says while the button works, or null at rest.
  final String? busyLabel;

  /// Whether it fills the width it is given.
  final bool wide;

  /// A main action inside a card, as high as the buttons around it.
  final bool low;

  /// A button beside another control: its text gets more of the width.
  final bool tight;

  /// What stands on it in place of [label], where the caller knows that does
  /// not fit: the same words on two lines.
  final String? shown;

  /// What a screen reader says in place of [label], where many buttons have the
  /// same one.
  final String? spoken;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final busy = busyLabel != null;
    final off = onPressed == null && !busy;
    final edged = kind == FoxButtonKind.outline && !off;
    final (ground, ink) = switch (kind) {
      FoxButtonKind.quiet => (null, off ? colors.text2 : colors.text),
      _ when off => (colors.sunken, colors.text2),
      FoxButtonKind.main => (
        theme.colorScheme.primary,
        theme.colorScheme.onPrimary,
      ),
      FoxButtonKind.second => (colors.pick, colors.onPick),
      FoxButtonKind.outline => (colors.surface, colors.text),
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
        Flexible(child: Text(shown ?? label, textAlign: TextAlign.center)),
      ],
    );
    return FoxPress(
      label: busyLabel ?? spoken ?? label,
      onPressed: busy ? null : onPressed,
      child: DefaultTextStyle(
        style: style,
        child: Container(
          width: wide ? double.infinity : null,
          constraints: BoxConstraints(
            minWidth: FoxSize.touch,
            minHeight: kind == FoxButtonKind.main && !low
                ? FoxSize.main
                : FoxSize.touch,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: switch (kind) {
              FoxButtonKind.quiet => FoxSpace.sm,
              _ when tight => FoxSpace.md,
              _ when low => FoxSpace.lg,
              _ => FoxSpace.xl,
            },
            vertical: FoxSpace.sm,
          ),
          decoration: BoxDecoration(
            color: ground,
            borderRadius: BorderRadius.circular(FoxRadius.full),
            border: edged
                ? Border.all(color: colors.line, width: FoxStroke.thin)
                : null,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            // The text keeps its place under the mark, so the size stays.
            child: busy
                ? Stack(
                    alignment: Alignment.center,
                    children: [
                      Visibility.maintain(visible: false, child: text),
                      FoxLoader(
                        label: busyLabel!,
                        color: kind == FoxButtonKind.main ? ink : colors.action,
                      ),
                    ],
                  )
                : text,
          ),
        ),
      ),
    );
  }
}
