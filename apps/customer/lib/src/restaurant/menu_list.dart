import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../home/parts.dart';
import 'item_row.dart';

/// Where the menu's categories stand on the page, and which photos are near the
/// screen.
///
/// A category's place is known only once every row over it has its height, so
/// all of them are laid out: a few more in each frame, after the page has
/// opened ([MenuPage]). Their photos are asked for only near the screen.
class MenuPlaces {
  /// With [was], the menu as last read, what stays in it keeps its place and
  /// its photo.
  MenuPlaces(this.restaurantId, this.menu, {MenuPlaces? was})
    : _lists = [
        for (final category in menu)
          was?._listOf(category.id) ?? GlobalKey(debugLabel: category.id),
      ],
      _near = [
        for (final category in menu)
          [
            for (final item in category.items)
              was?._nearOf(item.id) ?? ValueNotifier(false),
          ],
      ];

  final String restaurantId;
  final List<MenuCategory> menu;
  final List<GlobalKey> _lists;
  final List<List<ValueNotifier<bool>>> _near;

  GlobalKey? _listOf(String category) {
    final index = menu.indexWhere((each) => each.id == category);
    return index < 0 ? null : _lists[index];
  }

  ValueNotifier<bool>? _nearOf(String item) {
    for (final (i, category) in menu.indexed) {
      final index = category.items.indexWhere((each) => each.id == item);
      if (index >= 0) return _near[i][index];
    }
    return null;
  }

  /// A list for each category, its title first. The same ones for as long as
  /// the menu is: a page that builds again builds none of its rows.
  late final slivers = [
    for (final (i, category) in menu.indexed)
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: _side),
        sliver: SliverList.builder(
          key: _lists[i],
          itemCount: category.items.length + 1,
          itemBuilder: (context, index) => index == 0
              ? _Title(category)
              : MenuLine(
                  line: index > 1,
                  child: ItemRow(
                    restaurantId: restaurantId,
                    item: category.items[index - 1],
                    window: category.window,
                    near: _near[i][index - 1],
                  ),
                ),
        ),
      ),
  ];

  /// The page's edge, less what a row has beside its words.
  static const _side = FoxSpace.lg - FoxSpace.sm;

  RenderSliverMultiBoxAdaptor? _list(int category) {
    final list = _lists[category].currentContext?.findRenderObject();
    return list is RenderSliverMultiBoxAdaptor && list.geometry != null
        ? list
        : null;
  }

  /// Where the page is when [category] is at its top, under what is [held]
  /// there; null before it is laid out.
  double? placeOf(int category, {required double held}) {
    final list = _list(category);
    if (list == null) return null;
    return math.max(0, list.constraints.precedingScrollExtent - held + _closer);
  }

  /// A pressed category's title stands a little nearer than it does among the
  /// rows.
  static const _closer = FoxSpace.sm;

  /// Which category the page is at.
  int at(double offset, {required double held}) {
    var now = 0;
    for (var i = 0; i < menu.length; i++) {
      final place = placeOf(i, held: held);
      if (place != null && place <= offset + _slack) now = i;
    }
    return now;
  }

  static const _slack = FoxSpace.md;

  /// How high the last category is.
  double get lastExtent => _list(menu.length - 1)?.geometry?.scrollExtent ?? 0;

  /// Asks for the photos within a screen of what is shown.
  void look(ScrollPosition position) {
    final screen = position.viewportDimension;
    final from = position.pixels - screen;
    final to = position.pixels + 2 * screen;
    for (var i = 0; i < menu.length; i++) {
      final list = _list(i);
      if (list == null) continue;
      final start = list.constraints.precedingScrollExtent;
      if (start > to || start + list.geometry!.scrollExtent < from) continue;
      for (var row = list.firstChild; row != null; row = list.childAfter(row)) {
        final index = list.indexOf(row);
        final at = start + (list.childScrollOffset(row) ?? 0);
        // The first is the category's title.
        if (index > 0 && at < to && at + row.size.height > from) {
          _near[i][index - 1].value = true;
        }
      }
    }
  }
}

class _Title extends StatelessWidget {
  const _Title(this.category);

  final MenuCategory category;

