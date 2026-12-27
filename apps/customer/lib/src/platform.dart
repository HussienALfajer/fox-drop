import 'dart:async';

import 'package:core_platform/core_platform.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api.dart';
import 'device.dart';
import 'location/delivery_point.dart';

/// The app's update and maintenance (CU §4.2, §4.7), kept current from the
/// app's start for its whole run (`packages/core_platform/CLAUDE.md`).
final platformCheckProvider = Provider<PlatformCheck>((ref) {
  final api = ref.watch(coreApiProvider).getCustomerApi();
  final check = PlatformCheck(() async {
    final answer = await api.customerPlatformGet(version: appVersion);
    return platformStatusOf(answer.data!);
  });
  ref.onDispose(check.dispose);
  check.start();
  return check;
});

/// Whether the platform takes orders in the place's city, and when it opens
/// next while it does not.
typedef PlatformHours = ({bool open, DateTime? opensAt});

/// The hours kept current. The server answers when it opens and not when it
/// closes: they are read at the opening, and every few minutes while it is
/// open, always by the server's clock.
class HoursCheck extends KeptRead<PlatformHours> {
  HoursCheck._(this._until, Future<PlatformHours> Function() read)
    : super(read, (open: true, opensAt: null));

  factory HoursCheck(
    Future<PlatformHours> Function() read,
    Duration Function(DateTime at) until,
  ) {
    late final HoursCheck check;
    return check = HoursCheck._(until, () async {
      final hours = await read();
      check._again(hours);
      return hours;
    });
  }

  static const _whileOpen = Duration(minutes: 5);

  final Duration Function(DateTime at) _until;
  Timer? _next;
  bool _gone = false;

  void _again(PlatformHours hours) {
    _next?.cancel();
    if (_gone) return;
    final opens = hours.opensAt;
    final left = hours.open || opens == null ? Duration.zero : _until(opens);
    // A moment later than the opening, so that the answer is the new one.
    final wait = left == Duration.zero
        ? _whileOpen
        : left + const Duration(seconds: 1);
    _next = Timer(wait, () => unawaited(check()));
  }

  @override
  void dispose() {
    _gone = true;
    _next?.cancel();
    super.dispose();
  }
}

/// The hours of the place's city (CU §4.7, §6.2), or null without a checked
/// place.
final hoursCheckProvider = Provider.autoDispose<HoursCheck?>((ref) {
  final point = ref.watch(
    deliveryPointProvider.select((p) => p is PointChecked ? p.point : null),
  );
  if (point == null) return null;
  final api = ref.watch(coreApiProvider).getCustomerApi();
  final check = HoursCheck(() async {
    final answer = await api.customerPlatformGet(
      version: appVersion,
      latitude: '${point.latitude}',
      longitude: '${point.longitude}',
    );
    final hours = answer.data!.hours;
    return (open: hours?.open ?? true, opensAt: hours?.opensAt);
  }, ref.watch(serverClockProvider).until);
  ref.onDispose(check.dispose);
  check.start();
  return check;
});

/// The hours as last answered; open until the server says otherwise.
final platformHoursProvider = Provider.autoDispose<PlatformHours>((ref) {
  final check = ref.watch(hoursCheckProvider);
  if (check == null) return (open: true, opensAt: null);
  void changed() => ref.invalidateSelf();
  check.addListener(changed);
  ref.onDispose(() => check.removeListener(changed));
  return check.value;
});
