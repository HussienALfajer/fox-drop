// An order whose captain is followed on the real streets of Azaz: the tests of
// his map, and its pictures.
import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart' show GeoPoint;
import 'package:core_realtime/core_realtime.dart';
import 'package:core_time/core_time.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'support.dart';

/// From the restaurant to the customer's door.
const way = [
  GeoPoint(36.58365, 37.050054),
  GeoPoint(36.584227, 37.049957),
  GeoPoint(36.584807, 37.049872),
  GeoPoint(36.584799, 37.049149),
  GeoPoint(36.584793, 37.048468),
  GeoPoint(36.584785, 37.047793),
  GeoPoint(36.584851, 37.047135),
  GeoPoint(36.584875, 37.046835),
  GeoPoint(36.584991, 37.045984),
  GeoPoint(36.585232, 37.04356),
  GeoPoint(36.585922, 37.043718),
];

/// Another one, with many corners.
const tour = [
  GeoPoint(36.58365, 37.050054),
  GeoPoint(36.584227, 37.049957),
  GeoPoint(36.584807, 37.049872),
  GeoPoint(36.584808, 37.049983),
  GeoPoint(36.585362, 37.04992),
  GeoPoint(36.586071, 37.049812),
  GeoPoint(36.586039, 37.049693),
  GeoPoint(36.586, 37.049501),
  GeoPoint(36.585859, 37.049088),
  GeoPoint(36.585709, 37.049079),
  GeoPoint(36.585659, 37.049012),
  GeoPoint(36.585618, 37.048865),
  GeoPoint(36.585586, 37.048656),
  GeoPoint(36.585493, 37.048656),
  GeoPoint(36.584793, 37.048468),
  GeoPoint(36.584785, 37.047793),
  GeoPoint(36.584173, 37.047899),
  GeoPoint(36.584078, 37.047923),
  GeoPoint(36.583988, 37.047153),
  GeoPoint(36.583941, 37.046518),
  GeoPoint(36.583842, 37.04637),
  GeoPoint(36.584037, 37.046107),
  GeoPoint(36.584238, 37.04588),
  GeoPoint(36.584033, 37.045458),
  GeoPoint(36.584005, 37.043461),
  GeoPoint(36.584709, 37.043479),
  GeoPoint(36.585232, 37.04356),
  GeoPoint(36.585922, 37.043718),
];

/// The point at a share of [line], and what is left of it from there.
({GeoPoint at, List<GeoPoint> rest}) shareOf(
  List<GeoPoint> line,
  double share,
) {
  final legs = [
    for (var i = 1; i < line.length; i++) line[i - 1].metresTo(line[i]),
  ];
  var left = legs.reduce((a, b) => a + b) * share;
  for (final (i, leg) in legs.indexed) {
    if (left <= leg) {
      final [a, b] = [line[i], line[i + 1]];
      final at = GeoPoint(
        a.latitude + (b.latitude - a.latitude) * left / leg,
        a.longitude + (b.longitude - a.longitude) * left / leg,
      );
      return (at: at, rest: [at, ...line.skip(i + 1)]);
    }
    left -= leg;
  }
  return (at: line.last, rest: [line.last]);
}

const orderPath = '/v1/customer/orders/$runningId';
const routePath = '$orderPath/route';
const channel = 'order:$runningId';

/// The captain on his way, and the server's clock, which goes with the test's.
class Followed {
  Followed(this.tester, {bool still = false, this.vehicle = 'motorbike'}) {
    if (still) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
    }
  }

  final WidgetTester tester;
  final String vehicle;
  late final _from = tester.binding.clock.now();
  late final app = TestApp(
    signedIn: true,
    overrides: [
      serverClockProvider.overrideWithValue(ServerClock(deviceNow: () => now)),
    ],
  );

  /// How far the server's clock was set forward.
  Duration later = Duration.zero;

  DateTime get now => DateTime.utc(
    2026,
    11,
    7,
    12,
    30,
  ).add(tester.binding.clock.now().difference(_from) + later);

  static Map<String, Object?> _json(GeoPoint p) => {
    'latitude': p.latitude,
    'longitude': p.longitude,
  };

  /// What the route answers from now on.
  void answers({GeoPoint? captain, List<GeoPoint>? line, DateTime? at}) =>
      app.server.on(routePath, [
        FakeAnswer(200, {
          'captain': captain == null
              ? null
              : {
                  ..._json(captain),
                  'recordedAt': (at ?? now).toIso8601String(),
                },
          'destination': _json(way.last),
          'restaurant': _json(way.first),
          'route': {
            'metres': 400,
            'seconds': 80,
            'method': line == null ? 'straight_x1.3' : 'road',
            'line': line?.map(_json).toList(),
          },
        }),
      ]);

  Future<void> open({Size? size}) async {
    app.server
      ..on(orderPath, [
        FakeAnswer(200, {
          'order': orderJson(
            status: 'picked_up',
            version: 6,
            promisedAt: '2026-11-07T12:45:00.000Z',
            captain: {
              'firstName': 'محمود',
              'vehicle': vehicle,
              'atRestaurant': false,
              'canCall': true,
            },
          ),
        }),
      ])
      ..on('/v1/customer/orders/active', [
        const FakeAnswer(200, {'orders': <Object>[]}),
      ]);
    await (size == null ? app.pump(tester) : app.pump(tester, size: size));
    app.container.read(routerProvider).go('/orders/$runningId');
    await run(const Duration(seconds: 1));
  }

  /// Scrolls until all of the map is seen; it is not built before.
  Future<void> toMap() async {
    final button = find.byKey(const Key('map-wide'));
    while (button.hitTestable().evaluate().isEmpty) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -60));
      await run(const Duration(milliseconds: 500));
    }
  }

  /// What never ends is not waited for.
  Future<void> run(Duration time) async {
    const step = Duration(milliseconds: 50);
    for (var at = Duration.zero; at < time; at += step) {
      await tester.pump(step);
    }
  }

  void position(GeoPoint at, {DateTime? recorded}) => app.transport.send(
    channel,
    RealtimePublication({
      'type': 'captain.position',
      'schema': 1,
      'orderId': runningId,
      ..._json(at),
      'recordedAt': (recorded ?? now).toIso8601String(),
    }),
  );

  int get reads => app.server.to(routePath).length;

  /// Whether anything on the screen asks for frames.
  Future<bool> get moves async {
    var frames = 0;
    for (var i = 0; i < 20; i++) {
      await tester.binding.delayed(const Duration(milliseconds: 20));
      if (!tester.binding.hasScheduledFrame) continue;
      frames++;
      await tester.pump();
    }
    return frames > 2;
  }

  Future<void> done() => app.done(tester);
}
