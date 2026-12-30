import 'dart:async';

import 'package:core_maps/core_maps.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:flutter/widgets.dart';
import 'package:customer/src/location/position.dart';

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
    required MapFrame frame,
    required Color ground,
    ColorFilter? filter,
  }) {
    if (frames.lastOrNull != frame) frames.add(frame);
    Widget map = CustomPaint(
      key: const Key('still-map'),
      size: frame.size,
      painter: comes ? const _Streets() : null,
      child: comes ? null : ColoredBox(color: ground),
    );
    if (filter != null && comes) {
      map = ColorFiltered(colorFilter: filter, child: map);
    }
    return SizedBox.fromSize(size: frame.size, child: map);
  }
}

class _Streets extends CustomPainter {
  const _Streets();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = const Color(0xfff2efe9));
    final road = Paint()
      ..color = const Color(0xffffffff)
      ..strokeWidth = 12;
    for (var x = 30.0; x < size.width; x += 74) {
      canvas.drawLine(Offset(x, 0), Offset(x + 16, size.height), road);
    }
    for (var y = 24.0; y < size.height; y += 46) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 10), road);
    }
  }

  @override
  bool shouldRepaint(_Streets old) => false;
}

/// The map under the pin without MapLibre's platform view: it records where
/// it opened, and [move] reports a camera as a customer's gesture would.
class FakePinMap {
  MapCamera? initial;
  ValueChanged<MapCamera>? _onCamera;

  Widget build({
    required MapCamera initial,
    required ValueChanged<MapCamera> onCamera,
  }) {
    this.initial = initial;
    _onCamera = onCamera;
    return const SizedBox.expand(key: Key('fake-pin-map'));
  }

  void move(MapCamera camera) => _onCamera!(camera);
}
