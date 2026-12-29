import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_push/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:customer/src/browsing/home_sections.dart';
import 'package:customer/src/home/place_pill.dart';
import 'package:customer/src/home_screen.dart';
import 'package:customer/src/notifications/push.dart';
import 'package:customer/src/opening_ride/ride.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// The opening scene: when it plays, how long, and what ends it.

const _phone = Size(390, 844);

/// A phone whose session or kept place takes its time.
class _SlowDevice extends MemoryDeviceStore {
  _SlowDevice(this.slow);

  final String slow;
  final gate = Completer<void>();

  @override
  Future<String?> read(String key) async {
    if (key == slow) await gate.future;
    return super.read(key);
  }
}

extension on TestApp {
  Ride get ride => container.read(openingRideProvider);

  Future<void> open(WidgetTester tester) =>
      pump(tester, size: _phone, settle: false);

  /// Plays on until [done], and says how long the scene had run.
  Future<double> playUntil(
    WidgetTester tester,
    bool Function() done, {
    void Function()? each,
  }) async {
    for (var frame = 0; frame < 1000 && !done(); frame++) {
      await tester.pump(const Duration(milliseconds: 10));
      each?.call();
    }
    expect(done(), isTrue, reason: 'it never came');
    return ride.ms;
  }

  Future<double> playOut(WidgetTester tester, {void Function()? each}) =>
      playUntil(tester, () => ride.phase == RidePhase.over, each: each);
}

