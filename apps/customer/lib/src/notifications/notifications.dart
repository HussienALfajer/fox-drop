import 'package:core_api/core_api.dart';
import 'package:core_auth/core_auth.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../auth.dart';
import '../device.dart';
import 'push.dart';

typedef CustomerNotification = CustomerNotificationsDtoOutputNotificationsInner;

/// The signed-in account, or null for a guest.
final _accountProvider = Provider.autoDispose<String?>(
  (ref) => ref.watch(
    customerAuth.session.select(
      (session) => switch (session.value) {
        SignedIn(:final accountId) => accountId,
        _ => null,
      },
    ),
  ),
);

/// «الإشعارات» (CU §13): every push the account received in the last 30
/// days, newest first, as the server answers them. Read again each time the
/// screen opens, by a pull, when the app is back in front, and when a push
/// arrives in it, which the phone does not show.
final notificationsProvider =
    FutureProvider.autoDispose<List<CustomerNotification>>((ref) async {
      ref.watch(_accountProvider);
      final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
      ref.onDispose(lifecycle.dispose);
      final pushes = ref
          .watch(pushProvider)
          .received
          .listen((_) => ref.invalidateSelf());
      ref.onDispose(pushes.cancel);
      final answer = await ref
          .read(coreApiProvider)
          .getCustomerApi()
          .customerNotificationsList();
      return answer.data!.notifications.toList();
    });

/// The newest notification the account has looked at, kept on the phone: the
/// server does not know what was read (D.18d).
class NotificationsSeen extends AsyncNotifier<DateTime?> {
  static String key(String account) => 'notifications_seen_$account';

  @override
  Future<DateTime?> build() async {
    final account = ref.watch(_accountProvider);
    if (account == null) return null;
    final kept = await ref.read(deviceStoreProvider).read(key(account));
    return kept == null ? null : DateTime.tryParse(kept);
  }

  /// The customer has [list] in front of them.
  Future<void> look(List<CustomerNotification> list) async {
    final account = ref.read(_accountProvider);
    final before = await future;
    if (account == null || list.isEmpty || !ref.mounted) return;
    // Another account's phone by now.
    if (ref.read(_accountProvider) != account) return;
    final newest = list
        .map((notification) => notification.at)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    if (before != null && !newest.isAfter(before)) return;
    state = AsyncData(newest);
    await ref
        .read(deviceStoreProvider)
        .write(key(account), newest.toUtc().toIso8601String());
  }
}

final notificationsSeenProvider =
    AsyncNotifierProvider<NotificationsSeen, DateTime?>(NotificationsSeen.new);

/// How many notifications are newer than the last look, for the home's bell
/// (CU §8.1): 0 until both are read.
final newNotificationsProvider = Provider.autoDispose<int>((ref) {
  if (ref.watch(_accountProvider) == null) return 0;
  final list = ref.watch(notificationsProvider).value;
  final seen = ref.watch(notificationsSeenProvider);
  if (list == null || !seen.hasValue) return 0;
  final last = seen.value;
  return last == null
      ? list.length
      : list.where((notification) => notification.at.isAfter(last)).length;
});
