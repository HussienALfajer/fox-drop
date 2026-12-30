import 'dart:async';

import 'package:core_maps/core_maps.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';

/// The statuses the customer follows the captain in (CU §11.3, U12: from
/// the pickup until the order ends).
const followedStatuses = {'pickedUp', 'picked_up', 'arrived'};

/// The captain on his way to the pin (CU §11.3). A new one is given with each
/// change; [ride] is the same one for as long as it is the same captain.
class Following {
  const Following({required this.ride, required this.restaurant});

  final Ride ride;
  final GeoPoint restaurant;

  GeoPoint get destination => ride.destination;
}

/// What is left of the way as it is said: to 50 m, never under it, and from
/// one kilometre on to 100 m.
int spokenMetres(double metres) => metres >= 975
    ? (metres / 100).round() * 100
    : metres < 75
    ? 50
    : (metres / 50).round() * 50;

/// The point of a `captain.position` publication of [orderId], or null for
/// any other publication.
({GeoPoint point, DateTime at})? positionOf(
  Map<String, Object?> data,
  String orderId,
) {
  if (data['type'] != 'captain.position' || data['orderId'] != orderId) {
    return null;
  }
  final latitude = data['latitude'];
  final longitude = data['longitude'];
  final at = DateTime.tryParse('${data['recordedAt']}');
  if (latitude is! num || longitude is! num || at == null) return null;
  return (point: GeoPoint(latitude.toDouble(), longitude.toDouble()), at: at);
}

/// How long the map waits to read the route again after a failed read.
const followRetry = Duration(seconds: 30);

/// The least time between two reads for a captain who took another way.
const awayRest = Duration(minutes: 1);

/// CU §11.3, architecture §6.2: the captain's way, read from
/// `GET /v1/customer/orders/{orderId}/route` when the map opens, after a
/// later reconnect that did not recover, after a handover
/// (`order.handed_over`) and when he took another way, then moved by each
/// `captain.position` on `order:{order_id}` (the order's feed ignores them:
/// they carry no version). A failed read leaves what is shown, and reads
/// again after [followRetry]; one for another way waits for the next position
/// after [awayRest].
final followingProvider = StreamProvider.autoDispose.family<Following, String>((
  ref,
  orderId,
) {
  final api = ref.watch(coreApiProvider).getCustomerApi();
  final transport = ref.watch(realtimeTransportProvider);
  final clock = ref.watch(serverClockProvider);
  final controller = StreamController<Following>();
  Following? shown;
  Timer? retry;
  // The read at opening stands for the first subscription's.
  var sawUp = false;
  // Only the newest read's answer counts: an earlier one may be of the captain
  // before a handover.
  var reads = 0;
  DateTime? askedAway;
  // One published while the first read of a captain ran.
  ({GeoPoint point, DateTime at})? early;
  var anotherCaptain = false;

  GeoPoint pointOf(dynamic p) =>
      GeoPoint((p.latitude as num).toDouble(), (p.longitude as num).toDouble());

  Future<void> read({bool away = false}) async {
    retry?.cancel();
    final mine = ++reads;
    try {
      final body = (await api.customerOrderRouteRoute(orderId: orderId)).data!;
      if (mine != reads || controller.isClosed) return;
      final destination = pointOf(body.destination);
      final before = shown?.ride;
      final ride =
          before == null || anotherCaptain || before.destination != destination
          ? Ride(destination: destination)
          : before;
      anotherCaptain = false;
      final now = clock.now();
      if (body.captain case final captain?) {
        ride.received(pointOf(captain), captain.recordedAt, now: now);
      }
      ride.follow(body.route?.line?.map(pointOf).toList());
      // A position published while the read ran stays.
      if (early case final position?) {
        ride.received(position.point, position.at, now: now);
      }
      early = null;
      shown = Following(ride: ride, restaurant: pointOf(body.restaurant));
      controller.add(shown!);
    } catch (_) {
      if (mine != reads || controller.isClosed) return;
      // Another way is asked for again by his next position.
      if (!away) retry = Timer(followRetry, read);
    }
  }

  void moved(({GeoPoint point, DateTime at}) position) {
    final following = shown;
    if (following == null || anotherCaptain) {
      if (early == null || position.at.isAfter(early!.at)) early = position;
      return;
    }
    final ride = following.ride;
    final before = ride.lastAt;
    final now = clock.now();
    ride.received(position.point, position.at, now: now);
    if (ride.lastAt == before) return;
    shown = Following(ride: ride, restaurant: following.restaurant);
    controller.add(shown!);
    final asked = askedAway;
    if (ride.away && (asked == null || now.difference(asked) >= awayRest)) {
      askedAway = now;
      unawaited(read(away: true));
    }
  }

  final signals = transport.channel('order:$orderId').listen((signal) {
    switch (signal) {
      case RealtimeUp(:final recovered):
        if (sawUp && !recovered) unawaited(read());
        sawUp = true;
      case RealtimePublication(:final data):
        // CA §9.10.1: the new captain's way from the receipt.
        if (data['type'] == 'order.handed_over') {
          anotherCaptain = true;
          early = null;
          unawaited(read());
          return;
        }
        if (positionOf(data, orderId) case final position?) moved(position);
      case RealtimeDown():
        // Without positions his last one grows old by itself (U59).
        break;
    }
  });
  unawaited(read());
  ref.onDispose(() {
    retry?.cancel();
    unawaited(signals.cancel());
    unawaited(controller.close());
  });
  return controller.stream;
});
