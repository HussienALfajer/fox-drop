import 'dart:math';

import 'package:core_maps/core_maps.dart';
import 'package:flutter_test/flutter_test.dart';

/// Metres east and north of a point in Azaz.
GeoPoint at(num east, num north) => GeoPoint(
  36.5862 + north / _latitude,
  37.0445 + east / (_latitude * cos(36.5862 * pi / 180)),
);
const _latitude = 6371000 * pi / 180;

final _start = DateTime.utc(2026, 12, 30, 12);
DateTime second(num seconds) =>
    _start.add(Duration(milliseconds: (seconds * 1000).round()));

/// North for 300 m, then east for 400 m.
final corner = [at(0, 0), at(0, 300), at(400, 300)];

Ride ride(List<GeoPoint>? way, {GeoPoint? to}) =>
    Ride(destination: to ?? way!.last)..follow(way);

/// Positions ten seconds apart, each received as it is recorded.
void positions(Ride ride, List<GeoPoint> points, {num from = 0}) {
  for (final (i, point) in points.indexed) {
    ride.received(point, second(from + i * 10), now: second(from + i * 10));
  }
}

/// How far [point] is from [other], within [metres].
Matcher near(GeoPoint other, [double metres = 1]) => predicate<GeoPoint>(
  (point) => point.metresTo(other) <= metres,
  'within $metres m of $other',
);

double lengthOf(List<GeoPoint> line) => [
  for (var i = 1; i < line.length; i++) line[i - 1].metresTo(line[i]),
].fold(0, (sum, each) => sum + each);

/// How far [point] is from [line].
double off(List<GeoPoint> line, GeoPoint point) {
  var least = double.infinity;
  for (var i = 1; i < line.length; i++) {
    for (var k = 0; k <= 200; k++) {
      final q = k / 200;
      final on = GeoPoint(
        line[i - 1].latitude + (line[i].latitude - line[i - 1].latitude) * q,
        line[i - 1].longitude + (line[i].longitude - line[i - 1].longitude) * q,
      );
      least = min(least, on.metresTo(point));
    }
  }
  return least;
}

