import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'loader.dart';
import 'press.dart';

/// How a [FoxStrip] reads: [warn] what stops for a while, [bad] what stops this
/// customer, [info] what is good to know, [calm] what the phone lacks.
enum FoxStripTone { warn, bad, info, calm }

/// What can be done about a [FoxStrip]'s message.
class FoxStripAction {
  const FoxStripAction({
    this.key,
    required this.label,
    required this.onPressed,
    this.busyLabel,
  });

  final Key? key;
  final String label;
  final VoidCallback onPressed;

  /// What a screen reader says while it is on its way, with the loader in the
  /// words' place; null when it is not.
  final String? busyLabel;
}

/// One message across the top of the screen, whose ground goes on under the
/// phone's own bar.
class FoxStrip extends StatelessWidget {
  const FoxStrip({
    super.key,
    required this.tone,
    required this.glyph,
    required this.text,
    this.actions = const [],
  });

  final FoxStripTone tone;
  final FoxGlyph glyph;
  final String text;

  /// One stands beside the text; more, or one that would leave the text a
  /// narrow column, stand under it.
  final List<FoxStripAction> actions;

  /// The most of the width that an action beside the text takes.
  static const _besideText = 0.4;

  bool _goesUnder(BuildContext context, double width) {
    if (actions.length != 1) return actions.length > 1;
    final words = TextPainter(
      text: TextSpan(text: actions.single.label, style: _Action.style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final taken = words.width;
    words.dispose();
    return taken > width * _besideText;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final (ground, ink) = switch (tone) {
      FoxStripTone.warn => (colors.warnGround, colors.warn),
      FoxStripTone.bad => (colors.badGround, colors.bad),
      FoxStripTone.info => (colors.infoGround, colors.info),
      FoxStripTone.calm => (colors.sunken, colors.text),
    };
    return ColoredBox(
      color: ground,
      child: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top,
          left: FoxSpace.lg,
          right: FoxSpace.lg,
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final under = _goesUnder(context, box.maxWidth);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: FoxSize.touch),
                  child: Row(
                    spacing: FoxSpace.sm,
                    children: [
                      FoxIcon(glyph, size: FoxSize.iconSm, color: ink),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: FoxSpace.xs,
                          ),
                          child: Semantics(
                            container: true,
                            liveRegion: true,
                            child: Text(
                              text,
                              style: FoxType.label.copyWith(color: ink),
                            ),
                          ),
                        ),
                      ),
                      if (!under)
                        for (final action in actions) _Action(action, ink),
                    ],
                  ),
                ),
                if (under)
                  Padding(
                    // Under the text, not under its icon.
                    padding: const EdgeInsetsDirectional.only(
                      start: FoxSize.iconSm + FoxSpace.sm,
                    ),
                    child: Wrap(
                      spacing: FoxSpace.xl,
                      children: [
                        for (final action in actions) _Action(action, ink),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action(this.action, this.color);

  final FoxStripAction action;
  final Color color;

  static final style = FoxType.label.copyWith(fontWeight: FoxType.bold);

  @override
  Widget build(BuildContext context) {
    final busy = action.busyLabel;
    return FoxPress(
      key: action.key,
      label: busy ?? action.label,
      radius: FoxRadius.sm,
      onPressed: busy == null ? action.onPressed : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: FoxSize.touch,
          minHeight: FoxSize.touch,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Its place is kept while the loader stands in it.
            Visibility.maintain(
              visible: busy == null,
              child: Text(
                action.label,
                textAlign: TextAlign.center,
                style: style.copyWith(
                  color: color,
                  decoration: TextDecoration.underline,
                  decorationColor: color,
                ),
              ),
            ),
            if (busy != null) FoxLoader(label: busy, color: color),
          ],
        ),
      ),
    );
  }
}
