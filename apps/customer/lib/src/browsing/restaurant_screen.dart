import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../emergency_stop.dart';
import '../home/glide.dart';
import '../home/notices.dart';
import '../home/place.dart';
import '../home/spring.dart';
import '../item/item_photo.dart';
import '../location/delivery_point.dart';
import '../restaurant/cart_dock.dart';
import '../restaurant/category_tabs.dart';
import '../restaurant/header.dart';
import '../restaurant/menu_list.dart';
import '../restaurant/menu_search.dart';
import '../restaurant/page_states.dart';
import '../restaurant/row_counter.dart';
import '../restaurant/top_bar.dart';
import 'browsing.dart';
import 'heart_button.dart';

/// A restaurant's page (CU §9.1 to §9.3, §9.5): who it is and whether it
/// delivers now, the menu with its categories held under the bar, the search in
/// it, and the cart. Its parts are in `restaurant/`.
class RestaurantScreen extends ConsumerStatefulWidget {
  const RestaurantScreen({super.key, required this.restaurantId});

  final String restaurantId;

  @override
  ConsumerState<RestaurantScreen> createState() => _RestaurantScreenState();
}

class _RestaurantScreenState extends ConsumerState<RestaurantScreen>
    with SingleTickerProviderStateMixin {
  static const _groundWay = 24.0;
  static const _nameWay = 16.0;

  final _scroll = ScrollController();
  late final _glide = Glide(_scroll, this);
  final _menuPage = GlobalKey<MenuPageState>();
  final _search = GlobalKey<MenuSearchState>();
  final _view = GlobalKey();
  final _name = GlobalKey();
  final _message = GlobalKey();
  final _bar = ValueNotifier<BarShown>((ground: 0, name: 0));

  /// Whether the page's own message is out of sight.
  final _away = ValueNotifier(false);

  /// What the cart's bar takes of the page's foot, 0 without one.
  final _dock = ValueNotifier<double>(0);

  /// Which category the page is at.
  final _at = ValueNotifier(0);
  MenuPlaces? _places;

  bool _searching = false;

  /// Whether the search hides the whole page.
  bool _covered = false;

  /// Whether the page shown is the kept one because no answer came; it stays
  /// said while a new read is on its way.
  bool _offline = false;

  // CU §4.5: a page shown offline is read again when the app returns.
  late final _lifecycle = AppLifecycleListener(
    onResume: () {
      if (_offline) _read();
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _glide;
    _scroll.addListener(_moved);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _glide.dispose();
    _scroll.dispose();
    _bar.dispose();
    _away.dispose();
    _dock.dispose();
    _at.dispose();
    super.dispose();
  }

  void _read() {
    // The place is asked about too, when that had no answer.
    unawaited(ref.read(deliveryPointProvider.notifier).retry());
    ref.invalidate(restaurantPageProvider(widget.restaurantId));
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/');

  /// What holds at the page's top under [context]: the bar and the categories.
  double _heldIn(BuildContext context) =>
      PageBar.heightOf(context) + CategoryTabs.heightOf(context);

  /// The same, where the page stands: a strip over it takes the status bar's
  /// room.
  double get _held => _heldIn(_view.currentContext!);

  /// Where the page's own name ends, from the page's top.
  double _nameEnd = double.infinity;

  /// And its message; it never passes when there is none.
  double _messageEnd = double.infinity;

  /// After each layout of the page: its header may have another height.
  void _laidOut() {
    if (!mounted || !_scroll.hasClients) return;
    // Out of the page's reach it is where it was.
    if (_endOf(_name) case final end?) {
      _nameEnd = end;
      _messageEnd = _endOf(_message) ?? double.infinity;
    }
    _moved();
  }

  /// Where what [key] is on ends, from the page's top.
  double? _endOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final view = _view.currentContext!.findRenderObject();
    final end = box.localToGlobal(Offset(0, box.size.height), ancestor: view);
    return end.dy + _scroll.offset;
  }

  /// With each scroll, before the page is laid out at its new place: nothing
  /// here asks where a box is.
  void _moved() {
    final view = _view.currentContext;
    if (!mounted || view == null) return;
    _places?.look(_scroll.position);
    if (!_glide.moves) _follow();
    // The bar's ground is there once the cover is behind it, and its name once
    // the page's own is.
    final head = PageBar.heightOf(view);
    final bottom = _nameEnd - _scroll.offset;
    _bar.value = (
      ground: share(
        _scroll.offset,
        coverHeight(view) - coverOverlap - head,
        _groundWay,
      ),
      name: share(head, bottom, _nameWay),
    );
    _away.value = _searching || _messageEnd - _scroll.offset <= head;
  }

  void _follow() {
    if (_places case final places?) {
      _at.value = places.at(_scroll.offset, held: _held);
    }
  }

  void _choose(int category) {
    _glide.stop();
    _at.value = category;
    // Its place is known once every row over it is laid out.
    _menuPage.currentState!.layOut();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final place = _places?.placeOf(category, held: _held);
      if (place == null) return;
      final to = place.clamp(0.0, _scroll.position.maxScrollExtent);
      MediaQuery.disableAnimationsOf(context) ? _glide.jump(to) : _glide.to(to);
    });
    // Nothing else may ask for a frame.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// A finger on the page ends its way to a category.
  void _touched() {
    if (!_glide.moves) return;
    _glide.stop();
    _follow();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final read = ref.watch(restaurantPageProvider(widget.restaurantId));
    final point = ref.watch(deliveryPointProvider.select(servedPoint));
    // The app's first read of the place: until it ends nothing says there is
    // none.
    final waits = ref.watch(homeShowsProvider) is HomeWaits;
    final last = read.value;
    // After a change of the place its last value is another place's, with its
    // fee and its time (as `homeHereProvider`).
    final browsed = last == null || point == null || last.point == point
        ? last
        : null;
    if (browsed != null && !browsed.pending) _offline = browsed.offline;
    final page = read.hasError ? null : browsed?.body;
    final instead = switch (read) {
      _ when read.isLoading => null,
      AsyncError(:final error) =>
        _isGone(error) ? InsteadOfPage.gone : InsteadOfPage.failed,
      AsyncData(value: null) when !waits => _noPage(
        ref.watch(deliveryPointProvider),
      ),
      _ => null,
    };
    // The search goes with the page it is in, and does not come back with it.
    if (page == null) _searching = _covered = false;
    final stop = ref.watch(stopMessageProvider);
    final strip = stop != null
        ? HomeNoticeStrip(notice: StopNotice(stop))
        : page != null && _offline
        ? _offlineStrip(busy: read.isLoading || browsed!.pending)
        : null;
    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) unawaited(_search.currentState?.close());
      },
      child: Scaffold(
        backgroundColor: colors.canvas,
        // Only the search has a field, and it makes room for the keyboard
        // itself: the page's rows are not laid out again.
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            strip ?? const SizedBox.shrink(),
            Expanded(
              child: _Room(
                underStrip: strip != null,
                child: Builder(
                  key: _view,
                  builder: (context) => page == null
                      ? _without(instead)
                      : _page(context, page, underStrip: strip != null),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool _isGone(Object error) =>
      error is DioException && error.response?.statusCode == 404;

  /// Why no restaurant was asked for: what is known of the place. Null while a
  /// check that had no answer is tried again.
  static InsteadOfPage? _noPage(DeliveryPointState place) =>
      switch (shownPlace(place)) {
        PointUnavailable(failure: null) when place is PointLocating => null,
        PointUnavailable(failure: null) => InsteadOfPage.failed,
        PointChecked(coverage: PointCoverage.noRestaurants) =>
          InsteadOfPage.noRestaurants,
        PointChecked() => InsteadOfPage.outside,
        _ => InsteadOfPage.noPlace,
      };

  Widget _offlineStrip({required bool busy}) {
    final l10n = AppLocalizations.of(context);
    return FoxStrip(
      key: const Key('offline'),
      tone: FoxStripTone.calm,
      glyph: FoxGlyph.alert,
      text: l10n.customerOfflineKept,
      actions: [
        FoxStripAction(
          key: const Key('offline-retry'),
          label: l10n.customerRetry,
          busyLabel: busy ? l10n.customerMenuLoading : null,
          onPressed: _read,
        ),
      ],
    );
  }

  /// Before the page, or in its place.
  Widget _without(InsteadOfPage? instead) => Stack(
    fit: StackFit.expand,
    children: [
      if (instead == null)
        const RestaurantBones()
      else
        RestaurantInstead(
          why: instead,
          onRetry: _read,
          onBrowse: () => context.go('/'),
        ),
      Align(
        alignment: Alignment.topCenter,
        child: PageBar(
          name: '',
          nameKey: const Key('restaurant-top-name'),
          shown: const AlwaysStoppedAnimation((ground: 0, name: 0)),
          onBack: _leave,
        ),
      ),
    ],
  );

  Widget _page(
    BuildContext context,
    RestaurantPage page, {
    required bool underStrip,
  }) {
    final l10n = AppLocalizations.of(context);
    final menu = page.menu.toList();
    final last = _places;
    // The live read is mostly the kept one again: its rows then stay.
    final places = last != null && _same(last.menu, menu)
        ? last
        : _places = MenuPlaces(page.id, menu, was: last);
    final now = ref.watch(serverClockProvider).now();
    WidgetsBinding.instance.addPostFrameCallback((_) => _laidOut());
    return MenuOrders(
      restaurantId: page.id,
      restaurantName: page.nameAr,
      blocked: restaurantBlock(l10n, page, now),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Visibility(
            visible: !_covered,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Listener(
                  onPointerDown: (_) => _touched(),
                  child: MenuPage(
                    key: _menuPage,
                    controller: _scroll,
                    slivers: [
                      SliverToBoxAdapter(
                        child: RestaurantHeader(
                          page: page,
                          now: now,
                          scroll: _scroll,
                          nameKey: _name,
                          messageKey: _message,
                        ),
                      ),
                      if (menu.isNotEmpty)
                        SliverHeld(
                          top: PageBar.heightOf(context),
                          child: ValueListenableBuilder(
                            valueListenable: _at,
                            builder: (context, at, _) => CategoryTabs(
                              categories: menu,
                              chosen: at.clamp(0, menu.length - 1),
                              onPressed: _choose,
                            ),
                          ),
                        ),
                      ...places.slivers,
                      ValueListenableBuilder(
                        valueListenable: _dock,
                        builder: (context, dock, _) => MenuTail(
                          places: places,
                          held: _heldIn(context),
                          foot: math.max(
                            dock,
                            MediaQuery.paddingOf(context).bottom + FoxSpace.lg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!underStrip && page.coverKey != null)
                  const Align(
                    alignment: Alignment.topCenter,
                    child: PhotoShade(),
                  ),
                Align(
                  alignment: Alignment.topCenter,
                  child: PageBar(
                    name: page.nameAr,
                    nameKey: const Key('restaurant-top-name'),
                    shown: _bar,
                    line: menu.isEmpty,
                    onBack: _leave,
                    actions: [
                      if (menu.isNotEmpty)
                        FoxRoundButton(
                          key: const Key('menu-search-open'),
                          glyph: FoxGlyph.search,
                          label: l10n.customerMenuSearch,
                          onPressed: () => setState(() => _searching = true),
                        ),
                      FoxHeart(
                        key: Key('heart-${page.id}'),
                        restaurantId: page.id,
                        restaurantName: page.nameAr,
                        favourite: page.favourite,
                        ground: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_searching)
            MenuSearch(
              key: _search,
              restaurantId: page.id,
              menu: menu,
              foot: _dock,
              onCovers: (covers) => setState(() => _covered = covers),
              onClosed: () => setState(() => _searching = false),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: CartDock(page: page, away: _away, height: _dock),
          ),
        ],
      ),
    );
  }

  static bool _same(List<MenuCategory> a, List<MenuCategory> b) =>
      a.length == b.length && a.indexed.every((each) => each.$2 == b[each.$1]);
}

/// The room that the phone's own bars take of the page, the same while the
/// keyboard is up: it covers the foot of the page, which does not move, and
/// only what reads the keyboard's height builds as it comes. A strip over the
/// page takes the status bar's.
class _Room extends StatelessWidget {
  const _Room({required this.underStrip, required this.child});

  final bool underStrip;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // smooth: one widget, whose child is the same one on each frame.
    final phone = MediaQuery.of(context);
    final room = phone.copyWith(padding: phone.viewPadding);
    return MediaQuery(
      data: underStrip ? room.removePadding(removeTop: true) : room,
      child: child,
    );
  }
}
