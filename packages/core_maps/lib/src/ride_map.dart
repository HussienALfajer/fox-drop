import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import 'geo_point.dart';
import 'map_camera.dart';
import 'map_style.dart';

/// What the map itself draws of a captain who is followed (CU §11.3). He, the
/// pin and the restaurant's sign stand over the map and are the caller's.
class RideDrawing {
  const RideDrawing({
    this.ahead,
    this.dotted,
    this.behind = const [],
    this.rooms = const [],
  });

  /// What is left of the way.
  final List<GeoPoint>? ahead;

  /// Where no way is known: from him straight to the pin.
  final List<GeoPoint>? dotted;

  /// The way he came.
  final List<GeoPoint> behind;

  /// The squares, by their middle and their side in points, where the names of
  /// places give way to what stands over the map.
  final List<({GeoPoint at, double side})> rooms;
}

/// The colours of [RideDrawing]'s lines.
@immutable
class RideColours {
  const RideColours({
    required this.line,
    required this.edge,
    required this.behind,
  });

  final Color line;
  final Color edge;
  final Color behind;

  @override
  bool operator ==(Object other) =>
      other is RideColours &&
      other.line == line &&
      other.edge == edge &&
      other.behind == behind;

  @override
  int get hashCode => Object.hash(line, edge, behind);
}

/// Moves a map to a camera, at once or [over] a time.
typedef MoveMap = void Function(MapCamera camera, {Duration? over});

/// Draws the map under a captain who is followed. It begins at [initial] and is
/// dragged and pinched where it is touched; [onReady] gives what moves it, and
/// [onCamera] each camera on the way, so that what stands over it stays on its
/// place. An app holds one in a provider, so its widget tests draw a fake
/// instead of the platform view.
typedef RideMapBuilder =
    Widget Function({
      required MapLook look,
      required RideColours colours,
      required MapCamera initial,
      required ValueListenable<RideDrawing> drawing,
      required ValueChanged<MoveMap> onReady,
      required ValueChanged<MapCamera> onCamera,
    });

/// The [RideMapBuilder] on MapLibre, drawing the style that [styleOf] gives for
/// a look ([mapStyleUrl]).
RideMapBuilder maplibreRideMap(String Function(MapLook look) styleOf) =>
    ({
      required look,
      required colours,
      required initial,
      required drawing,
      required onReady,
      required onCamera,
    }) => _MapLibreRideMap(
      styleUrl: styleOf(look),
      colours: colours,
      initial: initial,
      drawing: drawing,
      onReady: onReady,
      onCamera: onCamera,
    );

class _MapLibreRideMap extends StatefulWidget {
  const _MapLibreRideMap({
    required this.styleUrl,
    required this.colours,
    required this.initial,
    required this.drawing,
    required this.onReady,
    required this.onCamera,
  });

  final String styleUrl;
  final RideColours colours;
  final MapCamera initial;
  final ValueListenable<RideDrawing> drawing;
  final ValueChanged<MoveMap> onReady;
  final ValueChanged<MapCamera> onCamera;

  @override
  State<_MapLibreRideMap> createState() => _MapLibreRideMapState();
}

class _MapLibreRideMapState extends State<_MapLibreRideMap> {
  static const _source = 'ride';

  /// The first of the style's layers with names: the way lies under them all.
  static const _names = 'street-names';

  /// The sprite's empty picture (`infra/maps/signs.mjs`), and its side.
  static const _room = 'room';
  static const _roomSide = 16.0;

  static const _lineWidth = 6.0;
  static const _edgeWidth = 11.0;
  static const _behindWidth = 4.0;
  static const _dotWidth = 5.0;

  /// In widths of the line: round ends make a dot of what is hardly there.
  static const _dots = [0.02, 2.2];

  MapLibreMapController? _map;

  /// Whether the style that is shown has the layers.
  bool _layered = false;

  /// Writes to the map run one after another; of those that wait, the newest is
  /// enough.
  bool _writing = false;
  bool _again = false;

  @override
  void initState() {
    super.initState();
    widget.drawing.addListener(_write);
  }

  @override
  void didUpdateWidget(_MapLibreRideMap old) {
    super.didUpdateWidget(old);
    if (old.drawing != widget.drawing) {
      old.drawing.removeListener(_write);
      widget.drawing.addListener(_write);
      unawaited(_write());
    }
    // Another style comes without them, and says when it is there.
    if (old.styleUrl != widget.styleUrl) _layered = false;
  }

  @override
  void dispose() {
    widget.drawing.removeListener(_write);
    super.dispose();
  }

