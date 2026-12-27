import 'package:core_api/core_api.dart';
import 'package:core_auth/core_auth.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../browsing/browse_cache.dart';

typedef CustomerOrder = CustomerOrderDtoOutputOrder;

/// The statuses that end an order (AP §8.1).
const endedStatuses = {'delivered', 'rejected', 'cancelled', 'failed'};

/// One order kept current over `order:{order_id}` (CU §4.3, §11): fetched
/// on opening, after each newer event and every reconnect without recovery,
/// and every 30 seconds while the socket is down.
final orderFeedProvider = Provider.autoDispose
    .family<LiveFeed<CustomerOrder>, String>((ref, id) {
      final api = ref.watch(coreApiProvider).getCustomerApi();
      final feed = LiveFeed<CustomerOrder>(
        transport: ref.watch(realtimeTransportProvider),
        channel: 'order:$id',
        fetch: () async =>
            (await api.customerOrdersOrder(orderId: id)).data!.order,
        versions: (order) => {order.id: order.version},
      );
      feed.start();
      ref.onDispose(feed.close);
      return feed;
    });

final orderProvider = StreamProvider.autoDispose
    .family<LiveState<CustomerOrder>, String>((ref, id) async* {
      yield* ref.watch(orderFeedProvider(id)).watch();
    });

/// The five steps of the progress bar (CU §11.1): «تأكيد المطعم» ·
/// «التحضير» · «في الطريق» · «عند الباب» · «التسليم».
enum OrderStep { confirm, preparing, onTheWay, atDoor, delivered }

/// The step an order is at; null once it ended without delivery. A pending
/// pickup request stays at the restaurant's step (CU §11.2).
OrderStep? stepOf(String status) => switch (status) {
  'placed' => OrderStep.confirm,
  'accepted' || 'ready' => OrderStep.preparing,
  'pickedUp' || 'picked_up' => OrderStep.onTheWay,
  'arrived' => OrderStep.atDoor,
  'delivered' => OrderStep.delivered,
  _ => null,
};

/// The title and subtitle of CU §11.2 and §11.9, as data the screen turns
/// into strings.
sealed class OrderTitle {
  const OrderTitle();
}

/// «بانتظار تأكيد المطعم» — «أرسلنا طلبك إلى {المطعم}».
class AwaitingRestaurant extends OrderTitle {
  const AwaitingRestaurant(this.restaurant);
  final String restaurant;
}

/// «المطعم يحضّر طلبك», with «يصل حوالي {الساعة}», or the captain on the
/// way to the restaurant or at it.
class Preparing extends OrderTitle {
  const Preparing({this.promisedAt, this.captain, this.captainThere = false});
  final DateTime? promisedAt;
  final String? captain;
  final bool captainThere;
}

/// «طلبك جاهز» — «ينتظر الكابتن» or «الكابتن يستلم طلبك الآن».
class ReadyForCaptain extends OrderTitle {
  const ReadyForCaptain({required this.captainThere});
  final bool captainThere;
}

/// «في الطريق إليك» — «الكابتن {الاسم} استلم طلبك», or «المبلغ المطلوب
/// الآن: {المبلغ}» once operations set an outcome with an amount to collect.
class OnTheWay extends OrderTitle {
  const OnTheWay(this.captain, {this.dueNow});
  final String captain;

  /// CU §11.6 (K9, slice 2.11b): the amount the captain still collects, in
  /// minor units of the order's currency.
  final String? dueNow;
}

/// «الكابتن عند الباب» — «جهّز {المبلغ}», or «المبلغ المطلوب الآن: {المبلغ}».
class AtDoor extends OrderTitle {
  const AtDoor({this.dueNow});

  final String? dueNow;
}

/// «تم التسليم» — «بالعافية!».
class Delivered extends OrderTitle {
  const Delivered({this.paidNothing = false});

  /// CU §11.9: a free or damaged order operations delivered with nothing to
  /// pay, «لم تدفع شيئاً لهذا الطلب» (AP §8.9).
  final bool paidNothing;
}

/// CU §11.9: «لم يرد المطعم على طلبك، نعتذر» (AP §8.3), its own wording.
class NoRestaurantResponse extends OrderTitle {
  const NoRestaurantResponse();
}

/// CU §11.9: «نعتذر، لم يقبل المطعم طلبك», with the reason's customer text
/// the order kept (CU Appendix C).
class Rejected extends OrderTitle {
  const Rejected(this.text);

  final String? text;
}

/// CU §11.9: «أُلغي طلبك» by operations, with the customer-facing reason
/// the order kept from Content (CU Appendix C).
class Cancelled extends OrderTitle {
  const Cancelled(this.text);

  final String? text;
}

/// CU §11.9: «ألغيت طلبك», the customer's own while placed (§11.4).
class CancelledByYou extends OrderTitle {
  const CancelledByYou();
}

/// CU §11.9: «تعذّر التسليم», with the reason the outcome kept from Content
/// (CU Appendix C).
class Failed extends OrderTitle {
  const Failed(this.text);

  final String? text;
}

