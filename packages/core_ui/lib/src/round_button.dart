import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

/// A round button with an icon alone, such as closing a screen.
class FoxRoundButton extends StatelessWidget {
  const FoxRoundButton({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
  });

  final FoxGlyph glyph;

  /// What a screen reader says: the icon alone says nothing to it.
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return FoxPress(
      label: label,
      onPressed: onPressed,
      child: Container(
        width: FoxSize.touch,
        height: FoxSize.touch,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onPressed == null ? colors.sunken : colors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: colors.line, width: FoxStroke.thin),
        ),
        child: FoxIcon(
          glyph,
          color: onPressed == null ? colors.text2 : colors.text,
          ember: onPressed != null,
        ),
      ),
    );
  }
}
