import 'package:core_api/core_api.dart';
import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../browsing/browse_cache.dart';
import 'order_live.dart';
import 'order_screen.dart';

typedef OrderSummary = CustomerOrderHistoryDtoOutputOrdersInner;

/// «طلباتي» as read so far: the active orders first, then the past ones,
/// newest first, and the cursor of the next page of past ones.
class MyOrdersView {
  const MyOrdersView(this.orders, this.next, {this.loadingMore = false});

  final List<OrderSummary> orders;

  /// Null once every page is read.
  final String? next;
  final bool loadingMore;

  List<OrderSummary> get active => [
    for (final order in orders)
      if (order.active) order,
  ];

  List<OrderSummary> get past => [
    for (final order in orders)
      if (!order.active) order,
  ];
}

/// CU §12.3 «طلباتي» (slice 2.28b): `GET /v1/customer/orders`, the first
/// page on opening, then «عرض المزيد» reads the next 20 past orders.
class MyOrders extends AsyncNotifier<MyOrdersView> {
  @override
  Future<MyOrdersView> build() async {
    // Another account never sees the first one's orders.
    browsingAccount(ref);
    final page = await _page(null);
    return MyOrdersView(page.orders.toList(), page.next);
  }

  Future<CustomerOrderHistoryDtoOutput> _page(String? cursor) async =>
      (await ref
              .read(coreApiProvider)
              .getCustomerApi()
              .customerOrdersHistory(cursor: cursor))
          .data!;

  /// Reads the first page again behind the list: a new or changed order takes
  /// its place, and the pages read after it stay. A failed one changes nothing.
  Future<void> readAgain() async {
    final view = state.value;
    if (view == null || state.isLoading || view.loadingMore) return;
    try {
      final page = await _page(null);
      if (!ref.mounted || !identical(state.value, view)) return;
      final fresh = {for (final order in page.orders) order.id};
      final rest = [
        for (final order in view.orders)
          if (!order.active && !fresh.contains(order.id)) order,
      ];
      // Nothing of the old list is on the page: orders between the two may be
      // missing, so only the new page is certain.
      final joined = view.orders.any((order) => fresh.contains(order.id));
      state = AsyncData(
        joined
            ? MyOrdersView([...page.orders, ...rest], view.next)
            : MyOrdersView(page.orders.toList(), page.next),
      );
    } on Object {
      return;
    }
  }

  /// The next page, once at a time; a failed one leaves the list as it was.
  Future<bool> loadMore() async {
    final view = state.value;
    if (view == null || view.next == null || view.loadingMore) return true;
    state = AsyncData(MyOrdersView(view.orders, view.next, loadingMore: true));
    try {
      final page = await _page(view.next);
      // A refresh meanwhile wins.
      if (!identical(state.value?.orders, view.orders)) return true;
      // An active order that ended since the first page comes again.
      final shown = {for (final order in view.orders) order.id};
      state = AsyncData(
        MyOrdersView([
          ...view.orders,
          for (final order in page.orders)
            if (!shown.contains(order.id)) order,
        ], page.next),
      );
      return true;
    } on Object {
      if (identical(state.value?.orders, view.orders)) state = AsyncData(view);
      return false;
    }
  }
}

/// The past orders that can be ordered again, for the home (CU §12.3): of the
/// first page of the history, which holds the last 20. Read again when a running
/// order ends. The home shows nothing in their place while the read fails, so
/// it is read again.
final againOrdersProvider = FutureProvider.autoDispose<List<OrderSummary>>((
  ref,
) async {
  if (browsingAccount(ref) == null) return const [];
  ref.listen(runningOrdersProvider, (was, now) {
    final running = {for (final order in now) order.id};
    if (was?.any((order) => !running.contains(order.id)) ?? false) {
      ref.invalidateSelf();
    }
  });
  return ref.readAgainOnFailure(() async {
    final page =
        (await ref
                .watch(coreApiProvider)
                .getCustomerApi()
                .customerOrdersHistory())
            .data!;
    return [
      for (final order in page.orders)
        if (!order.active && order.orderAgain) order,
    ];
  });
});

/// The most past orders the home shows.
const _mostAgain = 10;

/// Of [orders], the newest one of each restaurant that is among [restaurants].
List<OrderSummary> againHere(
  List<OrderSummary> orders,
  Iterable<String> restaurants,
) {
  final here = restaurants.toSet();
  final newest = [...orders]..sort((a, b) => b.placedAt.compareTo(a.placedAt));
  return [
    for (final order in newest)
      // Each restaurant leaves the set with its first one.
      if (here.remove(order.restaurant.id)) order,
  ].take(_mostAgain).toList();
}

final myOrdersProvider =
    AsyncNotifierProvider.autoDispose<MyOrders, MyOrdersView>(MyOrders.new);

/// A status in «طلباتي» and a step of the detail's timeline (CU §12.3).
String historyStatusText(AppLocalizations l10n, String status) =>
    switch (status) {
      'delivered' => l10n.customerTimelineDelivered,
      'failed' => l10n.customerTimelineFailed,
      'rejected' => l10n.customerTimelineRejected,
      'cancelled' => l10n.customerTimelineCancelled,
      _ => statusText(l10n, status),
    };

/// A step of the order detail's timeline (CU §12.3).
String timelineStepText(AppLocalizations l10n, String step) => switch (step) {
  'placed' => l10n.customerTimelinePlaced,
  'accepted' => l10n.customerTimelineAccepted,
  'picked_up' || 'pickedUp' => l10n.customerTimelinePickedUp,
  'arrived' => l10n.customerTimelineArrived,
  _ => historyStatusText(l10n, step),
};
