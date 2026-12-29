import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/categories.dart';
import '../opening_ride/ride_spots.dart';
import '../orders/my_orders.dart';
import '../orders/order_live.dart';
import 'dock.dart';
import 'place.dart';

/// The app's four tabs (CU §6.1), in the bar's order, with their paths.
enum HomeTab {
  home('/', FoxGlyph.home, Key('open-home')),
  search('/search', FoxGlyph.search, Key('open-search')),
  orders('/orders', FoxGlyph.orders, Key('open-my-orders')),
  account('/account', FoxGlyph.user, Key('open-account'));

  const HomeTab(this.path, this.glyph, this.key);

  final String path;
  final FoxGlyph glyph;
  final Key key;

  String label(AppLocalizations l10n) => switch (this) {
    home => l10n.customerTabHome,
    search => l10n.customerSearchTitle,
    orders => l10n.customerMyOrdersTitle,
    account => l10n.customerMyAccountTitle,
  };

  /// Whether [path] is a tab itself, not a page over one.
  static bool isPath(String path) => values.any((tab) => tab.path == path);
}

/// Counts the presses on «الرئيسية» while it is open: the home then goes to
/// its top.
class HomeTop extends Notifier<int> {
  @override
  int build() => 0;

  void go() => state++;
}

final homeTopProvider = NotifierProvider<HomeTop, int>(HomeTop.new);

/// The tabs and the bar that floats over them. Each tab keeps its place; what
/// opens over them covers the bar. The phone's back leads from another tab to
/// «الرئيسية», from a chosen category to «الكل», then out of the app.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.tabs});

  final StatefulNavigationShell tabs;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  /// Kept for the end, when `ref` is no longer to be used.
  late final _orders = ref.read(runningOrdersProvider.notifier);
  late final _lifecycle = AppLifecycleListener(
    onHide: () => _hide(true),
    onShow: () => _hide(false),
  );
  bool _hidden = false;
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _orders;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _covered = !TickerMode.valuesOf(context).enabled;
    _follow();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _orders.letGo();
    super.dispose();
  }

  void _hide(bool hidden) {
    _hidden = hidden;
    // Now: no frame comes while the app is in the background.
    _orders.follow(_follows);
  }

  /// The home and the search show the running orders.
  bool get _docks => const {
    HomeTab.home,
    HomeTab.search,
  }.contains(HomeTab.values[widget.tabs.currentIndex]);

  /// The orders are followed while they can be seen, and let go under another
  /// screen, on the other tabs and in the background (CU §4.3).
  bool get _follows => _docks && !_covered && !_hidden;

  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _orders.follow(_follows);
  });

  @override
  void didUpdateWidget(HomeShell old) {
    super.didUpdateWidget(old);
    _follow();
    final now = widget.tabs.currentIndex;
    if (now == old.tabs.currentIndex || now != HomeTab.orders.index) return;
    // «طلباتي» stays as it was read; what changed since is read behind it,
    // whoever opened it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.exists(myOrdersProvider)) {
        ref.read(myOrdersProvider.notifier).readAgain();
      }
    });
  }

  /// Every restaurant again.
  void _all() => ref.read(chosenCategoryProvider.notifier).choose(null);

  void _open(HomeTab tab) {
    final tabs = widget.tabs;
    if (tab.index == tabs.currentIndex) {
      if (tab == HomeTab.home) {
        _all();
        ref.read(homeTopProvider.notifier).go();
      }
      return;
    }
    // The search's keyboard does not stay over another tab.
    FocusManager.instance.primaryFocus?.unfocus();
    tabs.goBranch(tab.index, initialLocation: true);
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.tabs;
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final home = tabs.currentIndex == HomeTab.home.index;
    // A question's card is the bar's ground; everything else scrolls under it.
    final asks = home && ref.watch(homeShowsProvider) is! HomeOpens;
    final filtered = !asks && ref.watch(chosenCategoryProvider) != null;
    return PopScope(
      canPop: home && !filtered,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        home ? _all() : _open(HomeTab.home);
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: colors.canvas.withValues(alpha: 0),
        body: UnderRide(color: colors.canvas, child: tabs),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_docks)
              HomeDock(
                home: home,
                ground: asks ? colors.surface : colors.canvas,
              ),
            FoxNavBar(
              places: [
                for (final tab in HomeTab.values)
                  (glyph: tab.glyph, label: tab.label(l10n)),
              ],
              chosen: tabs.currentIndex,
              ground: asks ? null : colors.canvas,
              keyOf: (place) => HomeTab.values[place].key,
              onChosen: (place) => _open(HomeTab.values[place]),
            ),
          ],
        ),
      ),
    );
  }
}
