import 'dart:async';
import 'dart:typed_data';

import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import 'map_frame.dart';

/// Draws a piece of the map that does not move, on [ground] until it is there.
/// [filter] gives it the colours of the night: the tiles have only light ones.
/// What stands on it is the caller's. An app holds one in a provider, so its
/// widget tests draw a fake instead of the platform view.
typedef StillMapBuilder =
    Widget Function({
      required MapFrame frame,
      required Color ground,
      ColorFilter? filter,
    });

/// The [StillMapBuilder] on MapLibre, drawing the style at [styleUrl]. A map
/// without gestures reads the tiles out of sight; its picture then takes its
/// place, and is kept in memory. Where no picture comes, that map stays.
StillMapBuilder maplibreStillMap(String styleUrl) {
  final kept = _Pictures();
  return ({required frame, required ground, filter}) {
    return _StillMap(
      // Another piece is another map: never the picture of the one before.
      key: ValueKey(frame),
      styleUrl: styleUrl,
      frame: frame,
      ground: ground,
      filter: filter,
      kept: kept,
    );
  };
}

/// The last few pictures, the newest last.
class _Pictures {
  static const _most = 6;
  final _of = <MapFrame, Uint8List>{};

  Uint8List? operator [](MapFrame frame) {
    final picture = _of.remove(frame);
    if (picture != null) _of[frame] = picture;
    return picture;
  }

  void operator []=(MapFrame frame, Uint8List picture) {
    _of[frame] = picture;
    if (_of.length > _most) _of.remove(_of.keys.first);
  }
}

class _StillMap extends StatefulWidget {
  const _StillMap({
    super.key,
    required this.styleUrl,
    required this.frame,
    required this.ground,
    required this.filter,
    required this.kept,
  });

  final String styleUrl;
  final MapFrame frame;
  final Color ground;
  final ColorFilter? filter;
  final _Pictures kept;

  @override
  State<_StillMap> createState() => _StillMapState();
}

class _StillMapState extends State<_StillMap> {
  /// MapLibre writes its logo and the attribution at the picture's foot: that
  /// much more is asked for at both ends, and cut off.
  static const _foot = 40;

  MapLibreMapController? _map;
  late Uint8List? _picture = widget.kept[widget.frame];
  bool _asked = false;

  /// No picture came, so the map itself is shown.
  bool _live = false;

  Future<void> _take() async {
    final map = _map;
    if (map == null || _asked) return;
    _asked = true;
    try {
      final picture = await map.takeSnapshot(
        width: widget.frame.size.width.ceil(),
        height: widget.frame.size.height.ceil() + 2 * _foot,
      );
      widget.kept[widget.frame] = picture;
      if (mounted) setState(() => _picture = picture);
    } on Object {
      if (mounted) setState(() => _live = true);
    }
  }

  /// The tiles' colours alone change: the ground has the page's already.
  Widget _coloured(Widget map) => switch (widget.filter) {
    final filter? => ColorFiltered(colorFilter: filter, child: map),
    null => map,
  };

  @override
  Widget build(BuildContext context) {
    final camera = widget.frame.camera;
    final picture = _picture;
    return SizedBox.fromSize(
      size: widget.frame.size,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: picture != null
              ? ColoredBox(
                  color: widget.ground,
                  child: ClipRect(
                    child: _coloured(
                      Image.memory(
                        picture,
                        fit: BoxFit.none,
                        scale: MediaQuery.devicePixelRatioOf(context),
                      ),
                    ),
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    _coloured(
                      MapLibreMap(
                        styleString: widget.styleUrl,
                        initialCameraPosition: CameraPosition(
                          target: LatLng(
                            camera.centre.latitude,
                            camera.centre.longitude,
                          ),
                          zoom: camera.zoom,
                        ),
                        compassEnabled: false,
                        rotateGesturesEnabled: false,
                        scrollGesturesEnabled: false,
                        zoomGesturesEnabled: false,
                        tiltGesturesEnabled: false,
                        doubleClickZoomEnabled: false,
                        dragEnabled: false,
                        attributionEnabled: false,
                        annotationOrder: const [],
                        onMapCreated: (map) => _map = map,
                        onMapIdle: () => unawaited(_take()),
                      ),
                    ),
                    if (!_live) ColoredBox(color: widget.ground),
                  ],
                ),
        ),
      ),
    );
  }
}