  Future<void> _onStyle() async {
    final map = _map;
    if (map == null || !mounted) return;
    final colours = widget.colours;
    final style = widget.styleUrl;
    LineLayerProperties line(Color colour, double width) => LineLayerProperties(
      lineColor: _hex(colour),
      lineWidth: width,
      lineCap: 'round',
      lineJoin: 'round',
    );
    Future<void> add(String kind, LineLayerProperties how, [String? of]) =>
        map.addLineLayer(
          _source,
          'ride-$kind',
          how,
          belowLayerId: _names,
          filter: ['==', 'kind', of ?? kind],
          enableInteraction: false,
        );
    // The approved drawing has the names of places alone under him: those of
    // the streets would lie along his line.
    await map.setLayerVisibility(_names, false);
    await map.addGeoJsonSource(_source, _json(widget.drawing.value));
    await add(
      'behind',
      line(
        colours.behind,
        _behindWidth,
      ).copyWith(const LineLayerProperties(lineOpacity: 0.5)),
    );
    await add('edge', line(colours.edge, _edgeWidth), 'ahead');
    await add('ahead', line(colours.line, _lineWidth));
    await add(
      'dotted',
      line(
        colours.line,
        _dotWidth,
      ).copyWith(const LineLayerProperties(lineDasharray: _dots)),
    );
    await map.addSymbolLayer(
      _source,
      'ride-rooms',
      const SymbolLayerProperties(
        iconImage: _room,
        iconSize: ['get', 'size'],
        iconAllowOverlap: true,
        iconIgnorePlacement: false,
      ),
      filter: ['==', 'kind', 'room'],
      enableInteraction: false,
    );
    if (!mounted || style != widget.styleUrl) return;
    _layered = true;
    await _write();
  }

  Future<void> _write() async {
    if (_writing) {
      _again = true;
      return;
    }
    _writing = true;
    try {
      do {
        _again = false;
        if (!mounted || !_layered) break;
        await _map!.setGeoJsonSource(_source, _json(widget.drawing.value));
      } while (_again);
    } on PlatformException {
      // MapLibre refuses one while its style goes; the next drawing, at most
      // one position later, writes it all again.
    } finally {
      _writing = false;
    }
  }

  static Map<String, dynamic> _json(RideDrawing drawing) {
    List<double> at(GeoPoint point) => [point.longitude, point.latitude];
    Map<String, dynamic> feature(
      String kind,
      String type,
      Object coordinates, [
      double? size,
    ]) => {
      'type': 'Feature',
      'properties': {'kind': kind, 'size': ?size},
      'geometry': {'type': type, 'coordinates': coordinates},
    };
    return {
      'type': 'FeatureCollection',
      'features': [
        for (final (kind, line) in [
          ('behind', drawing.behind),
          ('ahead', drawing.ahead ?? const <GeoPoint>[]),
          ('dotted', drawing.dotted ?? const <GeoPoint>[]),
        ])
          if (line.length > 1)
            feature(kind, 'LineString', [for (final point in line) at(point)]),
        for (final room in drawing.rooms)
          feature('room', 'Point', at(room.at), room.side / _roomSide),
      ],
    };
  }

  static String _hex(Color colour) =>
      '#${(colour.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  void _move(MapCamera camera, {Duration? over}) {
    final map = _map;
    if (map == null || !mounted) return;
    final to = CameraUpdate.newLatLngZoom(
      LatLng(camera.centre.latitude, camera.centre.longitude),
      camera.zoom,
    );
    unawaited(
      over == null ? map.moveCamera(to) : map.animateCamera(to, duration: over),
    );
  }

  void _report(CameraPosition? position) {
    if (position == null || !mounted) return;
    widget.onCamera(
      MapCamera(
        GeoPoint(position.target.latitude, position.target.longitude),
        position.zoom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MapLibreMap(
    styleString: widget.styleUrl,
    initialCameraPosition: CameraPosition(
      target: LatLng(
        widget.initial.centre.latitude,
        widget.initial.centre.longitude,
      ),
      zoom: widget.initial.zoom,
    ),
    // North stays up: he is drawn for the direction he rides in.
    rotateGesturesEnabled: false,
    tiltGesturesEnabled: false,
    compassEnabled: false,
    // The caller's own words name the map's source.
    attributionEnabled: false,
    trackCameraPosition: true,
    annotationOrder: const [],
    gestureRecognizers: {
      Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
    },
    onMapCreated: (map) {
      _map = map;
      widget.onReady(_move);
    },
    onStyleLoadedCallback: () => unawaited(_onStyle()),
    onCameraMove: _report,
    onCameraIdle: () => _report(_map?.cameraPosition),
  );
}
