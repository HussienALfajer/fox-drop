// The captain's map (D.23a; CU §11.3, U59, U60): what is read when, what lies on
// it, and what a finger does on it. Where he is on his way is the matter of
// packages/core_maps/test/ride_test.dart.
import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:customer/src/orders/captain_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'following.dart';

const _map = Key('captain-map');
const _wide = Key('map-wide');
const _back = Key('map-to-captain');
const _old = Key('captain-last-seen');

Matcher _near(GeoPoint point) => isA<GeoPoint>().having(
  (at) => at.metresTo(point),
  'metres away',
  lessThan(1),
);

/// Over 80 m north of the way.
GeoPoint _off(double share) {
  final at = shareOf(way, share).at;
  return GeoPoint(at.latitude + 0.0012, at.longitude);
}

Future<Followed> _open(
  WidgetTester tester, {
  bool still = true,
  double share = 0.3,
  bool line = true,
  String vehicle = 'motorbike',
  Size size = homePhone,
}) async {
  final followed = Followed(tester, still: still, vehicle: vehicle);
  final (:at, :rest) = shareOf(way, share);
  followed.answers(captain: at, line: line ? rest : null);
  await followed.open(size: size);
  await followed.toMap();
  expect(find.byKey(_map), findsOne);
  return followed;
}

