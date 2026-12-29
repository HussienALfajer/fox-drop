import 'package:core_ui/core_ui.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/opening_ride/ride.dart';
import 'package:customer/src/opening_ride/ride_scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'pictures.dart';
import 'support.dart';

/// Where everything of the opening scene stands: the logo's first and last
/// frame, the town that becomes the home's, and one fox at a time.

const _phones = {
  'a usual phone': Size(390, 844),
  'a short phone': Size(360, 640),
  'a wide one': Size(600, 960),
};

/// The edge of the page the town stands behind.
double _skyBottom(WidgetTester tester) => tester
    .getRect(
      find.byWidgetPredicate(
        (widget) => widget is RideSpot && widget.at == RideSpots.sky,
      ),
    )
    .bottom;

void main() {
  /// Plays the scene, with [each] after every frame of it.
  Future<TestApp> play(
    WidgetTester tester, {
    required bool placed,
    Size size = const Size(390, 844),
    bool night = false,
    TextScaler? textScaler,
    required void Function(Ride ride) each,
  }) async {
    tester.platformDispatcher.platformBrightnessTestValue = night
        ? Brightness.dark
        : Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final app = TestApp(ride: true);
    if (placed) app.keepPlace();
    await app.pump(tester, size: size, settle: false, textScaler: textScaler);
    final ride = app.container.read(openingRideProvider);
    for (var frame = 0; frame < 600 && ride.phase != RidePhase.over; frame++) {
      each(ride);
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(ride.phase, RidePhase.over);
    return app;
  }

  void near(Rect one, Rect other) {
    expect(one.center.dx, moreOrLessEquals(other.center.dx, epsilon: 0.1));
    expect(one.center.dy, moreOrLessEquals(other.center.dy, epsilon: 0.1));
    expect(one.width, moreOrLessEquals(other.width, epsilon: 0.1));
    expect(one.height, moreOrLessEquals(other.height, epsilon: 0.1));
  }

  testWidgets('the first frame is the launch screen', (tester) async {
    for (final size in _phones.values) {
      RideMark? first;
      final app = await play(
        tester,
        placed: true,
        size: size,
        each: (ride) => first ??= ride.frame?.mark,
      );
      // In dp, as in `drawable/launch_mark.xml` and `LaunchImage`.
      expect(first!.rect.width, moreOrLessEquals(113.6));
      expect(first!.rect.center, size.center(Offset.zero));
      expect(first!.inner, FoxColors.day.canvas);
      await app.done(tester);
    }
  });

  for (final MapEntry(key: name, value: size) in _phones.entries) {
    for (final night in [false, true]) {
      for (final large in [false, true]) {
        testWidgets('the logo becomes the mark of the place on $name'
            '${night ? ', by night' : ''}${large ? ', with large text' : ''}', (
          tester,
        ) async {
          RideFrame? last;
          Color? sky;
          final app = await play(
            tester,
            placed: true,
            size: size,
            night: night,
            textScaler: large ? const TextScaler.linear(1.3) : null,
            each: (ride) {
              if (ride.phase != RidePhase.arrives) return;
              last = ride.frame;
              sky = ride.frame!.sky;
            },
          );
          final colors = night ? FoxColors.night : FoxColors.day;
          final mark = find.descendant(
            of: find.byKey(const Key('place-pill')),
            matching: find.byType(FoxMark),
          );
          near(last!.mark.rect, tester.getRect(mark));
          expect(last!.mark.body, night ? colors.pick : colors.action);
          expect(last!.mark.inner, colors.surface);
          expect(last!.mark.strength, 1);
          // The home is in its own place, under its own sky.
          expect(last!.drop, 0);
          expect(sky, colors.tintSky);
          await app.done(tester);
        });

        testWidgets('it lands on the pin of the phone he holds on $name'
            '${night ? ', by night' : ''}${large ? ', with large text' : ''}', (
          tester,
        ) async {
          RideMark? landed;
          await play(
            tester,
            placed: false,
            size: size,
            night: night,
            textScaler: large ? const TextScaler.linear(1.3) : null,
            each: (ride) {
              if (ride.phase == RidePhase.arrives &&
                  ride.frame!.mark.strength == 1) {
                landed = ride.frame!.mark;
              }
            },
          );
          final fox = tester.getRect(find.byType(Fox));
          final pin = RidePin.placeIn(fox.size).shift(fox.topLeft);
          expect(
            (landed!.rect.center - pin.center).distance,
            lessThan(1),
            reason: '${landed!.rect} on $pin',
          );
          expect(landed!.rect.width, greaterThanOrEqualTo(24));
        });
      }
    }
  }

  for (final placed in [true, false]) {
    for (final MapEntry(key: name, value: size) in _phones.entries) {
      testWidgets(
        'never two foxes on $name, ${placed ? 'with' : 'without'} a place',
        (tester) async {
          final screen = Offset.zero & size;
          var both = 0;
          var rode = false;
          var came = false;
          final app = await play(
            tester,
            placed: placed,
            size: size,
            each: (ride) {
              final rider = ride.frame?.rider?.overlaps(screen) ?? false;
              final own = ride.frame?.figure != null;
              rode |= rider;
              came |= own;
              if (rider && own) both++;
            },
          );
          expect((rode, came, both), (true, true, 0));
          await app.done(tester);
        },
      );
    }
  }

  for (final placed in [true, false]) {
    final name = placed ? 'place' : 'pin';
    testWidgets('film: $name', (tester) async {
      final app = TestApp(ride: true);
      if (placed) app.keepPlace();
      await film(
        tester,
        name,
        (_) => app.pump(tester, size: const Size(390, 844), settle: false),
        lasts: const Duration(milliseconds: 3600),
        every: 3,
      );
      await app.done(tester);
    });
  }

  testWidgets('the town he rides through is in the home’s own place', (
    tester,
  ) async {
    RideFrame? last;
    final app = await play(
      tester,
      placed: true,
      each: (ride) {
        if (ride.phase == RidePhase.arrives) last = ride.frame;
      },
    );
    final town = last!.towns.single;
    expect(town.scale, 1);
    expect(town.shift % 780, moreOrLessEquals(0, epsilon: 0.01));
    expect(last!.road, _skyBottom(tester) + 6);
    await app.done(tester);
  });
}