  static const _shortTop = 14.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final short = shortPhone(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        FoxSpace.sm,
        short ? _shortTop : FoxSpace.xl,
        FoxSpace.sm,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              category.name,
              key: Key('menu-title-${category.id}'),
              style: (short ? FoxType.name : FoxType.heading).copyWith(
                color: colors.text,
              ),
            ),
          ),
          if (category.window case final window?)
            Row(
              spacing: FoxSpace.sm,
              children: [
                FoxIcon(
                  FoxGlyph.clock,
                  size: FoxSize.iconSm,
                  color: colors.text2,
                ),
                Expanded(
                  child: Text(
                    l10n.customerMenuWindow(
                      l10n.formatMinuteOfDay(window.startsAt),
                      l10n.formatMinuteOfDay(window.endsAt),
                    ),
                    style: FoxType.label.copyWith(color: colors.text2),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A thin line over a row, but for the first of its category.
class MenuLine extends StatelessWidget {
  const MenuLine({super.key, required this.line, required this.child});

  final bool line;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!line) return child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(
          height: FoxStroke.thin,
          thickness: FoxStroke.thin,
          indent: FoxSpace.sm,
          endIndent: FoxSpace.sm,
          color: Theme.of(context).extension<FoxColors>()!.divider,
        ),
        child,
      ],
    );
  }
}

/// The page's end: clear of what floats over it, and long enough for the last
/// category to reach the top.
class MenuTail extends LeafRenderObjectWidget {
  const MenuTail({
    super.key,
    required this.places,
    required this.held,
    required this.foot,
  });

  final MenuPlaces places;
  final double held;
  final double foot;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTail(places, held, foot);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderTail)
        .._places = places
        .._held = held
        .._foot = foot
        ..markNeedsLayout();
}

class _RenderTail extends RenderSliver {
  _RenderTail(this._places, this._held, this._foot);

  MenuPlaces _places;
  double _held;
  double _foot;

  @override
  void performLayout() {
    final tall = _places.menu.isEmpty
        ? _foot
        : math.max(
            _foot,
            constraints.viewportMainAxisExtent -
                _held +
                MenuPlaces._closer -
                _places.lastExtent,
          );
    geometry = SliverGeometry(
      scrollExtent: tall,
      maxPaintExtent: tall,
      paintExtent: calculatePaintOffset(constraints, from: 0, to: tall),
      cacheExtent: calculateCacheOffset(constraints, from: 0, to: tall),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {}
}

/// Lets a page of [slivers] lay out all of them without a long frame: what is
/// near the screen at first, and [_step] more in each frame once the page has
/// opened: 150 rows in one frame held the app for 74 ms.
/// [MenuPageState.layOut] ends it at once.
class MenuPage extends StatefulWidget {
  const MenuPage({super.key, required this.controller, required this.slivers});

  final ScrollController controller;
  final List<Widget> slivers;

  @override
  State<MenuPage> createState() => MenuPageState();
}

class MenuPageState extends State<MenuPage> {
  static const _first = 250.0;
  static const _step = 600.0;

  /// More than any menu is high.
  static const _all = 1e6;

  final _room = ValueNotifier(_first);
  Animation<double>? _opening;
  int? _frame;

  /// Every row has its height.
  bool get laidOut => _room.value == _all;

  void layOut() => _room.value = _all;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final opening = ModalRoute.of(context)?.animation;
    if (opening == _opening) return;
    _opening?.removeStatusListener(_opened);
    _opening = opening?..addStatusListener(_opened);
    _next();
  }

  void _opened(AnimationStatus status) => _next();

  void _next() {
    if (laidOut || _frame != null) return;
    if (!(_opening?.isCompleted ?? true)) return;
    _frame = SchedulerBinding.instance.scheduleFrameCallback((_) {
      _frame = null;
      if (!mounted) return;
      final position = widget.controller.hasClients
          ? widget.controller.position
          : null;
      final end = position == null || !position.hasContentDimensions
          ? double.infinity
          : position.maxScrollExtent + position.viewportDimension;
      _room.value = _room.value + _step > end ? _all : _room.value + _step;
      _next();
    });
  }

  @override
  void dispose() {
    _opening?.removeStatusListener(_opened);
    if (_frame case final frame?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(frame);
    }
    _room.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _room,
    builder: (context, room, _) => CustomScrollView(
      key: const Key('restaurant-page'),
      controller: widget.controller,
      scrollCacheExtent: ScrollCacheExtent.pixels(room),
      slivers: widget.slivers,
    ),
  );
}
