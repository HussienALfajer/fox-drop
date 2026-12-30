import 'dart:math' as math;
import 'dart:ui';

import 'geo_point.dart';
import 'map_camera.dart';
import 'route_view.dart';

/// A flat, north-up piece of the map: where it looks and how large it is, so
/// that what is drawn over it stands on its place.
class MapFrame {
  const MapFrame(this.camera, this.size);

  /// Shows [point] at [at], a share of [size] from its top left.
  factory MapFrame.at(
    GeoPoint point, {
    required Size size,
    required Offset at,
    required double zoom,
  }) {
    final world = _worldAt(zoom);
    final centre =
        _onWorld(point, world) +
        Offset((0.5 - at.dx) * size.width, (0.5 - at.dy) * size.height);
    return MapFrame(MapCamera(_pointAt(centre, world), zoom), size);
  }

  /// Shows [one] and [other] inside [free], a part of [size], no closer than
  /// [closest].
  factory MapFrame.both(
    GeoPoint one,
    GeoPoint other, {
    required Size size,
    required Rect free,
    required double closest,
  }) {
    final a = _onWorld(one, 1);
    final b = _onWorld(other, 1);
    double fits(double room, double apart) =>
        apart == 0 ? closest : math.log(room / apart / _tile) / math.ln2;
    final zoom = [
      closest,
      fits(free.width, (a.dx - b.dx).abs()),
      fits(free.height, (a.dy - b.dy).abs()),
    ].reduce(math.min);
    final world = _worldAt(zoom);
    final centre = (a + b) / 2 * world + size.center(Offset.zero) - free.center;
    return MapFrame(MapCamera(_pointAt(centre, world), zoom), size);
  }

  /// Shows the box around [points] in the middle of [free], a part of [size],
  /// between the zooms [farthest] and [closest].
  factory MapFrame.around(
    Iterable<GeoPoint> points, {
    required Size size,
    required Rect free,
    required double farthest,
    required double closest,
  }) {
    final box = GeoBounds.around(points, minSpan: 0);
    final whole = MapFrame.both(
      box.southwest,
      box.northeast,
      size: size,
      free: free,
      closest: closest,
    );
    if (whole.camera.zoom >= farthest) return whole;
    // It is larger than what is free: its middle still stands in the middle.
    final world = _worldAt(farthest);
    final middle =
        (_onWorld(box.southwest, world) + _onWorld(box.northeast, world)) / 2;
    final centre = middle + size.center(Offset.zero) - free.center;
    return MapFrame(MapCamera(_pointAt(centre, world), farthest), size);
  }

  final MapCamera camera;
  final Size size;

  /// Where [point] is on the piece, from its top left.
  Offset place(GeoPoint point) {
    final world = _worldAt(camera.zoom);
    return _onWorld(point, world) -
        _onWorld(camera.centre, world) +
        size.center(Offset.zero);
  }

  /// What stands at [place], from its top left.
  GeoPoint pointAt(Offset place) {
    final world = _worldAt(camera.zoom);
    return _pointAt(
      place + _onWorld(camera.centre, world) - size.center(Offset.zero),
      world,
    );
  }

  /// How long [metres] are on it.
  double length(double metres) =>
      metres *
      _worldAt(camera.zoom) /
      (_equator * math.cos(camera.centre.latitude * math.pi / 180));

  // MapLibre's: the whole world is one tile at zoom 0.
  static const _tile = 512.0;
  static const _equator = 40075016.686;

  static double _worldAt(double zoom) => _tile * math.pow(2, zoom);

  /// Web Mercator, on a world of this width.
  static Offset _onWorld(GeoPoint point, double world) {
    final latitude = point.latitude * math.pi / 180;
    final north = math.log(math.tan(math.pi / 4 + latitude / 2));
    return Offset(
      (point.longitude + 180) / 360 * world,
      (1 - north / math.pi) / 2 * world,
    );
  }

  static GeoPoint _pointAt(Offset place, double world) {
    final north = math.pi * (1 - 2 * place.dy / world);
    return GeoPoint(
      (2 * math.atan(math.exp(north)) - math.pi / 2) * 180 / math.pi,
      place.dx / world * 360 - 180,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MapFrame && other.camera == camera && other.size == size;

  @override
  int get hashCode => Object.hash(camera, size);
}
