import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'browsing/home_sections.dart';
import 'browsing/refresh.dart';
import 'cart/cart.dart';
import 'home/ask_view.dart';
import 'home/parts.dart';
import 'home/place.dart';
import 'home/place_pill.dart';
import 'home/pull.dart';
import 'home/stage.dart';
import 'location/delivery_point.dart';
import 'orders/order_live.dart';
import 'orders/order_screen.dart';
import 'scenery/scenery.dart';

/// «الرئيسية» (CU §7.1, §7.2, §8.1): what the app needs to know about the
/// place first, then the restaurants that deliver to it, under the place's
/// name. The order's and the cart's bars are unstyled until D.18e.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  /// The sky under the phone's own bar, over the restaurants.
  static const _sky = 96.0;
  static const _shortSky = 70.0;

  late final _stage = HomeStage(this);

  @override
  void initState() {
    super.initState();
    _stage.pull.onRefresh = () => ref.read(homeRefreshProvider.notifier).run();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stage.pull.still = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _stage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shows = ref.watch(homeShowsProvider);
    final point = ref.watch(deliveryPointProvider);
    final place = shownPlace(point);
    final signedIn = ref.watch(signedInProvider);
    final cart = ref.watch(cartProvider).value?.cart;
    final active = signedIn
        ? ref.watch(activeOrdersProvider).value ?? const []
        : const <Object>[];
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final media = MediaQuery.of(context);
    final asks = shows is! HomeOpens;
    final named =
        place is PointChecked && !(shows is HomeAsks && !shows.ask.hasPlace);
    final top = media.padding.top + FoxSpace.xs;
    final pill = place is PointChecked
        ? PlacePill.heightOf(context, place)
        : 0.0;
    final sky = math.max(
      media.padding.top + (shortPhone(context) ? _shortSky : _sky),
      top + pill + FoxSpace.sm,
    );
    // The tabs' bar, which stands over the page.
    final under = media.padding.bottom;
    final bars = active.isNotEmpty || cart != null;

    Widget page = switch (shows) {
      HomeWaits() => ColoredBox(
        color: colors.tintSky,
        child: const SizedBox.expand(),
      ),
      final HomeAsks asks => AskView(
        asks: asks,
        top: named ? top + pill : media.padding.top,
      ),
      HomeOpens() => HomeSections(stage: _stage, sky: sky),
    };
    if (bars) {
      page = Column(
        children: [
          Expanded(
            child: MediaQuery(
              data: media.copyWith(padding: media.padding.copyWith(bottom: 0)),
              child: page,
            ),
          ),
          Material(
            color: asks ? colors.surface : colors.canvas,
            child: Padding(
              padding: EdgeInsets.only(bottom: under),
              child: Column(
                children: [
                  if (active.isNotEmpty) const ActiveOrdersBar(),
                  if (cart != null)
                    TextButton(
                      key: const Key('open-cart'),
                      onPressed: () => unawaited(context.push<void>('/cart')),
                      child: Text(
                        AppLocalizations.of(
                          context,
                        ).customerCartCount(cart.lines.length),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sceneryBars(theme, under: asks ? null : colors.canvas),
      // The phone's own bar, pressed on an iPhone, goes to the top of this one.
      child: PrimaryScrollController(
        controller: _stage.scroll,
        child: Scaffold(
          backgroundColor: asks ? colors.surface : colors.canvas,
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (!asks)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: sky + FoxRadius.xl,
                  child: StageSky(stage: _stage, height: sky),
                ),
              // One place in the stack for each, so none is built anew when the
              // question gives way to the restaurants.
              KeyedSubtree(key: const ValueKey('page'), child: page),
              if (named)
                ListenableBuilder(
                  key: const ValueKey('place'),
                  listenable: _stage,
                  builder: (context, child) => PositionedDirectional(
                    top: top + (asks ? 0 : _stage.shift),
                    start: FoxSpace.lg,
                    child: child!,
                  ),
                  child: PlacePill(
                    place: place,
                    // A question says so on its own button.
                    checking: !asks && point is PointLocating,
                  ),
                ),
              if (!asks) ...[
                StageMask(stage: _stage, height: sky),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: StageMessage(stage: _stage),
                ),
                ListenableBuilder(
                  listenable: _stage,
                  builder: (context, child) => Positioned(
                    top: media.padding.top + _stage.lowered,
                    left: 0,
                    right: 0,
                    child: child!,
                  ),
                  child: Center(
                    child: PullMark(
                      pull: _stage.pull,
                      label: AppLocalizations.of(
                        context,
                      ).customerRestaurantsLoading,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// CU §6: «طلبك من {المطعم}: {الحالة}», or the count with a list when
/// several orders are active. Also on the update and maintenance screen,
/// where an active order stays readable (CU §4.2, §4.7).
class ActiveOrdersBar extends ConsumerWidget {
  const ActiveOrdersBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final orders = ref.watch(activeOrdersProvider).value ?? const [];
    if (orders.isEmpty) return const SizedBox.shrink();
    if (orders.length == 1) {
      final order = orders.single;
      return ListTile(
        key: const Key('active-order'),
        title: Text(
          l10n.customerActiveOrder(
            order.restaurant.nameAr,
            statusText(l10n, order.status.name),
          ),
        ),
        onTap: () => context.push('/orders/${order.id}'),
      );
    }
    return ExpansionTile(
      key: const Key('active-order'),
      title: Text(l10n.customerActiveOrders(orders.length)),
      children: [
        for (final order in orders)
          ListTile(
            title: Text(
              l10n.customerActiveOrder(
                order.restaurant.nameAr,
                statusText(l10n, order.status.name),
              ),
            ),
            onTap: () => context.push('/orders/${order.id}'),
          ),
      ],
    );
  }
}
