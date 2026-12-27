import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'account/account_banners.dart';
import 'browsing/home_sections.dart';
import 'cart/cart.dart';
import 'emergency_stop.dart';
import 'home/ask_view.dart';
import 'home/parts.dart';
import 'home/place.dart';
import 'home/place_pill.dart';
import 'home/shell.dart';
import 'location/delivery_point.dart';
import 'orders/order_live.dart';
import 'orders/order_screen.dart';
import 'scenery/scenery.dart';
import 'terms.dart';

/// «الرئيسية» (CU §7.1, §7.2, §8.1): what the app needs to know about the
/// place first, then the restaurants that deliver to it, under the place's
/// name. The restaurants are unstyled until D.18d, and the order's and the
/// cart's bars until D.18e.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  /// The sky under the phone's own bar, over the restaurants.
  static const _sky = 96.0;
  static const _shortSky = 70.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
    // The tabs' bar, which stands over the page.
    final under = media.padding.bottom;
    final bars = active.isNotEmpty || cart != null;
    ref.listen(homeTopProvider, (_, _) => _toTop(context));

    Widget page = switch (shows) {
      HomeWaits() => ColoredBox(
        color: colors.tintSky,
        child: const SizedBox.expand(),
      ),
      final HomeAsks asks => AskView(
        asks: asks,
        top: named ? top + pill : media.padding.top,
      ),
      HomeOpens() => _Open(
        sky: math.max(
          media.padding.top + (shortPhone(context) ? _shortSky : _sky),
          top + pill + FoxSpace.sm,
        ),
      ),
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
      child: Scaffold(
        backgroundColor: asks ? colors.surface : colors.canvas,
        body: Stack(
          fit: StackFit.expand,
          children: [
            page,
            if (named)
              PositionedDirectional(
                top: top,
                start: FoxSpace.lg,
                child: PlacePill(
                  place: place,
                  // A question says so on its own button.
                  checking: !asks && point is PointLocating,
                ),
              ),
          ],
        ),
      ),
    );
  }

  static void _toTop(BuildContext context) {
    final scroll = PrimaryScrollController.maybeOf(context);
    if (scroll == null || !scroll.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      scroll.jumpTo(0);
    } else {
      unawaited(
        scroll.animateTo(0, duration: FoxMotion.close, curve: FoxMotion.out),
      );
    }
  }
}

/// The restaurants, on a page whose top covers the edge of the sky.
class _Open extends ConsumerWidget {
  const _Open({required this.sky});

  final double sky;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: sky,
          child: const HomeSky(),
        ),
        // The sky goes on behind the page's round corners.
        Positioned(
          top: sky,
          left: 0,
          right: 0,
          height: FoxRadius.xl,
          child: ColoredBox(color: colors.tintSky),
        ),
        Positioned.fill(
          top: sky,
          child: Material(
            color: colors.canvas,
            clipBehavior: Clip.antiAlias,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(FoxRadius.xl),
            ),
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: Column(
                children: [
                  // CU §5.5 (slice 2.25a): the block, the dues and the review
                  // stop.
                  const AccountStateBanners(),
                  // CU §6.2 item 2: the emergency stop's browsing message.
                  const EmergencyStopNotice(),
                  // CU §6.2 item 5: terms waiting for acceptance.
                  if (ref.watch(termsPendingProvider))
                    ListTile(
                      key: const Key('terms-pending'),
                      title: Text(l10n.customerTermsPending),
                      trailing: TextButton(
                        onPressed: () => context.push('/terms'),
                        child: Text(l10n.customerTermsShow),
                      ),
                    ),
                  // CU §8.3: the search box on the home header.
                  ListTile(
                    key: const Key('home-search'),
                    leading: const Icon(Icons.search),
                    title: Text(l10n.customerSearchHint),
                    onTap: () => context.go('/search'),
                  ),
                  // CU §8.1: the sections in the panel's order (slice 2.27b).
                  const Expanded(child: HomeSections()),
                ],
              ),
            ),
          ),
        ),
      ],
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
