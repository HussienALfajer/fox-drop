// The fox who rides as the captain (D.23a; .claude/state/order/README.md, «The
// captain is the fox on his scooter»): which of his drawings is seen, how he
// leans and how large he is.
import 'dart:io';

import 'package:customer/src/orders/rider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('his drawing', () {
    test('is one of sixteen, nine and their mirrors', () {
      const names = [
        'n', 'nnw', 'nw', 'wnw', 'w', 'wsw', 'sw', 'ssw', //
        's', 'ssw', 'sw', 'wsw', 'w', 'wnw', 'nw', 'nnw',
      ];
      for (var i = 0; i < 16; i++) {
        // Against the clock from the north: the drawings look to the left.
        final face = RiderFace.of((360 - i * 22.5) % 360);
        expect(face.name, names[i], reason: '$i');
        expect(face.mirrored, i > 8, reason: '$i');
      }
    });

    test('each of the nine is in the app', () {
      for (final name in RiderFace.names) {
        expect(File('assets/fox/ride-$name.svg').existsSync(), isTrue);
      }
    });

    test('straight up or down keeps the hand he had', () {
      final right = RiderFace.of(22.5);
      expect(right.mirrored, isTrue);
      expect(right.next(0).name, 'n');
      expect(right.next(0).mirrored, isTrue);
      final left = RiderFace.of(337.5);
      expect(left.next(0).mirrored, isFalse);
      expect(RiderFace.of(157.5).next(180).mirrored, isTrue);
      expect(RiderFace.of(202.5).next(180).mirrored, isFalse);
    });

    test('stays until the direction is 14 degrees away from it', () {
      final west = RiderFace.of(270);
      expect(west.name, 'w');
      for (final heading in [270.0, 283.9, 256.1]) {
        expect(west.next(heading).name, 'w', reason: '$heading');
      }
      expect(west.next(284).name, 'wnw');
      expect(west.next(256).name, 'wsw');
      // Through the north as well, where the degrees begin again.
      final north = RiderFace.of(0);
      expect(north.next(13.9).name, 'n');
      expect(north.next(346.1).name, 'n');
      expect(north.next(14).name, 'nnw');
      expect(north.next(14).mirrored, isTrue);
      expect(north.next(346).mirrored, isFalse);
    });

    test('does not change to and fro over a direction that shakes', () {
      for (var middle = 0.0; middle < 360; middle += 3) {
        var face = RiderFace.of(middle);
        final first = face;
        for (var i = 0; i < 20; i++) {
          face = face.next((middle + (i.isEven ? 2 : -2)) % 360);
        }
        expect(face, first, reason: '$middle');
      }
    });

    test('a turn round passes no drawing of the other hand', () {
      var face = RiderFace.of(300);
      for (var heading = 300.0; heading > 200; heading -= 2) {
        face = face.next(heading);
        expect(face.mirrored, isFalse, reason: '$heading');
      }
    });
  });

  test('he leans into a corner, by nine degrees at the most', () {
    // To the north and turning right: over to the right.
    expect(leanOf(heading: 0, bend: 60), closeTo(9, 0.001));
    expect(leanOf(heading: 0, bend: 500), closeTo(9, 0.001));
    expect(leanOf(heading: 0, bend: -30), closeTo(-4.5, 0.001));
    // Towards the customer his right is the screen's left.
    expect(leanOf(heading: 180, bend: 60), closeTo(-9, 0.001));
    // Seen from the side a corner does not tip him.
    expect(leanOf(heading: 90, bend: 60), closeTo(0, 0.001));
    expect(leanOf(heading: 270, bend: 0), closeTo(0, 0.001));
  });

  test('near the door he is smaller, down to 74%', () {
    expect(sizeNear(500), 1);
    expect(sizeNear(100), 1);
    expect(sizeNear(90), closeTo(0.9, 0.001));
    expect(sizeNear(74), closeTo(0.74, 0.001));
    expect(sizeNear(0), 0.74);
  });

  test('what rises behind him goes back the way he came', () {
    for (final (heading, x, y) in [
      (0.0, 0, 1),
      (90.0, -1, 0),
      (180.0, 0, -1),
      (270.0, 1, 0),
    ]) {
      final back = backOf(heading);
      expect(back.dx, closeTo(x, 0.001), reason: '$heading');
      expect(back.dy, closeTo(y, 0.001), reason: '$heading');
      expect(back.distance, closeTo(1, 0.001));
    }
  });

  test('his movement begins again where it ends', () {
    for (final each in [RiderBeat.puff, RiderBeat.bump, RiderBeat.ring]) {
      final times = RiderBeat.length.inMilliseconds / each.inMilliseconds;
      expect(times, times.roundToDouble());
    }
  });
}
