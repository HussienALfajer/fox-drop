import 'dart:async';
import 'dart:typed_data';

import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import 'map_frame.dart';
import 'map_style.dart';

/// Draws a piece of the map that does not move, on [ground] until it is there.
/// What stands on it is the caller's. An app holds one in a provider, so its
/// widget tests draw a fake instead of the platform view.
typedef StillMapBuilder =
    Widget Function({
      required MapLook look,
      required MapFrame frame,
      required Color ground,
    });

/// The [StillMapBuilder] on MapLibre, drawing the style that [styleOf] gives for
/// a look. A map without gestures reads the tiles out of sight; its picture then
/// takes its place, and is kept in memory. Where no picture comes, that map
/// stays.
StillMapBuilder maplibreStillMap(String Function(MapLook look) styleOf) {
  final kept = _Pictures();
  return ({required look, required frame, required ground}) {
    return _StillMap(
      // Another piece is another map: never the picture of the one before.
      key: ValueKey((look, frame)),
      styleUrl: styleOf(look),
      look: look,
      frame: frame,
      ground: ground,
      kept: kept,
    );
  };
}

/// The last few pictures, the newest last.
class _Pictures {
  static const _most = 6;
  final _of = <(MapLook, MapFrame), Uint8List>{};

  Uint8List? operator []((MapLook, MapFrame) piece) {
    final picture = _of.remove(piece);
    if (picture != null) _of[piece] = picture;
    return picture;
  }

  void operator []=((MapLook, MapFrame) piece, Uint8List picture) {
    _of[piece] = picture;
    if (_of.length > _most) _of.remove(_of.keys.first);
  }
}

class _StillMap extends StatefulWidget {
  const _StillMap({
    super.key,
    required this.styleUrl,
    required this.look,
    required this.frame,
    required this.ground,
    required this.kept,
  });

  final String styleUrl;
  final MapLook look;
  final MapFrame frame;
  final Color ground;
  final _Pictures kept;

  (MapLook, MapFrame) get piece => (look, frame);

  @override
  State<_StillMap> createState() => _StillMapState();
}

class _StillMapState extends State<_StillMap> {
  /// MapLibre writes its logo and the attribution at the picture's foot: that
  /// much more is asked for at both ends, and cut off.
  static const _foot = 40;

  /// MapLibre does not always ask again for what it could not read, so a map
  /// that came to rest without its picture is made anew: after [_firstWait],
  /// then twice as long each time.
  static const _firstWait = Duration(seconds: 5);
  static const _longestWait = Duration(seconds: 40);

  /// One that never comes to rest may only be slow, so it has longer.
  static const _patience = Duration(seconds: 40);

  MapLibreMapController? _map;
  late Uint8List? _picture = widget.kept[widget.piece];
  bool _asked = false;

  /// This map came to rest with nothing on it, and waits to be made anew.
  bool _empty = false;

  /// No picture came, so the map itself is shown.
  bool _live = false;

  int _made = 0;
  Duration _wait = _firstWait;
  Timer? _again;

  @override
  void initState() {
    super.initState();
    if (_picture == null) _makeAnewAfter(_patience);
  }

  @override
  void dispose() {
    _again?.cancel();
    super.dispose();
  }

  void _makeAnewAfter(Duration wait) {
    _again?.cancel();
    _again = Timer(wait, () {
      setState(() {
        _made++;
        _map = null;
        _asked = false;
        _empty = false;
        _live = false;
      });
      _makeAnewAfter(_patience);
    });
  }

  Duration _nextWait() {
    final wait = _wait;
    _wait *= 2;
    if (_wait > _longestWait) _wait = _longestWait;
    return wait;
  }

  Future<void> _take() async {
    final map = _map;
    if (map == null || _asked) return;
    _asked = true;
    final size = widget.frame.size;
    try {
      // At rest with nothing on it: its tiles did not come.
      final drawn = await map.queryRenderedFeaturesInRect(
        Offset.zero & size,
        const [],
        null,
      );
      if (!mounted || map != _map) return;
      if (drawn.isEmpty) {
        _asked = false;
        if (!_empty) _makeAnewAfter(_nextWait());
        _empty = true;
        return;
      }
      // What is being taken is not thrown away for being late.
      _empty = false;
      _makeAnewAfter(_patience);
      final picture = await map.takeSnapshot(
        width: size.width.ceil(),
        height: size.height.ceil() + 2 * _foot,
      );
      widget.kept[widget.piece] = picture;
      if (!mounted) return;
      _again?.cancel();
      setState(() => _picture = picture);
    } on Object {
      if (!mounted || map != _map) return;
      setState(() => _live = true);
      // The picture reads its tiles by itself, so this may be the connection.
      _again?.cancel();
      _again = Timer(_nextWait(), () {
        _asked = false;
        unawaited(_take());
      });
    }
  }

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
                    child: Image.memory(
                      picture,
                      fit: BoxFit.none,
                      scale: MediaQuery.devicePixelRatioOf(context),
                    ),
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    MapLibreMap(
                      key: ValueKey(_made),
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
                    if (!_live) ColoredBox(color: widget.ground),
                  ],
                ),
        ),
      ),
    );
  }
}
