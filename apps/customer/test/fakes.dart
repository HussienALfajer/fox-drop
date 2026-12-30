import 'dart:async';

import 'package:core_maps/core_maps.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:customer/src/location/position.dart';

import 'ride_map_picture.dart';

/// Azaz's centre, inside the test zone.
const azaz = GeoPoint(36.5862, 37.0463);

/// A phone whose position is [result]; it counts the requests.
class FakePositionSource implements PositionSource {
  FakePositionSource([PositionResult? result])
    : result = result ?? (fix: const PositionFix(azaz, 12), failure: null);

  PositionResult result;
  final List<({Duration timeLimit, bool ask})> calls = [];

  @override
  Future<PositionResult> current({
    required Duration timeLimit,
    bool ask = true,
  }) async {
    calls.add((timeLimit: timeLimit, ask: ask));
    await gate?.future;
    return result;
  }

  /// While set, a position waits for it.
  Completer<void>? gate;

  /// The settings opened, and whether the phone could open them.
  final List<PositionFailure> opened = [];
  bool opens = true;

  @override
  Future<bool> openSettings(PositionFailure failure) async {
    opened.add(failure);
    return opens;
  }
}

/// The real-time channel without Centrifugo: tests send the signals.
class FakeTransport implements RealtimeTransport {
  /// Every listener of each channel: the feed and the platform broadcasts
  /// listen to the same one, as on `CentrifugeTransport`.
  final channels = <String, List<StreamController<RealtimeSignal>>>{};

  @override
  Stream<RealtimeSignal> channel(String name) {
    final controller = StreamController<RealtimeSignal>();
    (channels[name] ??= []).add(controller);
    controller.onCancel = () => channels[name]!.remove(controller);
    return controller.stream;
  }

  void send(String name, RealtimeSignal signal) {
    for (final controller in [...?channels[name]]) {
      controller.add(signal);
    }
  }
}

/// The map that does not move, without MapLibre: it records each piece that was
/// asked for, the latest last, and draws a few streets.
class FakeStillMap {
  final frames = <MapFrame>[];

  /// Whether the picture comes; the ground alone stands there until it does.
  bool comes = true;

  Widget build({
    required MapLook look,
    required MapFrame frame,
    required Color ground,
  }) {
    this.look = look;
    if (frames.lastOrNull != frame) frames.add(frame);
    return SizedBox.fromSize(
      size: frame.size,
      child: CustomPaint(
        key: const Key('still-map'),
        size: frame.size,
        painter: comes ? _Streets(look) : null,
        child: comes ? null : ColoredBox(color: ground),
      ),
    );
  }

  MapLook? look;
}

class _Streets extends CustomPainter {
  const _Streets(this.look);

  final MapLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final night = look == MapLook.night;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(
        Offset.zero & size,
        Paint()..color = Color(night ? 0xff1a1a1a : 0xfff2efe9),
      );
    final road = Paint()
      ..color = Color(night ? 0xff333333 : 0xffffffff)
      ..strokeWidth = 12;
    for (var x = 30.0; x < size.width; x += 74) {
      canvas.drawLine(Offset(x, 0), Offset(x + 16, size.height), road);
    }
    for (var y = 24.0; y < size.height; y += 46) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 10), road);
    }
  }

  @override
  bool shouldRepaint(_Streets old) => old.look != look;
}

/// The map under the pin without MapLibre's platform view: it records where
/// it opened, and [move] reports a camera as a customer's gesture would.
class FakePinMap {
  MapCamera? initial;
  ValueChanged<MapCamera>? _onCamera;

  Widget build({
    required MapLook look,
    required MapCamera initial,
    required ValueChanged<MapCamera> onCamera,
  }) {
    this.initial = initial;
    _onCamera = onCamera;
    return const SizedBox.expand(key: Key('fake-pin-map'));
  }

  void move(MapCamera camera) => _onCamera!(camera);
}

/// The map under the captain without MapLibre: it records what it was given and
/// where it was sent, and stands there at once. One that is drawn shows a
/// picture of the real style (`ride_map_picture.dart`).
class FakeRideMap {
  /// Each camera it was sent to, the latest last.
  final moves = <({MapCamera camera, Duration? over})>[];
  MapLook? look;
  final _camera = ValueNotifier(const MapCamera(azaz, 0));
  ValueListenable<RideDrawing>? _drawing;
  ValueChanged<MapCamera>? _onCamera;

  MapCamera get camera => _camera.value;

  /// What lies on the map now.
  RideDrawing get drawing => _drawing!.value;

  Widget build({
    required MapLook look,
    required RideColours colours,
    required MapCamera initial,
    required ValueListenable<RideDrawing> drawing,
    required ValueChanged<MoveMap> onReady,
    required ValueChanged<MapCamera> onCamera,
  }) {
    this.look = look;
    _drawing = drawing;
    _onCamera = onCamera;
    return _RideMap(
      key: const Key('ride-map'),
      onCreated: () {
        _camera.value = initial;
        onReady((to, {over}) {
          moves.add((camera: to, over: over));
          move(to);
        });
      },
      child: RideMapPicture(
        look: look,
        colours: colours,
        camera: _camera,
        drawing: drawing,
      ),
    );
  }

  /// The map now looks at [to], as after a finger on it.
  void move(MapCamera to) {
    _camera.value = to;
    _onCamera!(to);
  }
}

class _RideMap extends StatefulWidget {
  const _RideMap({super.key, required this.onCreated, required this.child});

  final VoidCallback onCreated;
  final Widget child;

  @override
  State<_RideMap> createState() => _RideMapState();
}

class _RideMapState extends State<_RideMap> {
  @override
  void initState() {
    super.initState();
    widget.onCreated();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