OrderTitle titleOf(CustomerOrder order) {
  final captain = order.captain;
  final outcome = order.outcome;
  // CU §11.6: an outcome waiting for the captain to collect its amount.
  final dueNow = outcome != null && outcome.awaitingCollection
      ? outcome.amountToCollect.amount
      : null;
  return switch (order.status.name) {
    'placed' => AwaitingRestaurant(order.restaurant.nameAr),
    'accepted' => Preparing(
      promisedAt: order.promisedAt,
      captain: captain?.firstName,
      captainThere: captain?.atRestaurant ?? false,
    ),
    'ready' => ReadyForCaptain(captainThere: captain?.atRestaurant ?? false),
    'pickedUp' ||
    'picked_up' => OnTheWay(captain?.firstName ?? '', dueNow: dueNow),
    'arrived' => AtDoor(dueNow: dueNow),
    'delivered' => Delivered(
      paidNothing: order.outcome?.amountToCollect.amount == '0',
    ),
    'rejected' => Rejected(order.rejection?.text),
    'failed' => Failed(order.outcome?.text),
    _ =>
      order.cancellation?.byCustomer ?? false
          ? const CancelledByYou()
          : order.cancellation?.reason == 'merchant_auto_cancel'
          ? const NoRestaurantResponse()
          : Cancelled(order.cancellation?.text),
  };
}

/// The customer's active orders (CU §6), newest first. What shows them is
/// absent while the read fails, so it is read again.
final activeOrdersProvider =
    FutureProvider.autoDispose<List<CustomerActiveOrdersDtoOutputOrdersInner>>((
      ref,
    ) {
      // Another account never sees the first one's orders.
      browsingAccount(ref);
      return ref.readAgainOnFailure(() async {
        final response = await ref
            .watch(coreApiProvider)
            .getCustomerApi()
            .customerOrdersActive();
        return response.data!.orders.toList();
      });
    });

/// The running orders as the home shows them (CU §6.1), the newest first. Each
/// one is the newest the server has answered: from the list of the active ones,
/// and from its own feed ([orderFeedProvider]) while the home follows them. An
/// order that ends leaves them; its own screen tells how.
class RunningOrders extends Notifier<List<CustomerOrder>> {
  final _latest = <String, CustomerOrder>{};
  final _feeds =
      <String, ProviderSubscription<AsyncValue<LiveState<CustomerOrder>>>>{};
  bool _followed = false;
  bool _left = false;

  @override
  List<CustomerOrder> build() {
    ref.onDispose(_close);
    _latest.clear();
    if (browsingAccount(ref) == null) return const [];
    ref.listen(activeOrdersProvider, (_, read) {
      if (read case AsyncData(:final value, isLoading: false)) _take(value);
    });
    _take(ref.read(activeOrdersProvider).value ?? const [], shows: false);
    return _shown();
  }

  @override
  bool updateShouldNotify(
    List<CustomerOrder> previous,
    List<CustomerOrder> next,
  ) => !listEquals(previous, next);

  /// Whether the home is on the screen. It then follows each order, and what
  /// changed while it was away is read again; else it holds no channel and asks
  /// for nothing.
  void follow(bool on) {
    if (!on) return letGo();
    if (_followed) return;
    _followed = true;
    // Also when the app began under another screen, as a notification opens it.
    if (_left) ref.invalidate(activeOrdersProvider);
    _left = false;
    _listen();
    state = _shown();
  }

  void letGo() {
    _left = true;
    _followed = false;
    _close();
  }

  void _close() {
    for (final feed in _feeds.values) {
      feed.close();
    }
    _feeds.clear();
  }

  /// The server's list says which orders run.
  void _take(
    List<CustomerActiveOrdersDtoOutputOrdersInner> listed, {
    bool shows = true,
  }) {
    final ids = {for (final order in listed) order.id};
    _latest.removeWhere((id, _) => !ids.contains(id));
    listed.map(_asOrder).forEach(_keep);
    _listen();
    if (shows) state = _shown();
  }

  void _keep(CustomerOrder order) {
    final known = _latest[order.id];
    // An answer that was on its way may be older than what the feed gave.
    if (known == null || order.version >= known.version) {
      _latest[order.id] = order;
    }
  }

  /// A feed for each order that runs, and for no other. Whoever calls it shows
  /// what the feeds gave.
  void _listen() {
    final runs = _followed
        ? {for (final order in _shown()) order.id}
        : const <String>{};
    _feeds.removeWhere((id, feed) {
      if (runs.contains(id)) return false;
      feed.close();
      return true;
    });
    for (final id in runs) {
      _feeds[id] ??= ref.listen(orderProvider(id), (_, read) {
        final order = read.value?.value;
        if (order == null) return;
        _keep(order);
        if (endedStatuses.contains(order.status.name)) _listen();
        state = _shown();
      });
      // The order's own screen may know more than the list by now.
      if (_feeds[id]!.read().value?.value case final order?) _keep(order);
    }
  }

  List<CustomerOrder> _shown() => [
    for (final order in _latest.values)
      if (!endedStatuses.contains(order.status.name)) order,
  ]..sort((a, b) => b.placedAt.compareTo(a.placedAt));
}

final runningOrdersProvider =
    NotifierProvider<RunningOrders, List<CustomerOrder>>(RunningOrders.new);

/// An order of the list as its own read answers it: the same fields, which the
/// generated client gives two types.
CustomerOrder _asOrder(CustomerActiveOrdersDtoOutputOrdersInner order) =>
    standardSerializers.deserializeWith(
      CustomerOrder.serializer,
      standardSerializers.serializeWith(
        CustomerActiveOrdersDtoOutputOrdersInner.serializer,
        order,
      ),
    )!;

/// What the captain collects at the door (CU §11.6): an outcome's amount once
/// operations set one, else the total. Null when nothing is to be paid.
String? amountDue(CustomerOrder order) {
  final outcome = order.outcome;
  final due = outcome != null && outcome.awaitingCollection
      ? outcome.amountToCollect.amount
      : order.money.total;
  return BigInt.parse(due) == BigInt.zero ? null : due;
}
