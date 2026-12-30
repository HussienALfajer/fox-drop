import 'dart:io';

import 'package:core_maps/core_maps.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'pictures.dart' as pictures;

/// The map in a test: a picture of the real style over Azaz where the app is
/// drawn, and nothing in any other run, with the lines the app asks for.
/// `scripts/map-pictures.mjs` writes `test/map/`.
class RideMapPicture extends StatelessWidget {
  const RideMapPicture({
    super.key,
    required this.look,
    required this.colours,
    required this.camera,
    required this.drawing,
  });

  final MapLook look;
  final RideColours colours;
  final ValueListenable<MapCamera> camera;
  final ValueListenable<RideDrawing> drawing;

  static const _whole = MapFrame(
    MapCamera(GeoPoint(36.5852, 37.0468), 16),
    Size(1600, 1900),
  );

  @override
  Widget build(BuildContext context) {
    final lines = LayoutBuilder(
      builder: (context, box) => CustomPaint(
        size: box.biggest,
        painter: _Lines(camera, drawing, colours),
      ),
    );
    if (!pictures.drawing) return lines;
    return LayoutBuilder(
      builder: (context, box) => ValueListenableBuilder(
        valueListenable: camera,
        builder: (context, at, child) {
          final frame = MapFrame(at, box.biggest);
          final from = frame.place(_whole.pointAt(Offset.zero));
          final to = frame.place(
            _whole.pointAt(_whole.size.bottomRight(Offset.zero)),
          );
          return ClipRect(
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: Rect.fromPoints(from, to),
                  child: Image(
                    image: _pictures[look]!,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                child!,
              ],
            ),
          );
        },
        child: lines,
      ),
    );
  }

  static final _pictures = {
    for (final look in MapLook.values)
      look: MemoryImage(File('test/map/${look.name}.jpg').readAsBytesSync()),
  };
}

/// As `packages/core_maps/lib/src/ride_map.dart` draws them.
class _Lines extends CustomPainter {
  _Lines(this.camera, this.drawing, this.colours)
    : super(repaint: Listenable.merge([camera, drawing]));

  final ValueListenable<MapCamera> camera;
  final ValueListenable<RideDrawing> drawing;
  final RideColours colours;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = MapFrame(camera.value, size);
    canvas.clipRect(Offset.zero & size);
    final now = drawing.value;
    void line(List<GeoPoint>? points, Color colour, double width) {
      if (points == null || points.length < 2) return;
      canvas.drawPath(
        Path()
          ..addPolygon([for (final point in points) frame.place(point)], false),
        Paint()
          ..color = colour
          ..strokeWidth = width
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    line(now.behind, colours.behind.withValues(alpha: 0.5), 4);
    line(now.ahead, colours.edge, 11);
    line(now.ahead, colours.line, 6);
    if (now.dotted case [final from, final to]) {
      final (a, b) = (frame.place(from), frame.place(to));
      final way = b - a;
      for (var at = 0.0; at < way.distance; at += 11) {
        canvas.drawCircle(
          a + way * (at / way.distance),
          2.5,
          Paint()..color = colours.line,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Lines old) => true;
}