void main() {
  test('the distance is said to 50 m, and from 975 m in kilometres', () {
    for (final (metres, said) in [
      (3, 50),
      (49, 50),
      (50, 50),
      (149, 150),
      (150, 150),
      (151, 150),
      (176, 200),
      (974, 950),
      (975, 1000),
      (1249, 1200),
      (2460, 2500),
    ]) {
      expect(spokenMetres(metres.toDouble()), said, reason: '$metres');
    }
  });

  group('what lies on it', () {
    testWidgets('the way before him, and the way he came', (tester) async {
      final followed = await _open(tester);
      final drawing = followed.app.rideMap.drawing;
      expect(drawing.ahead!.first, _near(shareOf(way, 0.3).at));
      expect(drawing.ahead!.last, _near(way.last));
      expect(drawing.dotted, isNull);
      await followed.run(const Duration(seconds: 10));
      followed.position(shareOf(way, 0.4).at);
      await followed.run(const Duration(seconds: 1));
      final after = followed.app.rideMap.drawing;
      expect(after.ahead!.first, _near(shareOf(way, 0.4).at));
      expect(after.behind.first, _near(shareOf(way, 0.3).at));
      expect(after.behind.last, _near(shareOf(way, 0.4).at));
      await followed.done();
    });

    testWidgets('he rides from one position to the next, one behind', (
      tester,
    ) async {
      final followed = await _open(tester, still: false);
      await followed.run(const Duration(seconds: 9));
      followed.position(shareOf(way, 0.4).at);
      await followed.run(const Duration(seconds: 5));
      final half = followed.app.rideMap.drawing.ahead!.first;
      expect(half.metresTo(shareOf(way, 0.3).at), greaterThan(10));
      expect(half.metresTo(shareOf(way, 0.4).at), greaterThan(10));
      await followed.run(const Duration(seconds: 10));
      expect(
        followed.app.rideMap.drawing.ahead!.first,
        _near(shareOf(way, 0.4).at),
      );
      await followed.done();
    });

    testWidgets('without a way, dots from him to the pin and no distance', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final followed = await _open(tester, line: false);
      final drawing = followed.app.rideMap.drawing;
      expect(drawing.ahead, isNull);
      expect(drawing.dotted, [_near(shareOf(way, 0.3).at), way.last]);
      // Nor is one drawn behind him, from place to place across the houses.
      followed
        ..later += const Duration(seconds: 10)
        ..position(shareOf(way, 0.5).at);
      await followed.run(const Duration(seconds: 1));
      expect(followed.app.rideMap.drawing.behind, isEmpty);
      expect(find.bySemanticsLabel('خريطة طريق الكابتن إليك'), findsOne);
      await followed.done();
      handle.dispose();
    });

    testWidgets('before his first position, the pin without him', (
      tester,
    ) async {
      final followed = Followed(tester, still: true)..answers();
      await followed.open(size: homePhone);
      expect(find.byKey(_map), findsOne);
      expect(followed.app.rideMap.drawing.dotted, isNull);
      followed.position(shareOf(way, 0.3).at);
      await followed.run(const Duration(seconds: 1));
      expect(followed.app.rideMap.drawing.dotted, isNotNull);
      await followed.done();
    });

    testWidgets('what is left of his way is said', (tester) async {
      final handle = tester.ensureSemantics();
      final followed = await _open(tester, share: 0.9);
      expect(find.bySemanticsLabel('الكابتن على بُعد 100 م'), findsOne);
      await followed.done();
      handle.dispose();
    });

    testWidgets('names give way to him, the pin and the button', (
      tester,
    ) async {
      final followed = await _open(tester);
      final rooms = followed.app.rideMap.drawing.rooms;
      final frame = MapFrame(
        followed.app.rideMap.camera,
        tester.getSize(find.byKey(_map)),
      );
      final button =
          tester.getCenter(find.byKey(_wide)) -
          tester.getTopLeft(find.byKey(_map));
      bool covered(Offset place) => rooms.any(
        (room) =>
            (frame.place(room.at) - place).distance <= room.side / 2 + 0.5,
      );
      expect(covered(button), isTrue);
      expect(covered(frame.place(way.last) - const Offset(0, 25)), isTrue);
      expect(
        covered(frame.place(shareOf(way, 0.3).at) - const Offset(0, 40)),
        isTrue,
      );
      await followed.done();
    });
  });

  group('an old position (U59)', () {
    testWidgets('is one from two minutes on, by the server\'s clock, and the '
        'next one is not', (tester) async {
      final followed = await _open(tester);
      // The phone's own clock is nobody's matter: this is the server's.
      followed.later = const Duration(seconds: 118);
      await followed.run(const Duration(milliseconds: 500));
      expect(find.byKey(_old), findsNothing);
      await followed.run(const Duration(seconds: 2));
      expect(find.text('آخر موقع قبل 2 د'), findsOne);
      expect(followed.app.rideMap.drawing.ahead, isNull);
      expect(followed.app.rideMap.drawing.dotted, isNotNull);
      followed.later += const Duration(minutes: 2);
      await followed.run(const Duration(seconds: 1));
      expect(find.text('آخر موقع قبل 4 د'), findsOne);
      followed.position(shareOf(way, 0.5).at);
      await followed.run(const Duration(seconds: 1));
      expect(find.byKey(_old), findsNothing);
      expect(followed.app.rideMap.drawing.ahead, isNotNull);
      await followed.done();
    });

    testWidgets('comes with a feed that is down as long', (tester) async {
      final followed = await _open(tester);
      followed.app.transport.send(channel, const RealtimeDown());
      followed.later = const Duration(minutes: 3);
      await followed.run(const Duration(seconds: 1));
      expect(find.text('آخر موقع قبل 3 د'), findsOne);
      await followed.done();
    });

    testWidgets('stands: nothing about him moves', (tester) async {
      final followed = await _open(tester, still: false);
      expect(await followed.moves, isTrue);
      followed.later = const Duration(minutes: 3);
      await followed.run(const Duration(seconds: 1));
      expect(await followed.moves, isFalse);
      await followed.done();
    });
  });

  group('away from the way', () {
    testWidgets('one position asks nothing, two ask once, and the next only '
        'after a minute', (tester) async {
      final followed = await _open(tester);
      expect(followed.reads, 1);
      // It goes on answering the old way, so he stays away from it.
      followed.later += const Duration(seconds: 10);
      followed.position(_off(0.35));
      await followed.run(const Duration(seconds: 1));
      expect(followed.reads, 1);
      for (var i = 0; i < 5; i++) {
        followed.later += const Duration(seconds: 9);
        followed.position(_off(0.4 + i * 0.05));
        await followed.run(const Duration(seconds: 1));
        expect(followed.reads, 2, reason: '$i');
      }
      for (var i = 0; i < 2; i++) {
        followed.later += const Duration(seconds: 19);
        followed.position(_off(0.7 + i * 0.05));
        await followed.run(const Duration(seconds: 1));
      }
      expect(followed.reads, 3);
      await followed.done();
    });

    testWidgets('dots until the new way is read, and a refusal waits', (
      tester,
    ) async {
      final followed = await _open(tester);
      followed.app.server.on(routePath, [const FakeAnswer(503, {})]);
      for (final share in [0.35, 0.4]) {
        followed.later += const Duration(seconds: 10);
        followed.position(_off(share));
        await followed.run(const Duration(seconds: 1));
      }
      expect(followed.reads, 2);
      expect(followed.app.rideMap.drawing.ahead, isNull);
      expect(followed.app.rideMap.drawing.dotted, isNotNull);
      // Not again by itself.
      await followed.run(const Duration(seconds: 40));
      expect(followed.reads, 2);
      final at = _off(0.5);
      followed
        ..answers(captain: at, line: [at, ...shareOf(way, 0.6).rest])
        ..later += const Duration(seconds: 30)
        ..position(at);
      await followed.run(const Duration(seconds: 1));
      expect(followed.reads, 3);
      expect(followed.app.rideMap.drawing.ahead!.first, _near(at));
      await followed.done();
    });
  });

  testWidgets('another captain is not where the one before him was', (
    tester,
  ) async {
    final followed = await _open(tester, share: 0.6);
    followed
      ..answers(captain: way.first, line: way)
      ..app.transport.send(
        channel,
        const RealtimePublication({
          'type': 'order.handed_over',
          'orderId': runningId,
          'version': 6,
        }),
      );
    await followed.run(const Duration(seconds: 1));
    final drawing = followed.app.rideMap.drawing;
    expect(drawing.ahead!.first, _near(way.first));
    // The way of the one before is not his.
    expect(drawing.behind.every((p) => p.metresTo(way.first) < 1), isTrue);
    await followed.done();
  });

  group('under a finger', () {
    testWidgets('closed, a drag scrolls the page and a press opens it', (
      tester,
    ) async {
      final followed = await _open(tester);
      final before = tester.getTopLeft(find.byKey(_map)).dy;
      await tester.drag(find.byKey(_map), const Offset(0, -80));
      await followed.run(const Duration(seconds: 1));
      expect(tester.getTopLeft(find.byKey(_map)).dy, lessThan(before));
      await tester.tapAt(tester.getCenter(find.byKey(_map)));
      await followed.run(const Duration(seconds: 1));
      expect(find.bySemanticsLabel('تصغير الخريطة'), findsOne);
      expect(tester.getSize(find.byKey(_map)).height, greaterThan(600));
      expect(tester.getTopLeft(find.byKey(_map)).dy, closeTo(56, 1));
      await followed.done();
    });

    testWidgets('the phone\'s back closes it first, then the page', (
      tester,
    ) async {
      final followed = await _open(tester);
      await tester.tap(find.byKey(_wide));
      await followed.run(const Duration(seconds: 1));
      final open = tester.getSize(find.byKey(_map)).height;
      await tester.binding.handlePopRoute();
      await followed.run(const Duration(seconds: 1));
      expect(tester.getSize(find.byKey(_map)).height, lessThan(open));
      expect(find.byKey(_map), findsOne);
      await tester.tap(find.byKey(_wide));
      await followed.run(const Duration(seconds: 1));
      expect(tester.getSize(find.byKey(_map)).height, open);
      await followed.done();
    });

    testWidgets('moved by hand it stays there, until the button', (
      tester,
    ) async {
      final followed = await _open(tester);
      final map = followed.app.rideMap;
      await tester.tap(find.byKey(_wide));
      await followed.run(const Duration(seconds: 2));
      expect(find.byKey(_back), findsNothing);
      final finger = await tester.startGesture(
        tester.getCenter(find.byKey(_map)),
      );
      final away = MapCamera(const GeoPoint(36.6, 37.06), map.camera.zoom);
      map.move(away);
      await finger.up();
      await followed.run(const Duration(seconds: 1));
      expect(find.byKey(_back), findsOne);
      followed
        ..later += const Duration(seconds: 10)
        ..position(shareOf(way, 0.45).at);
      await followed.run(const Duration(seconds: 2));
      expect(map.camera, away);
      await tester.tap(find.byKey(_back));
      await followed.run(const Duration(seconds: 1));
      expect(find.byKey(_back), findsNothing);
      final frame = MapFrame(map.camera, tester.getSize(find.byKey(_map)));
      expect(
        (Offset.zero & frame.size).contains(frame.place(shareOf(way, 0.45).at)),
        isTrue,
      );
      await followed.done();
    });
  });

  testWidgets('it stays still under him, then closes in near the door', (
    tester,
  ) async {
    final followed = await _open(tester);
    final map = followed.app.rideMap;
    final first = map.camera;
    followed
      ..later += const Duration(seconds: 10)
      ..position(shareOf(way, 0.33).at);
    await followed.run(const Duration(seconds: 2));
    expect(map.camera, first);
    for (final share in [0.5, 0.7, 0.9]) {
      followed
        ..later += const Duration(seconds: 10)
        ..position(shareOf(way, share).at);
      await followed.run(const Duration(seconds: 2));
      final frame = MapFrame(map.camera, tester.getSize(find.byKey(_map)));
      expect(
        (Offset.zero & frame.size).contains(
          frame.place(shareOf(way, share).at),
        ),
        isTrue,
        reason: '$share',
      );
    }
    expect(map.camera.zoom, greaterThan(first.zoom + 0.28));
    await followed.done();
  });

  testWidgets('day turns to night while it is open', (tester) async {
    final followed = await _open(tester);
    await tester.tap(find.byKey(_wide));
    await followed.run(const Duration(seconds: 1));
    expect(followed.app.rideMap.look, MapLook.day);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await followed.run(const Duration(seconds: 1));
    expect(followed.app.rideMap.look, MapLook.night);
    expect(find.byKey(_map), findsOne);
    await followed.done();
  });

  group('no frame is asked for', () {
    testWidgets('with reduced motion', (tester) async {
      final followed = await _open(tester);
      expect(await followed.moves, isFalse);
      await followed.done();
    });

    testWidgets('under a sheet, scrolled away and in the background', (
      tester,
    ) async {
      // Short, so that the page can leave the map behind.
      final followed = await _open(
        tester,
        still: false,
        size: const Size(390, 420),
      );
      expect(await followed.moves, isTrue);

      await tester.tap(find.byKey(const Key('order-help')));
      await followed.run(const Duration(seconds: 1));
      expect(await followed.moves, isFalse, reason: 'a sheet');
      await tester.binding.handlePopRoute();
      await followed.run(const Duration(seconds: 1));
      expect(await followed.moves, isTrue, reason: 'back');

      final page = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final there = page.pixels;
      page.jumpTo(there + 400);
      await followed.run(const Duration(seconds: 1));
      expect(await followed.moves, isFalse, reason: 'scrolled away');
      page.jumpTo(there);
      await followed.run(const Duration(seconds: 1));
      expect(await followed.moves, isTrue, reason: 'scrolled back');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(const Duration(milliseconds: 300));
      expect(await followed.moves, isFalse, reason: 'the background');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await followed.run(const Duration(seconds: 1));
      expect(await followed.moves, isTrue, reason: 'in front again');
      await followed.done();
    });
  });

  testWidgets('a captain without a motorbike has his map too', (tester) async {
    final followed = await _open(tester, vehicle: 'car');
    expect(followed.app.rideMap.drawing.ahead, isNotNull);
    expect(tester.takeException(), isNull);
    await followed.done();
  });
}
