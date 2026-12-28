import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../item/item_route.dart' show itemBarGap;

/// How much of the bar's ground and of its name is there, 0 to 1.
typedef BarShown = ({double ground, double name});

/// The bar over a page that begins with a photo: the way back and [actions],
/// each on a ground of its own; the bar's ground and the page's [name] come as
/// the page goes up behind it.
class PageBar extends StatelessWidget {
  const PageBar({
    super.key,
    required this.name,
    required this.nameKey,
    required this.shown,
    required this.onBack,
    this.actions = const [],
    this.line = true,
  });

  final String name;
  final Key nameKey;
  final ValueListenable<BarShown> shown;
  final VoidCallback onBack;
  final List<Widget> actions;

  /// Whether a thin line ends it; what holds under it may have its own.
  final bool line;

  static double heightOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top +
      FoxSize.touch +
      itemBarGap +
      FoxSpace.sm;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final height = heightOf(context);
    final back = FoxRoundButton(
      key: const Key('page-back'),
      glyph: FoxGlyph.chevronRight,
      label: AppLocalizations.of(context).customerBack,
      onPressed: onBack,
    );
    return ValueListenableBuilder(
      valueListenable: shown,
      builder: (context, shown, _) => Container(
        height: height,
        alignment: AlignmentDirectional.bottomStart,
        padding: const EdgeInsets.fromLTRB(
          FoxSpace.lg,
          0,
          FoxSpace.lg,
          FoxSpace.sm,
        ),
        decoration: BoxDecoration(
          color: colors.canvas.withValues(alpha: shown.ground),
          border: line
              ? Border(
                  bottom: BorderSide(
                    color: colors.divider.withValues(alpha: shown.ground),
                    width: FoxStroke.thin,
                  ),
                )
              : null,
        ),
        child: Row(
          spacing: actions.isEmpty ? FoxSpace.md : FoxSpace.sm,
          children: [
            back,
            Expanded(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Text(
                    name,
                    key: nameKey,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FoxType.name.copyWith(
                      color: colors.text.withValues(alpha: shown.name),
                    ),
                  ),
                ),
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}
