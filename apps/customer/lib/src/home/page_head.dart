import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'parts.dart';

/// The top of the cart and of checkout: the way back and the page's name, over a
/// line once the page is scrolled under it.
class PageHead extends StatelessWidget {
  const PageHead({super.key, required this.title, required this.left});

  final String title;

  /// Whether the page is scrolled under it.
  final ValueNotifier<bool> left;

  /// A longer title is smaller, and takes two lines.
  static const _long = 26;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final style = (title.length > _long ? FoxType.strong : FoxType.name)
        .copyWith(color: colors.text);
    return ValueListenableBuilder(
      valueListenable: left,
      builder: (context, left, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: colors.canvas,
          border: Border(
            bottom: BorderSide(
              color: left ? colors.divider : colors.canvas,
              width: FoxStroke.thin,
            ),
          ),
        ),
        child: child,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          FoxSpace.lg,
          MediaQuery.paddingOf(context).top + FoxSpace.xs,
          FoxSpace.lg,
          FoxSpace.sm,
        ),
        child: Row(
          spacing: FoxSpace.md,
          children: [
            FoxRoundButton(
              key: const Key('page-back'),
              glyph: FoxGlyph.chevronRight,
              label: AppLocalizations.of(context).customerBack,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/'),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: LayoutBuilder(
                  builder: (context, box) => Text(
                    title,
                    // Two lines hold any name but the longest in a large text,
                    // which takes a third: it is never cut.
                    style: fitted(
                      context,
                      title,
                      style,
                      width: box.maxWidth,
                      lines: 2,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
