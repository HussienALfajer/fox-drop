import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';

enum FoxNoteTone { quiet, strong, bad }

/// The line under a field: a hint, what is happening now, or what is wrong and
/// how to fix it. An empty text keeps the line's place.
class FoxNote extends StatelessWidget {
  const FoxNote(this.text, {super.key, this.tone = FoxNoteTone.quiet});

  final String text;
  final FoxNoteTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final bad = tone == FoxNoteTone.bad;
    final style = FoxType.label.copyWith(
      color: switch (tone) {
        FoxNoteTone.quiet => colors.text2,
        FoxNoteTone.strong => colors.text,
        FoxNoteTone.bad => colors.bad,
      },
    );
    final line = MediaQuery.textScalerOf(context)
        .scale(style.fontSize! * style.height!);
    return Semantics(
      liveRegion: bad,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: line),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: FoxSpace.sm,
          children: [
            if (bad)
              // Beside the first line, however many follow.
              SizedBox(
                height: line,
                child: Center(
                  child: FoxIcon(
                    FoxGlyph.alert,
                    size: FoxSize.iconSm,
                    color: colors.bad,
                  ),
                ),
              ),
            Expanded(child: Text(text, style: style)),
          ],
        ),
      ),
    );
  }
}
