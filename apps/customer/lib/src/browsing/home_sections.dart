import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox_scene.dart';
import '../home/again_rail.dart';
import '../home/dock.dart';
import '../home/glide.dart';
import '../home/header.dart';
import '../home/order_card.dart';
import '../home/parts.dart';
import '../home/place.dart';
import '../home/place_panel.dart';
import '../home/pull.dart';
import '../home/shell.dart';
import '../home/stage.dart';
import '../home/steady.dart';
import '../location/delivery_point.dart';
import '../orders/my_orders.dart';
import '../orders/order_live.dart';
import 'all_restaurants.dart';
import 'banner_strip.dart';
import 'browsing.dart';
import 'categories.dart';
import 'category_row.dart';
import 'home_section.dart';
import 'refresh.dart';
import 'trade.dart';

/// The home's page over its scenery (CU §8.1, AP §9.11.3): the search and the
/// bell, the running orders, the sections the panel shows, in its order, then every restaurant
/// that delivers to the place. A section's restaurants come open first and
/// closed last (the server's order).
///
/// A chosen category takes the place of what is under the categories' row,
/// which then holds under the search. CU §4.5: shown from the last kept read
/// without a connection; a pull and the app's return to the foreground then
/// ask again (`refresh.dart`).
class HomeSections extends ConsumerStatefulWidget {
  const HomeSections({super.key, required this.stage, required this.sky});

  final HomeStage stage;

  /// The height of the scenery over the page, with no message over it.
  final double sky;

  @override
  ConsumerState<HomeSections> createState() => _HomeSectionsState();
}