void main() {
  group('between two positions (U60)', () {
    test('there is nothing to see before the first one', () {
      expect(ride(corner).sight(second(0)), isNull);
    });

    test('he stands at the first one', () {
      final his = ride(corner);
      positions(his, [at(0, 0)]);
      final sight = his.sight(second(9))!;
      expect(sight.point, near(at(0, 0)));
      expect(sight.speed, 0);
    });

    test('he rides to the second one for as long as the captain did', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(0, 100)]);
      expect(his.sight(second(10))!.point, near(at(0, 0)));
      final half = his.sight(second(15))!;
      expect(half.point, near(at(0, 50), 2));
      expect(half.speed, closeTo(10, 1));
      expect(his.sight(second(20))!.point, near(at(0, 100)));
    });

    test('he waits there for the next one, and never goes on alone', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(0, 100)]);
      final waits = his.sight(second(60))!;
      expect(waits.point, near(at(0, 100)));
      expect(waits.speed, 0);
    });

    test('a position that is late begins where he stands', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(0, 100)]);
      his.received(at(0, 200), second(20), now: second(24));
      expect(his.sight(second(24))!.point, near(at(0, 100)));
      expect(his.sight(second(29))!.point, near(at(0, 150), 2));
    });

    test('one that is early begins where he is, without a jump', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(0, 100)]);
      final before = his.sight(second(17))!.point;
      his.received(at(0, 200), second(20), now: second(17));
      expect(his.sight(second(17))!.point, near(before));
      expect(his.sight(second(27))!.point, near(at(0, 200)));
    });

    test('an older one than the last changes nothing', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(0, 100)]);
      his.received(at(0, 30), second(5), now: second(12));
      his.received(at(0, 30), second(10), now: second(12));
      expect(his.sight(second(20))!.point, near(at(0, 100)));
    });

    test('a gap over 30 s is not ridden through', () {
      final his = ride(corner);
      positions(his, [at(0, 0)]);
      his.received(at(0, 250), second(31), now: second(31));
      expect(his.sight(second(31))!.point, near(at(0, 250)));
      final other = ride(corner);
      positions(other, [at(0, 0)]);
      other.received(at(0, 250), second(30), now: second(30));
      expect(other.sight(second(30))!.point, near(at(0, 0)));
    });
  });

  group('on the way', () {
    test('a position beside the street is on it', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(30, 100)]);
      expect(his.sight(second(20))!.point, near(at(0, 100)));
    });

    test('over 40 m from it he stands where the position says', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(-60, 100)]);
      expect(his.sight(second(20))!.point, near(at(-60, 100)));
      expect(his.sight(second(20))!.heading, closeTo(329, 1));
    });

    test('he rides around the corner, not across it', () {
      final his = ride(corner);
      positions(his, [at(0, 250), at(50, 300)]);
      for (var s = 10.0; s <= 20; s += 0.25) {
        expect(off(corner, his.sight(second(s))!.point), lessThan(1));
      }
      expect(his.sight(second(20))!.point, near(at(50, 300)));
    });

    test('he is slower in the corner than before it', () {
      final his = ride(corner);
      positions(his, [at(0, 200), at(100, 300)]);
      double pace(double s) => his
          .sight(second(s))!
          .point
          .metresTo(his.sight(second(s + 0.1))!.point);
      expect(pace(14.95), lessThan(pace(11) * 0.8));
    });

    test('a shaking position does not take him back', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(0, 100), at(5, 70)]);
      expect(his.sight(second(30))!.point, near(at(0, 100)));
    });

    test('a captain who really turns back is where he is', () {
      final his = ride(corner);
      positions(his, [at(0, 150), at(0, 250), at(0, 150)]);
      expect(his.sight(second(30))!.point, near(at(0, 150)));
      expect(his.sight(second(30))!.heading, closeTo(180, 1));
    });

    test('at a red light he stands and keeps his direction', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(0, 100), at(6, 104), at(-5, 109)]);
      final stands = his.sight(second(35))!;
      expect(stands.point, near(at(0, 100)));
      expect(stands.speed, 0);
      expect(stands.heading, closeTo(0, 1));
    });

    test('a slow captain still comes: small steps add up', () {
      final his = ride(corner);
      positions(his, [for (var i = 0; i <= 10; i++) at(0, i * 10)]);
      expect(his.sight(second(110))!.point, near(at(0, 100), 12));
    });

    test('a way that crosses itself is ridden in its order', () {
      final loop = [
        at(0, 0),
        at(0, 200),
        at(150, 200),
        at(150, 100),
        at(-200, 100),
      ];
      final his = ride(loop);
      // At the crossing for the first time.
      positions(his, [at(0, 20), at(0, 100)]);
      expect(his.sight(second(20))!.left, closeTo(lengthOf(loop) - 100, 2));
      positions(his, [at(0, 190), at(90, 200), at(150, 150)], from: 20);
      positions(his, [at(60, 100), at(0, 100)], from: 50);
      expect(his.sight(second(70))!.left, closeTo(200, 2));
    });

    test('a U-turn turns him around', () {
      final back = [at(0, 0), at(0, 200), at(12, 200), at(12, 0)];
      final his = ride(back);
      positions(his, [at(0, 100), at(0, 180), at(12, 120)]);
      expect(his.sight(second(12))!.heading, closeTo(0, 1));
      expect(his.sight(second(30))!.heading, closeTo(180, 1));
      expect(his.sight(second(30))!.left, closeTo(120, 2));
    });

    test('the last metres end at the door', () {
      final his = ride(corner);
      positions(his, [at(300, 300), at(395, 302), at(430, 300)]);
      final there = his.sight(second(40))!;
      expect(there.left, lessThan(12));
      expect(there.point, near(corner.last, 12));
      expect(there.heading, closeTo(90, 1));
    });

    test('a corner is a curve to his eyes', () {
      final his = ride(corner);
      positions(his, [at(0, 200), at(100, 300)]);
      final headings = [
        for (var s = 10.0; s <= 20; s += 0.1) his.sight(second(s))!.heading,
      ];
      for (var i = 1; i < headings.length; i++) {
        expect(headings[i], greaterThanOrEqualTo(headings[i - 1] - 0.5));
        expect(headings[i] - headings[i - 1], lessThan(25));
      }
      expect(headings.first, closeTo(0, 1));
      expect(headings.last, closeTo(90, 1));
      final bends = [
        for (var s = 10.0; s <= 20; s += 0.1) his.sight(second(s))!.bend,
      ];
      // To the right is over zero.
      expect(bends.reduce(max), greaterThan(30));
      expect(bends.reduce(min), greaterThan(-1));
    });
  });

  group('what is left and what is behind', () {
    test('the way before him, and the way he came', () {
      final his = ride(corner);
      positions(his, [at(0, 50), at(0, 150)]);
      final sight = his.sight(second(15))!;
      expect(sight.left, closeTo(600, 3));
      expect(lengthOf(sight.ahead!), closeTo(600, 3));
      expect(sight.ahead!.first, near(sight.point));
      expect(sight.ahead!.last, near(corner.last));
      // From where the customer began to follow.
      expect(sight.behind.first, near(at(0, 50)));
      expect(sight.behind.last, near(sight.point));
      expect(lengthOf(sight.behind), closeTo(50, 3));
    });

    test('without a line there is no distance', () {
      final his = ride(null, to: at(0, 500));
      positions(his, [at(0, 0), at(0, 100)]);
      final sight = his.sight(second(15))!;
      expect(sight.left, isNull);
      expect(sight.ahead, isNull);
      expect(sight.point, near(at(0, 50), 2));
      expect(sight.heading, closeTo(0, 1));
    });

    test('before he moved he looks along the way, else to the door', () {
      final his = ride(corner);
      positions(his, [at(0, 100)]);
      expect(his.sight(second(0))!.heading, closeTo(0, 1));
      final other = ride(null, to: at(100, 0));
      positions(other, [at(0, 0)]);
      expect(other.sight(second(0))!.heading, closeTo(90, 1));
    });

    test('the way read again while he rides does not move him', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(0, 100)]);
      final before = his.sight(second(15))!;
      // From the newest position on, by another street.
      his.follow([at(0, 100), at(200, 100), at(200, 300), at(400, 300)]);
      final after = his.sight(second(15))!;
      expect(after.point, near(before.point));
      expect(after.left, closeTo(50 + 600, 3));
      expect(after.ahead!.first, near(after.point));
      expect(lengthOf(after.behind), closeTo(lengthOf(before.behind), 1));
      expect(his.sight(second(20))!.point, near(at(0, 100)));
    });
  });

  group('an old position (U59)', () {
    test('is told as old from two minutes on', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(0, 100)]);
      expect(his.sight(second(129))!.old, isFalse);
      final old = his.sight(second(130))!;
      expect(old.old, isTrue);
      expect(old.age, const Duration(minutes: 2));
      expect(old.speed, 0);
      expect(old.left, isNull);
      expect(old.ahead, isNull);
    });

    test('one that stands still is not old', () {
      final his = ride(corner);
      positions(his, [for (var i = 0; i < 30; i++) at(0, i % 3)]);
      expect(his.sight(second(300))!.old, isFalse);
    });

    test('the next one brings him back, at its place', () {
      final his = ride(corner);
      positions(his, [at(0, 0)]);
      his.received(at(100, 300), second(200), now: second(201));
      final back = his.sight(second(201))!;
      expect(back.old, isFalse);
      expect(back.point, near(at(100, 300)));
      expect(back.left, closeTo(300, 2));
    });

    test('an old one that comes late is old at once', () {
      final his = ride(corner);
      his.received(at(0, 0), second(0), now: second(500));
      expect(his.sight(second(500))!.old, isTrue);
    });
  });

  group('away from the way', () {
    test('one position over 80 m from it asks for nothing', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(-90, 60)]);
      expect(his.away, isFalse);
      expect(his.sight(second(20))!.ahead, isNotNull);
    });

    test('two in a row do, and there is no way to show', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(-90, 60), at(-150, 60)]);
      expect(his.away, isTrue);
      final sight = his.sight(second(30))!;
      expect(sight.ahead, isNull);
      expect(sight.left, isNull);
    });

    test('one between them begins the count again', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(-90, 60), at(-20, 80), at(-90, 100)]);
      expect(his.away, isFalse);
    });

    test('a new way ends it', () {
      final his = ride(corner);
      positions(his, [at(0, 0), at(-90, 60), at(-150, 60)]);
      his.follow([at(-150, 60), at(-150, 300), at(400, 300)]);
      expect(his.away, isFalse);
      expect(his.sight(second(30))!.left, closeTo(790, 3));
    });

    test('along a street beside it there is no way back to it', () {
      final way = [at(0, 0), at(0, 1000)];
      final his = ride(way);
      positions(his, [at(0, 0), at(0, 90), at(60, 190)]);
      // One may be an error of the phone.
      expect(his.sight(second(30))!.ahead, isNotNull);
      positions(his, [at(60, 290)], from: 30);
      final sight = his.sight(second(40))!;
      expect(sight.ahead, isNull);
      expect(sight.left, isNull);
      expect(his.away, isFalse);
      // The street is his way by now: it is read again from there.
      positions(his, [at(60, 390)], from: 40);
      expect(his.away, isTrue);
      his.follow([at(60, 390), at(60, 1000), at(0, 1000)]);
      expect(his.away, isFalse);
      expect(his.sight(second(50))!.left, closeTo(670, 3));
      // Back on the first one, it goes on.
      final other = ride(way);
      positions(other, [at(0, 0), at(60, 100), at(60, 200), at(0, 300)]);
      expect(other.sight(second(40))!.left, closeTo(700, 3));
    });

    test('one who turns off it and waits there is beside it', () {
      final his = ride([at(0, 0), at(0, 1000)]);
      positions(his, [at(0, 0), at(0, 50), at(60, 100), at(62, 101)]);
      expect(his.sight(second(40))!.ahead, isNull);
      expect(his.away, isFalse);
      positions(his, [at(61, 99)], from: 40);
      expect(his.away, isTrue);
      // The new way begins at the street's edge: it stays while he waits.
      his.follow([at(0, 100), at(0, 1000)]);
      positions(his, [at(60, 101), at(61, 100), at(60, 99)], from: 50);
      expect(his.away, isFalse);
      expect(his.sight(second(80))!.ahead, isNotNull);
    });

    test('a way that does not begin where he is is not trusted', () {
      final his = ride(corner);
      positions(his, [at(60, 0), at(60, 100)]);
      his.follow(corner);
      positions(his, [at(60, 200)], from: 20);
      expect(his.sight(second(30))!.ahead, isNull);
    });

    test('without a line he is never away from one', () {
      final his = ride(null, to: at(0, 500));
      positions(his, [at(0, 0), at(300, 0), at(600, 0)]);
      expect(his.away, isFalse);
    });
  });

  test('on any way, with any positions, he keeps his word', () {
    for (var seed = 0; seed < 300; seed++) {
      final random = Random(seed);
      final way = [at(0, 0)];
      var (east, north) = (0.0, 0.0);
      for (var i = 0; i < 3 + random.nextInt(8); i++) {
        final far = 30 + random.nextDouble() * 250;
        final to = random.nextInt(8) * pi / 4;
        east += far * sin(to);
        north += far * cos(to);
        way.add(at(east, north));
      }
      final his = ride(way);
      final total = lengthOf(way);
      var along = 0.0;
      var least = total;
      for (var k = 0; k < 25; k++) {
        // A captain on the way, at up to 60 km/h, whose phone is up to 25 m off.
        along = min(total, along + random.nextDouble() * 160);
        var rest = along;
        var i = 1;
        while (i < way.length - 1 && rest > way[i - 1].metresTo(way[i])) {
          rest -= way[i - 1].metresTo(way[i]);
          i++;
        }
        final q = min(1.0, rest / way[i - 1].metresTo(way[i]));
        final real = GeoPoint(
          way[i - 1].latitude + (way[i].latitude - way[i - 1].latitude) * q,
          way[i - 1].longitude + (way[i].longitude - way[i - 1].longitude) * q,
        );
        final shake = at(
          random.nextDouble() * 34 - 17,
          random.nextDouble() * 34 - 17,
        );
        final said = GeoPoint(
          real.latitude + shake.latitude - at(0, 0).latitude,
          real.longitude + shake.longitude - at(0, 0).longitude,
        );
        final late = random.nextDouble() * 3;
        final before = his.sight(second(k * 10 + late))?.point;
        his.received(said, second(k * 10), now: second(k * 10 + late));
        final then = his.sight(second(k * 10 + late))!;
        final why = 'way $seed, position $k';
        // Receiving a position never moves him by itself.
        if (before != null) expect(then.point, near(before), reason: why);
        for (var s = late; s < 10; s += 0.5) {
          final sight = his.sight(second(k * 10 + s))!;
          expect(off(way, sight.point), lessThan(3), reason: why);
          expect(sight.left!, lessThanOrEqualTo(least + 0.01), reason: why);
          expect(sight.heading, inInclusiveRange(0, 360), reason: why);
          least = sight.left!;
        }
      }
    }
  });
}
