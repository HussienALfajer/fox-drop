import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../location/delivery_point.dart';
import '../notifications/notifications.dart';
import '../platform.dart';
import 'browsing.dart';
import 'categories.dart';

/// Whether the home is being read again because the customer asked: by a pull,
/// or by the message of the lost connection.
///
/// CU §4.5: the zone check is asked again after it failed, else the home, its
/// banners and the categories. It ends with the live read, not the kept one.
class HomeRefresh extends Notifier<bool> {
  Future<void>? _running;

  @override
  bool build() => false;

  Future<void> run() => _running ??= _run().whenComplete(() {
    _running = null;
    if (ref.mounted) state = false;
  });

  Future<void> _run() async {
    state = true;
    final again = ref.read(deliveryPointProvider.notifier).retry();
    if (ref.read(deliveryPointProvider) case PointLocating()) return again;
    // The kept place shows and is asked about again behind the list.
    unawaited(again);
    ref
      ..invalidate(categoriesProvider)
      ..invalidate(notificationsProvider)
      ..invalidate(homeProvider);
    if (ref.exists(hoursCheckProvider)) {
      unawaited(ref.read(hoursCheckProvider)?.check());
    }
    final done = Completer<void>();
    final listening = ref.listen(homeProvider, (_, next) {
      final ended =
          next.hasError ||
          (!next.isLoading && next.hasValue && !next.requireValue.pending);
      if (ended && !done.isCompleted) done.complete();
    }, fireImmediately: true);
    try {
      await done.future;
    } finally {
      listening.close();
    }
  }
}

final homeRefreshProvider = NotifierProvider<HomeRefresh, bool>(
  HomeRefresh.new,
);