class _HomeSectionsState extends ConsumerState<HomeSections>
    with SingleTickerProviderStateMixin {
  late final _glide = Glide(widget.stage.scroll, this);

  late final _lifecycle = AppLifecycleListener(
    onResume: () {
      if (ref.read(homeHereProvider).value?.offline ?? false) {
        unawaited(ref.read(homeRefreshProvider.notifier).run());
      }
    },
  );

  /// Its place changes between the page and the top; its movements go on.
  final _row = GlobalKey();

  /// How much of the page is over the categories' row.
  double _rowAt = 0;

  late final _seen = ref.read(orderCardsSeenProvider.notifier);

  /// How far the page scrolls until the orders' cards are behind the search.
  double _cardsGo = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _glide;
    _seen;
    widget.stage.addListener(_look);
  }

  @override
  void dispose() {
    final pull = widget.stage.pull;
    WidgetsBinding.instance.addPostFrameCallback((_) => pull.drop());
    widget.stage.removeListener(_look);
    // Without the page there is no card: the thin bar takes over.
    WidgetsBinding.instance.addPostFrameCallback((_) => _seen.set(false));
    _lifecycle.dispose();
    _glide.dispose();
    super.dispose();
  }

  void _look() => _seen.set(widget.stage.scrolled < _cardsGo);

  bool get _still => MediaQuery.disableAnimationsOf(context);

  /// What holds at the top: the phone's bar with the message, and the search.
  double get _top =>
      MediaQuery.paddingOf(context).top +
      widget.stage.lowered +
      HomeHeader.heightOf(context);

  /// The scroll at which the categories' row meets the search.
  double get _rowHolds {
    final position = widget.stage.scroll.position;
    return (_rowAt - _top).clamp(0.0, position.maxScrollExtent);
  }

  void _toTop() {
    final scroll = widget.stage.scroll;
    if (!scroll.hasClients) return;
    _goTo(0);
  }

  void _goTo(double offset) => _still ? _glide.jump(offset) : _glide.to(offset);

  /// A category was chosen while the row is in sight: the row goes to its place.
  void _chosen(String? before, String? now) {
    final home = ref.read(homeHereProvider).value;
    if (home == null) return;
    final l10n = AppLocalizations.of(context);
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        now == null
            ? l10n.customerHomeAll
            : [
                categoryName(ref, home, now) ?? l10n.customerCategory,
                l10n.customerRestaurantsCount(
                  home.list(now, ref.read(homeFiltersProvider)).length,
                ),
              ].join(l10n.listSeparator),
        TextDirection.rtl,
      ),
    );
    if (now == null) return;
    // Once the page is long enough to hold it there.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scroll = widget.stage.scroll;
      if (!mounted || !scroll.hasClients) return;
      if (scroll.offset < _rowHolds) _goTo(_rowHolds);
    });
  }

  /// What was under the row has gone: what comes begins at the row, wherever
  /// the page was scrolled to.
  void _traded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scroll = widget.stage.scroll;
      if (!mounted || !scroll.hasClients) return;
      // «الرئيسية» takes it further than that.
      if (_glide.rises) return;
      if (scroll.offset > _rowHolds) _glide.jump(_rowHolds);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stage = widget.stage;
    final top = MediaQuery.paddingOf(context).top;
    final home = ref.watch(homeHereProvider);
    final orders = ref.watch(runningOrdersProvider);
    _cardsGo =
        widget.sky +
        OrderCards.heightOf(context, orders.length) -
        top -
        FoxSpace.md;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _look();
    });
    ref.listen(homeTopProvider, (_, _) => _toTop());
    ref.listen<String?>(chosenCategoryProvider, _chosen);
    ref.listen(homeRefreshProvider, (was, reads) {
      if (was != true || reads) return;
      switch (ref.read(homeRefreshProvider.notifier).last) {
        case HomeRead.fresh:
          unawaited(
            SemanticsService.sendAnnouncement(
              View.of(context),
              l10n.customerRefreshed,
              TextDirection.rtl,
            ),
          );
        // Each of the others shows by itself.
        case HomeRead.offline || HomeRead.failed || null:
      }
    });
    final page = CustomScrollView(
      key: const Key('home-page'),
      controller: stage.scroll,
      physics: PullPhysics(
        pull: stage.pull,
        parent: const AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        // The search holds under the phone's own bar and the message.
        PinnedHeaderSliver(
          child: ListenableBuilder(
            listenable: stage,
            builder: (context, _) => SizedBox(height: top + stage.lowered),
          ),
        ),
        // The scenery shows through.
        SliverToBoxAdapter(child: SizedBox(height: widget.sky - top)),
        PinnedHeaderSliver(
          child: ListenableBuilder(
            listenable: stage,
            builder: (context, _) =>
                stage.scrolled > widget.sky - top - FoxSpace.sm
                ? const HomeHeader(held: true)
                : const HomeHeader(held: false),
          ),
        ),
        SteadySliver(
          key: const ValueKey('orders'),
          child: orders.isEmpty ? null : OrderCards(orders: orders),
        ),
        ...switch (home.value) {
          null => const [HomeSkeleton()],
          final value when value.restaurants.isEmpty => _none(l10n, value),
          final value => _some(l10n, value, orders: orders.isNotEmpty),
        },
      ],
    );
    return ListenableBuilder(
      listenable: stage.pull,
      builder: (context, child) =>
          Transform.translate(offset: Offset(0, stage.pull.down), child: child),
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (metrics) {
          if (metrics.depth == 0) stage.settle();
          return false;
        },
        child: NotificationListener<ScrollEndNotification>(
          onNotification: (end) {
            if (end.depth == 0) stage.pull.release();
            return false;
          },
          child: Listener(onPointerDown: (_) => _glide.stop(), child: page),
        ),
      ),
    );
  }

  /// No restaurant at the place: a code's banner still opens (the server keeps
  /// it), so the banners stay over the words.
  List<Widget> _none(AppLocalizations l10n, HomeView home) => [
    if (home.banners.isNotEmpty &&
        home.sections.any((each) => each.kind == HomeSectionKind.banners))
      _banners(home),
    SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.only(
          top: SectionHead.over(context),
          bottom: _bottom,
        ),
        child: EmptyPart(
          scene: FoxScene.noRestaurants,
          title: l10n.customerNoRestaurantsHere,
          line: l10n.customerNoRestaurantsTryPlace,
          action: l10n.customerChooseOnMap,
          onAction: () => unawaited(_anotherPlace()),
        ),
      ),
    ),
  ];

  Future<void> _anotherPlace() async {
    final point = await choosePointOnMap(
      context,
      ref.read(deliveryPointProvider),
    );
    if (point == null || !mounted) return;
    await ref.read(deliveryPointProvider.notifier).usePin(point);
  }

  Widget _banners(HomeView home) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.only(top: FoxSpace.xs),
      child: BannerStrip(banners: home.banners),
    ),
  );

  /// Where the banners stand: in the panel's place, and under the first section
  /// while an order runs (owner, 2026-12-27). Both places are always there, so
  /// neither jumps when an order comes or ends.
  Widget _bannersAt(HomeView home, {required bool here, bool under = false}) =>
      SteadySliver(
        key: ValueKey(('banners', under)),
        child: here
            ? Padding(
                padding: EdgeInsets.only(
                  top: under ? FoxSpace.xl : FoxSpace.xs,
                ),
                child: BannerStrip(banners: home.banners),
              )
            : null,
      );

  List<Widget> _some(
    AppLocalizations l10n,
    HomeView home, {
    required bool orders,
  }) {
    final chosen = ref.watch(chosenCategoryProvider);
    final categories = ref.watch(categoriesProvider);
    final row = switch (categories.value) {
      final value? when value.isNotEmpty => CategoryRow(
        key: _row,
        categories: value,
      ),
      _ => null,
    };
    final at = home.sections.indexWhere(
      (each) => each.kind == HomeSectionKind.categories,
    );
    // Without the row in the panel's order, a banner's category stands over all
    // the restaurants.
    final split = at < 0 ? home.sections.length : at;
    final waits = at >= 0 && !categories.hasValue && !categories.hasError;
    final banners = home.banners.isEmpty
        ? -1
        : home.sections.indexWhere(
            (each) => each.kind == HomeSectionKind.banners,
          );
    final first = home.sections.indexWhere(
      (each) => _isShown(l10n, home, each),
    );
    // Banners that are under a section already stay in their place.
    final move = banners >= 0 && first > banners;
    Iterable<Widget> section(int i) sync* {
      final each = home.sections[i];
      if (i == banners) {
        yield _bannersAt(home, here: !(move && orders));
      } else if (_isShown(l10n, home, each)) {
        yield _section(l10n, home, each);
      }
      if (move && i == first) {
        yield _bannersAt(home, here: orders, under: true);
      }
    }

    final again = againHere(
      ref.watch(signedInProvider)
          ? ref.watch(againOrdersProvider).value ?? const []
          : const [],
      home.restaurants.map((card) => card.id),
    );
    // Under the banners that open the page, or first; always over the
    // categories.
    final againAt = banners == 0 && split > 0 ? 1 : 0;
    final rail = SteadySliver(
      key: const ValueKey('again'),
      child: again.isEmpty ? null : AgainRail(home: home, orders: again),
    );
    return [
      for (var i = 0; i < split; i++) ...[
        if (i == againAt) rail,
        ...section(i),
      ],
      if (againAt >= split) rail,
      if (at >= 0 && row == null && categories.hasError)
        SliverToBoxAdapter(
          child: Center(
            child: FoxButton(
              kind: FoxButtonKind.quiet,
              wide: false,
              label: l10n.customerTryAgain,
              onPressed: () => ref.invalidate(categoriesProvider),
            ),
          ),
        ),
      if (waits || row != null && (at >= 0 || chosen != null))
        SliverToBoxAdapter(child: SizedBox(height: CategoryRow.topOf(context))),
      SliverLayoutBuilder(
        builder: (context, constraints) {
          _rowAt = constraints.precedingScrollExtent;
          return const SliverToBoxAdapter();
        },
      ),
      if (waits)
        const SliverToBoxAdapter(child: CategoryRowSkeleton())
      else if (row != null)
        if (chosen != null)
          PinnedHeaderSliver(child: row)
        else if (at >= 0)
          SliverToBoxAdapter(child: row),
      SliverTrade(
        value: chosen,
        onTrade: _traded,
        builder: (context, category) => SliverMainAxisGroup(
          slivers: [
            if (category == null)
              for (var i = split; i < home.sections.length; i++) ...section(i),
            AllRestaurants(
              // Another category is another list: only one of them fades.
              key: ValueKey(('home-all', category)),
              home: home,
              category: category,
            ),
            // A short list still leaves the row at the top, until it has gone.
            SliverLayoutBuilder(
              builder: (context, constraints) => SliverToBoxAdapter(
                child: SizedBox(
                  height: (category ?? chosen) == null
                      ? _bottom
                      : math.max(
                          _bottom,
                          _rowAt -
                              _top +
                              constraints.viewportMainAxisExtent -
                              constraints.precedingScrollExtent,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  double get _bottom => MediaQuery.paddingOf(context).bottom + FoxSpace.xl;

  /// CU §19 item 7: a section without a restaurant is not there.
  bool _isShown(AppLocalizations l10n, HomeView home, HomeSection section) =>
      !const {
        HomeSectionKind.banners,
        HomeSectionKind.categories,
      }.contains(section.kind) &&
      sectionWords(l10n, section) != null &&
      home.cardsOf(section).isNotEmpty;

  /// One that [_isShown].
  Widget _section(AppLocalizations l10n, HomeView home, HomeSection section) {
    final words = sectionWords(l10n, section)!;
    return SliverToBoxAdapter(
      child: HomeSectionView(
        key: Key('home-section-${home.sections.indexOf(section)}'),
        section: section,
        title: words.$1,
        line: words.$2,
        cards: home.cardsOf(section),
      ),
    );
  }
}

/// The places of the banner, the categories and the first cards while the home
/// is read for the first time.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  static const _banner = 134.0;
  static const _shortBanner = 100.0;
  static const _loader = 38.0;
  static const _titleWidth = 130.0;
  static const _titleHeight = 26.0;
  static const _cardWidth = 248.0;
  static const _cardHeight = 124.0;
  static const _nameWidth = 150.0;
  static const _nameHeight = 18.0;
  static const _lineWidth = 110.0;
  static const _lineHeight = 14.0;

  @override
  Widget build(BuildContext context) {
    final height = shortPhone(context) ? _shortBanner : _banner;
    const sides = EdgeInsets.symmetric(horizontal: FoxSpace.lg);
    Widget rail(List<Widget> parts, {EdgeInsets? padding}) =>
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: padding,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(spacing: FoxSpace.md, children: parts),
        );
    return SliverToBoxAdapter(
      key: const Key('home-loading'),
      child: Padding(
        padding: const EdgeInsets.only(top: FoxSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: sides,
                  child: FoxSkeleton(
                    child: FoxBone(height: height, radius: FoxRadius.lg),
                  ),
                ),
                FoxLoader(
                  label: AppLocalizations.of(
                    context,
                  ).customerRestaurantsLoading,
                  width: _loader,
                ),
              ],
            ),
            const SizedBox(height: FoxSpace.xl),
            FoxSkeleton(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  rail([
                    for (var i = 0; i < 5; i++)
                      const FoxBone(
                        width: FoxSize.tileLg,
                        height: FoxSize.tileLg,
                        radius: FoxRadius.lg,
                      ),
                    // Off the edge, as the row that takes its place.
                  ], padding: sides),
                  SizedBox(height: SectionHead.over(context) + FoxSpace.xl),
                  Padding(
                    padding: sides,
                    child: FoxBone(width: _titleWidth, height: _titleHeight),
                  ),
                  const SizedBox(height: FoxSpace.lg),
                  Padding(
                    padding: sides,
                    child: rail([
                      for (var i = 0; i < 2; i++)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: FoxSpace.sm,
                          children: [
                            FoxBone(
                              width: _cardWidth,
                              height: _cardHeight,
                              radius: FoxRadius.lg,
                            ),
                            FoxBone(width: _nameWidth, height: _nameHeight),
                            FoxBone(width: _lineWidth, height: _lineHeight),
                          ],
                        ),
                    ]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
