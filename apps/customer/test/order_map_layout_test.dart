// The captain's map (D.23a, CU §11.3) on a phone as most have and on a small
// one, at 100% and at Android's 130%: nothing overflows, and its buttons can be
// pressed. The map itself is a picture of the real style (`ride_map_picture.dart`).
import 'package:core_maps/core_maps.dart' show GeoPoint, MapCamera;
import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'following.dart';
import 'pictures.dart';

const _small = Size(360, 640);

typedef _State = ({
  String name,
  List<GeoPoint> line,
  double share,
  bool known,
  bool wide,
  bool away,
  bool old,
  String vehicle,
});

_State _state(
  String name, {
  List<GeoPoint> line = way,
  double share = 0.45,
  bool known = true,
  bool wide = false,
  bool away = false,
  bool old = false,
  String vehicle = 'motorbike',
}) => (
  name: name,
  line: line,
  share: share,
  known: known,
  wide: wide,
  away: away,
  old: old,
  vehicle: vehicle,
);

final _states = [
  _state('picked', share: 0.12),
  _state('half'),
  _state('near', share: 0.86),
  _state('tour', line: tour, share: 0.3),
  _state('wide', wide: true),
  _state('wide-away', wide: true, away: true),
  _state('car', vehicle: 'car'),
  _state('no-line', known: false),
  _state('old', old: true),
  _state('car-old', vehicle: 'car', old: true),
];

void main() {
  for (final (size, scale) in [
    (homePhone, 1.0),
    (homePhone, 1.3),
    (_small, 1.0),
    (_small, 1.3),
  ]) {
    for (final state in _states) {
      testWidgets('${state.name} at ${size.width.round()} and ${scale}x', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final followed = Followed(tester, vehicle: state.vehicle);
        // He came a little way since the customer began to look.
        final from = shareOf(state.line, state.share - 0.1);
        followed.answers(
          captain: from.at,
          line: state.known ? from.rest : null,
        );
        await followed.open(size: size);
        await followed.toMap();
        followed.position(shareOf(state.line, state.share).at);
        await followed.run(const Duration(seconds: 3));
        if (state.old) followed.later += const Duration(minutes: 4);
        await followed.run(const Duration(seconds: 1));

        final map = find.byKey(const Key('captain-map'));
        if (state.wide) {
          await tester.tap(find.byKey(const Key('map-wide')));
        }
        await followed.run(const Duration(seconds: 2));
        if (state.away) {
          final finger = await tester.startGesture(tester.getCenter(map));
          followed.app.rideMap.move(
            const MapCamera(GeoPoint(36.5855, 37.0445), 16.4),
          );
          await finger.up();
          await followed.run(const Duration(seconds: 1));
        }

        expect(tester.takeException(), isNull);
        for (final key in ['map-wide', if (state.away) 'map-to-captain']) {
          final button = find.byKey(Key(key));
          expect(
            tester.getRect(button).width,
            greaterThanOrEqualTo(FoxSize.touch),
          );
          expect(button.hitTestable(), findsOne);
        }
        await picture(tester, state.name);
        await followed.done();
      });
    }
  }
}
