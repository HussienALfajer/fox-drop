import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../cart/item_choice.dart' show MenuItem;
import '../fox/fox_scene.dart';
import '../home/parts.dart';
import '../home/spring.dart';
import '../search/search_text.dart';
import 'item_row.dart';
import 'menu_list.dart' show MenuLine;
import 'top_bar.dart';

/// The items of [menu] whose name and description hold every word of [query],
/// what can be ordered first; the whole menu for an empty one (CU §9.1).
List<(MenuItem, MenuWindow?)> searchMenu(
  Iterable<MenuCategory> menu,
  String query,
) {
  final found = [
    for (final category in menu)
      for (final item in category.items)
        if (query.trim().isEmpty ||
            matchesSearch(query, [item.name, item.description]))
          (item, category.window),
  ];
  return [
    ...found.where((each) => each.$1.available),
    ...found.where((each) => !each.$1.available),
  ];
}

/// «ابحث في القائمة» over the restaurant's page, which keeps its place under
/// it.
class MenuSearch extends StatefulWidget {
  const MenuSearch({
    super.key,
    required this.restaurantId,
    required this.menu,
    required this.foot,
    required this.onCovers,
    required this.onClosed,
  });

  final String restaurantId;
  final List<MenuCategory> menu;

  /// What floats over the end of the list.
  final ValueListenable<double> foot;

  /// Whether it hides the whole page now.
  final ValueChanged<bool> onCovers;
  final VoidCallback onClosed;

  @override
  State<MenuSearch> createState() => MenuSearchState();
}

class MenuSearchState extends State<MenuSearch>
    with SingleTickerProviderStateMixin {
  static final _curve = SpringCurve(FoxMotion.sheet);
  static const _rise = FoxSpace.lg;

  final _query = TextEditingController();
  late final _way = AnimationController(vsync: this, duration: _curve.time);
  bool _closing = false;
  bool _begun = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    unawaited(_open());
  }

  Future<void> _open() async {
    if (MediaQuery.disableAnimationsOf(context)) {
      _way.value = 1;
      // The page builds this one now.
      await WidgetsBinding.instance.endOfFrame;
    } else {
      await _way.forward().orCancel.catchError((_) {});
    }
    if (mounted && !_closing) widget.onCovers(true);
  }

  Future<void> close() async {
    if (_closing) return;
    FocusScope.of(context).unfocus();
    widget.onCovers(false);
    setState(() => _closing = true);
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _way.reverse().orCancel.catchError((_) {});
    }
    if (mounted) widget.onClosed();
  }

  @override
  void dispose() {
    _way.dispose();
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canvas = Theme.of(context).extension<FoxColors>()!.canvas;
    final results = ListenableBuilder(
      listenable: Listenable.merge([_query, widget.foot]),
      builder: (context, _) => _Results(
        restaurantId: widget.restaurantId,
        menu: widget.menu,
        query: _query.text.trim(),
        foot: widget.foot.value,
        onAll: () => unawaited(close()),
      ),
    );
    final bar = _Bar(
      query: _query,
      shown: _way.drive(CurveTween(curve: _curve)),
      onBack: () => unawaited(close()),
    );
    return AnimatedBuilder(
      animation: _way,
      builder: (context, _) {
        final way = _curve.transform(_way.value);
        // On its way back its ground alone fades.
        final ground = _closing ? way.clamp(0.0, 1.0) : share(way, 0, 1 / 3);
        final over = 1 - share(way, 0.4, 0.5);
        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: canvas.withValues(alpha: ground)),
            // Built once it can be seen.
            if (!_closing && over < 1) ...[
              Transform.translate(
                offset: Offset(0, (1 - way) * _rise),
                child: results,
              ),
              if (over > 0)
                IgnorePointer(
                  child: ColoredBox(color: canvas.withValues(alpha: over)),
                ),
            ],
            Align(
              alignment: Alignment.topCenter,
              // smooth: the bar alone, in a few frames.
              child: Opacity(opacity: ground, child: bar),
            ),
          ],
        );
      },
    );
  }
}

/// The field comes out from its end, where the button that opened it is.
class _FromEnd extends CustomClipper<RRect> {
  _FromEnd(this.shown, this.direction) : super(reclip: shown);

  final Animation<double> shown;
  final TextDirection direction;

  /// How much of the field is there as it begins.
  static const _least = 0.2;

  @override
  RRect getClip(Size size) {
    final wide = size.width * (_least + (1 - _least) * shown.value.clamp(0, 1));
    final start = direction == TextDirection.rtl ? 0.0 : size.width - wide;
    return RRect.fromRectAndRadius(
      Rect.fromLTWH(start, 0, wide, size.height),
      const Radius.circular(FoxRadius.full),
    );
  }

  @override
  bool shouldReclip(_FromEnd old) =>
      old.shown != shown || old.direction != direction;
}

/// The way back, and the field.
class _Bar extends StatelessWidget {
  const _Bar({required this.query, required this.shown, required this.onBack});

