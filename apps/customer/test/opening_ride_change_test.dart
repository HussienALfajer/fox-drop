import 'dart:async';

import 'package:core_push/core_push.dart';
import 'package:core_push/testing.dart';
import 'package:customer/src/location/delivery_point.dart';
import 'package:customer/src/notifications/push.dart';
import 'package:customer/src/opening_ride/ride.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// The opening scene when something changes under it or the phone is slow.

class _SilentPush extends FakePush {
  @override
  Future<PushData?> initialTap() => Completer<PushData?>().future;
}

Future<Ride> _open(WidgetTester tester, TestApp app) async {
  await app.pump(tester, size: const Size(390, 844), settle: false);
  return app.container.read(openingRideProvider);
}

/// Plays on until [done], and says for how many milliseconds.
Future<int> _play(
  WidgetTester tester,
  bool Function() done, {
  void Function()? each,
}) async {
  for (var ms = 0; ms < 6000; ms += 10) {
    if (done()) return ms;
    await tester.pump(const Duration(milliseconds: 10));
    each?.call();
  }
  fail('it never came');
}

void main() {
  for (final (name, change) in [
    (
      'another screen',
      (TestApp app) =>
          unawaited(app.container.read(routerProvider).push('/terms')),
    ),
    (
      'a home without the place',
      (TestApp app) {
        app.device.values.clear();
        app.container.invalidate(deliveryPointProvider);
      },
    ),
  ]) {
    testWidgets('$name during the arrival: the scene fades from over it', (
      tester,
    ) async {
      final app = TestApp(ride: true)..keepPlace();
      final ride = await _open(tester, app);
      await _play(tester, () => ride.phase == RidePhase.arrives);
      await _play(tester, () => ride.ms > Ride.stop + 400);
      final before = ride.frame!;
      change(app);
      var fades = false;
      final took = await _play(
        tester,
        () => ride.phase == RidePhase.over,
        each: () {
          if (ride.phase != RidePhase.leaves || fades) return;
          fades = true;
          // The picture goes on from where it was, over a page in its place.
          final frame = ride.frame!;
          expect(frame.drop, 0);
          expect(frame.road, closeTo(before.road, 60));
          expect(frame.ground, closeTo(before.ground, 60));
          expect(
            (frame.mark.rect.center - before.mark.rect.center).distance,
            lessThan(60),
          );
        },
      );
      expect(fades, isTrue);
      expect(took, lessThanOrEqualTo(260));
      await app.done(tester);
    });
  }

  testWidgets('a touch does not wait for the phone to say what started it', (
    tester,
  ) async {
    final app = TestApp(
      ride: true,
      overrides: [pushProvider.overrideWithValue(_SilentPush())],
    );
    final ride = await _open(tester, app);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tapAt(const Offset(200, 400));
    expect(
      await _play(tester, () => ride.phase == RidePhase.over),
      lessThanOrEqualTo(210),
    );
    await tester.pump(const Duration(seconds: 1));
    await app.done(tester);
  });

  testWidgets('a screen reader hears the home while the scene plays', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final app = TestApp(ride: true);
    final ride = await _open(tester, app);
    await _play(tester, () => ride.ms > 1000);
    expect(find.bySemanticsLabel('أين نوصل طلبك؟'), findsOneWidget);
    await _play(tester, () => ride.phase == RidePhase.over);
    handle.dispose();
  });
}
