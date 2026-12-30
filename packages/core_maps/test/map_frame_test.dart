import 'dart:ui';

import 'package:core_maps/core_maps.dart';
import 'package:flutter_test/flutter_test.dart';

const _azaz = GeoPoint(36.5866, 37.0463);
const _size = Size(358, 108);

Matcher _near(Offset place) => isA<Offset>()
    .having((at) => at.dx, 'dx', closeTo(place.dx, 0.01))
    .having((at) => at.dy, 'dy', closeTo(place.dy, 0.01));

void main() {
  test('a frame shows its point where it was asked to', () {
    final frame = MapFrame.at(
      _azaz,
      size: _size,
      at: const Offset(0.27, 0.58),
      zoom: 16,
    );
    expect(frame.camera.zoom, 16);
    expect(frame.place(_azaz), _near(const Offset(358 * 0.27, 108 * 0.58)));
    // East is to the right and north is up.
    final other = frame.place(const GeoPoint(36.5876, 37.0473));
    expect(other.dx, greaterThan(358 * 0.27));
    expect(other.dy, lessThan(108 * 0.58));
  });

  test('metres are as long as the points that far apart', () {
    final frame = MapFrame.at(
      _azaz,
      size: _size,
      at: const Offset(0.5, 0.5),
      zoom: 16,
    );
    const north = GeoPoint(36.5876, 37.0463);
    final apart = (frame.place(_azaz) - frame.place(north)).distance;
    expect(frame.length(_azaz.metresTo(north)), closeTo(apart, apart * 0.01));
  });

  test('two points both stand in the part that is free', () {
    const free = Rect.fromLTRB(40, 60, 318, 120);
    for (final far in const [
      GeoPoint(36.6042, 37.0463),
      GeoPoint(36.5866, 37.0863),
      GeoPoint(36.5700, 37.0200),
    ]) {
      final frame = MapFrame.both(
        _azaz,
        far,
        size: const Size(358, 140),
        free: free,
        closest: 16,
      );
      for (final point in [_azaz, far]) {
        final place = frame.place(point);
        expect(place.dx, inInclusiveRange(free.left - 0.1, free.right + 0.1));
        expect(place.dy, inInclusiveRange(free.top - 0.1, free.bottom + 0.1));
      }
      expect(frame.camera.zoom, lessThan(16));
    }
  });

  test('two points together are shown no closer than asked', () {
    final frame = MapFrame.both(
      _azaz,
      _azaz,
      size: const Size(358, 140),
      free: const Rect.fromLTRB(40, 60, 318, 120),
      closest: 16,
    );
    expect(frame.camera.zoom, 16);
    expect(frame.place(_azaz), _near(const Offset(179, 90)));
  });

  test('the same piece of the map is the same frame', () {
    MapFrame frame(double zoom) =>
        MapFrame.at(_azaz, size: _size, at: const Offset(0.5, 0.5), zoom: zoom);
    expect(frame(16), frame(16));
    expect(frame(16).hashCode, frame(16).hashCode);
    expect(frame(16), isNot(frame(15)));
  });
}