  final TextEditingController query;

  /// How much of the search is there, 0 to 1.
  final Animation<double> shown;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      height: PageBar.heightOf(context),
      alignment: Alignment.bottomCenter,
      padding: const EdgeInsets.fromLTRB(
        FoxSpace.lg,
        0,
        FoxSpace.lg,
        FoxSpace.sm,
      ),
      decoration: BoxDecoration(
        color: colors.canvas,
        border: Border(
          bottom: BorderSide(color: colors.divider, width: FoxStroke.thin),
        ),
      ),
      child: Row(
        spacing: FoxSpace.sm,
        children: [
          FoxRoundButton(
            key: const Key('menu-search-close'),
            glyph: FoxGlyph.chevronRight,
            label: l10n.customerMenuSearchClose,
            onPressed: onBack,
          ),
          Expanded(
            child: ClipRRect(
              clipper: _FromEnd(shown, Directionality.of(context)),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(FoxRadius.full),
                  border: Border.all(
                    color: colors.pick,
                    width: FoxStroke.thick,
                  ),
                ),
                child: Container(
                  height: FoxSize.touch,
                  padding: const EdgeInsetsDirectional.only(start: FoxSpace.lg),
                  color: colors.surface,
                  child: Row(
                    spacing: FoxSpace.sm,
                    children: [
                      FoxIcon(FoxGlyph.search, color: colors.text),
                      Expanded(
                        child: TextField(
                          key: const Key('menu-search'),
                          controller: query,
                          autofocus: true,
                          textInputAction: TextInputAction.search,
                          style: FoxType.body.copyWith(color: colors.text),
                          cursorColor: colors.pick,
                          decoration: InputDecoration.collapsed(
                            hintText: null,
                            hint: Padding(
                              // Clear of the cursor, which would hide its
                              // first letter.
                              padding: const EdgeInsetsDirectional.only(
                                start: FoxSpace.xs,
                              ),
                              child: Text(
                                l10n.customerMenuSearch,
                                style: FoxType.body.copyWith(
                                  color: colors.text2,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      _Clear(query),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Clear extends StatelessWidget {
  const _Clear(this.query);

  final TextEditingController query;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: query,
    builder: (context, typed, _) => typed.text.isEmpty
        ? const SizedBox(width: FoxSpace.lg)
        : FoxPress(
            key: const Key('menu-search-clear'),
            label: AppLocalizations.of(context).customerSearchClear,
            onPressed: query.clear,
            child: SizedBox.square(
              dimension: FoxSize.touch,
              child: Center(
                child: FoxIcon(
                  FoxGlyph.close,
                  size: FoxSize.iconSm,
                  color: Theme.of(context).extension<FoxColors>()!.text,
                ),
              ),
            ),
          ),
  );
}

class _Results extends StatelessWidget {
  const _Results({
    required this.restaurantId,
    required this.menu,
    required this.query,
    required this.foot,
    required this.onAll,
  });

  final String restaurantId;
  final List<MenuCategory> menu;
  final String query;
  final double foot;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final found = searchMenu(menu, query);
    final padding = EdgeInsets.only(
      top: PageBar.heightOf(context) + FoxSpace.xs,
      // The cart is under the keyboard while that is there.
      bottom: [
        foot,
        MediaQuery.viewInsetsOf(context).bottom,
        MediaQuery.paddingOf(context).bottom + FoxSpace.lg,
      ].reduce(math.max),
    );
    if (found.isEmpty) {
      return SingleChildScrollView(
        padding: padding,
        child: Semantics(
          container: true,
          liveRegion: true,
          child: EmptyPart(
            scene: FoxScene.noResults,
            title: l10n.customerMenuNoResults(query),
            line: l10n.customerMenuNoResultsLine,
            action: l10n.customerMenuShowAll,
            onAction: onAll,
          ),
        ),
      );
    }
    final counted = query.isEmpty ? 0 : 1;
    return ListView.builder(
      padding: padding,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: found.length + counted,
      itemBuilder: (context, index) {
        if (index < counted) return _Count(found.length);
        final (item, window) = found[index - counted];
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: FoxSpace.lg - FoxSpace.sm,
          ),
          child: MenuLine(
            line: index > counted,
            child: ItemRow(
              key: ValueKey(item.id),
              restaurantId: restaurantId,
              item: item,
              window: window,
            ),
          ),
        );
      },
    );
  }
}

class _Count extends StatelessWidget {
  const _Count(this.count);

  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      FoxSpace.lg,
      FoxSpace.md,
      FoxSpace.lg,
      0,
    ),
    child: Semantics(
      container: true,
      liveRegion: true,
      child: Text(
        AppLocalizations.of(context).customerMenuCount(count),
        key: const Key('menu-search-count'),
        style: FoxType.label.copyWith(
          color: Theme.of(context).extension<FoxColors>()!.text2,
        ),
      ),
    ),
  );
}
