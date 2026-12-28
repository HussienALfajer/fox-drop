import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account/account_state.dart';
import '../emergency_stop.dart';
import '../location/delivery_point.dart';
import '../notifications/notifications.dart';
import '../orders/my_orders.dart';
import '../orders/order_live.dart';
import '../platform.dart';
import 'browsing.dart';
import 'categories.dart';

/// How a new read of the home ended.
enum HomeRead {
  /// The server answered.
  fresh,

  /// No answer: the kept home stays, and its message says so.
  offline,

  /// The server answered with an error; the question takes the list's place.
  failed,
}

/// Whether the home is being read again because the customer asked: by a pull,
/// or by the message of the lost connection.
///
/// CU §4.5: the zone check is asked again after it failed, else the home, its
/// banners, the categories and the customer's orders. It ends with the live
/// read, not the kept one.
class HomeRefresh extends Notifier<bool> {
  Future<void>? _running;

  /// How the last one ended; null when the place is asked about instead, which
  /// shows by itself.
  HomeRead? last;

  @override
  bool build() => false;

  Future<void> run() => _running ??= _run().whenComplete(() {
    _running = null;
    if (ref.mounted) state = false;
  });

  Future<void> _run() async {
    last = null;
    state = true;
    final again = ref.read(deliveryPointProvider.notifier).retry();
    if (ref.read(deliveryPointProvider) case PointLocating()) return again;
    // The kept place shows and is asked about again behind the list.
    unawaited(again);
    ref
      ..invalidate(categoriesProvider)
      ..invalidate(notificationsProvider)
      ..invalidate(accountStateProvider)
      ..invalidate(activeOrdersProvider)
      ..invalidate(againOrdersProvider)
      ..invalidate(homeProvider);
    if (ref.exists(hoursCheckProvider)) {
      unawaited(ref.read(hoursCheckProvider)?.check());
    }
    if (ref.exists(emergencyStopProvider)) {
      unawaited(ref.read(emergencyStopProvider)?.check());
    }
    final done = Completer<HomeRead>();
    final listening = ref.listen(homeProvider, (_, next) {
      // Also what the last read ended with, until this one ends.
      if (next.isLoading || done.isCompleted) return;
      if (next.hasError) return done.complete(HomeRead.failed);
      final home = next.requireValue;
      if (home.pending) return;
      done.complete(home.offline ? HomeRead.offline : HomeRead.fresh);
    }, fireImmediately: true);
    try {
      last = await done.future;
    } finally {
      listening.close();
    }
  }
}

final homeRefreshProvider = NotifierProvider<HomeRefresh, bool>(
  HomeRefresh.new,
);