void main() {
  testWidgets('it takes 3 s on every opening', (tester) async {
    final device = MemoryDeviceStore();
    for (var opening = 0; opening < 2; opening++) {
      final app = TestApp(ride: true, device: device)..keepPlace();
      await app.open(tester);
      expect(await app.playOut(tester), closeTo(3000, 30));
      await app.done(tester);
    }
  });

  testWidgets('with no place yet it takes 3.2 s', (tester) async {
    final app = TestApp(ride: true);
    await app.open(tester);
    expect(await app.playOut(tester), closeTo(3212, 30));
    expect(find.text('أين نوصل طلبك؟'), findsOneWidget);
  });

  testWidgets('coming back from the background plays nothing', (tester) async {
    final app = TestApp(ride: true)..keepPlace();
    await app.open(tester);
    await app.playOut(tester);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.ride.phase, RidePhase.over);
    expect(find.byKey(const Key('ride')), findsNothing);
    await app.done(tester);
  });

  testWidgets('a tapped notification leads to its place, with no scene', (
    tester,
  ) async {
    final push = FakePush()..initial = {'target': 'codes', 'code': 'WELCOME'};
    final app = TestApp(
      ride: true,
      signedIn: true,
      overrides: [pushProvider.overrideWithValue(push)],
    )..keepPlace();
    await app.open(tester);
    await app.playOut(
      tester,
      each: () => expect(
        app.ride.phase,
        isNot(anyOf(RidePhase.rides, RidePhase.arrives)),
      ),
    );
    expect(placeOnTop(app.container.read(routerProvider)), '/codes');
    await app.done(tester);
  });

  testWidgets('reduced motion shows the logo still, then the screen', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final device = _SlowDevice('last_place');
    final app = TestApp(ride: true, device: device)..keepPlace();
    await app.open(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(app.ride.phase, RidePhase.still);
    expect(find.byKey(const Key('ride')), findsOneWidget);
    expect(SchedulerBinding.instance.transientCallbackCount, 0);

    device.gate.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(app.ride.phase, RidePhase.over);
    expect(app.ride.ms, 0);
    await app.done(tester);
  });

  testWidgets('a home that is not ready waits under the landed logo', (
    tester,
  ) async {
    final app = TestApp(ride: true)..keepPlace();
    app.server.gate = Completer();
    await app.open(tester);
    expect(await app.playOut(tester), closeTo(3000, 30));
    expect(find.byKey(const Key('place-pill')), findsOneWidget);
    expect(find.byType(HomeSkeleton), findsOneWidget);
    app.server.gate!.complete();
    await tester.pump();
    await app.done(tester);
  });

  testWidgets('he rides on until the kept place is read, then arrives', (
    tester,
  ) async {
    final device = _SlowDevice('last_place');
    final app = TestApp(ride: true, device: device)..keepPlace();
    await app.open(tester);
    await app.playUntil(tester, () => app.ride.ms > 4000);
    expect(app.ride.phase, RidePhase.rides);

    device.gate.complete();
    final end = await app.playOut(tester);
    expect(end, closeTo(4000 + 1156, 90));
    expect(find.byType(PlacePill), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('maintenance gets the fade, with no landing', (tester) async {
    final app = TestApp(ride: true)
      ..keepPlace()
      ..platform(maintenance: true, maintenanceMessage: 'نعود بعد قليل');
    await app.open(tester);
    await app.playOut(
      tester,
      each: () => expect(app.ride.phase, isNot(RidePhase.arrives)),
    );
    expect(find.text('نعود بعد قليل'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('«أكمل بياناتك» gets the fade, with no landing', (tester) async {
    final app = TestApp(ride: true, signedIn: true);
    app.server.on('/v1/customer/profile', [
      const FakeAnswer(200, {
        'completed': false,
        'phone': '+963944123456',
        'profile': null,
      }),
    ]);
    await app.open(tester);
    await app.playOut(
      tester,
      each: () => expect(app.ride.phase, isNot(RidePhase.arrives)),
    );
    expect(find.text('أكمل بياناتك'), findsWidgets);
    await app.done(tester);
  });

  for (final at in [300, 1200, 2100, 2600]) {
    testWidgets('a touch at $at ms ends it within 200 ms', (tester) async {
      final app = TestApp(ride: true);
      await app.open(tester);
      await app.playUntil(tester, () => app.ride.ms >= at);

      // Where the button that asks for the position will stand.
      await tester.tapAt(
        tester.getCenter(find.byKey(const Key('ask-here'))) -
            Offset(0, app.ride.frame!.drop),
      );
      var took = 0;
      while (app.ride.phase != RidePhase.over && took < 1000) {
        await tester.pump(const Duration(milliseconds: 10));
        took += 10;
      }
      expect(took, lessThanOrEqualTo(200));
      expect(find.text('أين نوصل طلبك؟'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('استخدم موقعي الحالي'), findsOneWidget);
    });
  }

  testWidgets('a touch on the still logo ends it within 200 ms', (
    tester,
  ) async {
    final app = TestApp(ride: true);
    await app.open(tester);
    await app.playUntil(
      tester,
      () => find.byKey(const Key('ask-here')).evaluate().isNotEmpty,
    );
    await tester.pump(const Duration(milliseconds: 20));
    expect(app.ride.phase, RidePhase.still);
    await tester.tapAt(const Offset(200, 400));
    var took = 0;
    while (app.ride.phase != RidePhase.over && took < 1000) {
      await tester.pump(const Duration(milliseconds: 10));
      took += 10;
    }
    expect(took, lessThanOrEqualTo(200));
  });

  testWidgets('a touch before the place is known ends it once it is', (
    tester,
  ) async {
    final device = _SlowDevice('last_place');
    final app = TestApp(ride: true, device: device)..keepPlace();
    await app.open(tester);
    await app.playUntil(tester, () => app.ride.ms > 500);
    await tester.tapAt(const Offset(200, 400));
    await app.playUntil(tester, () => app.ride.ms > 900);
    expect(app.ride.phase, RidePhase.rides);
    device.gate.complete();
    expect(await app.playOut(tester), lessThan(1200));
    await app.done(tester);
  });

  testWidgets('a screen reader hears the home, nothing of the scene', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final app = TestApp(ride: true);
    await app.open(tester);
    await app.playUntil(tester, () => app.ride.ms > 1000);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('ride')),
        matching: find.byWidgetPredicate(
          (widget) => widget is Semantics || widget is Text,
        ),
      ),
      findsNothing,
    );
    await app.playOut(tester);
    expect(find.bySemanticsLabel('أين نوصل طلبك؟'), findsOneWidget);
    handle.dispose();
  });
}
