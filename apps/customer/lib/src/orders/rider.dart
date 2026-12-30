import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:core_maps/core_maps.dart' show turnBetween;
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

import '../fox/fox_head.dart';

/// Which drawing of the rider is seen: nine, from his back to his front, all
/// looking to the left, and their mirrors make sixteen directions. A drawing is
/// never turned to point somewhere (docs/brand/README.md).
@immutable
class RiderFace {
  const RiderFace._(this.index, this.mirrored);

  /// The one for [heading], in degrees from the north, clockwise.
  factory RiderFace.of(double heading) {
    final up = turnBetween(0, heading);
    final index = (up.abs() / _step).round();
    return RiderFace._(index, !_straight(index) && up > 0);
  }

  static const names = [
    'n', 'nnw', 'nw', 'wnw', 'w', 'wsw', 'sw', 'ssw', 's', //
  ];

  static const _step = 180 / 8;

  /// How far the direction leaves a drawing before he changes it.
  static const _keeps = 14.0;

  final int index;
  final bool mirrored;

  String get name => names[index];

  /// From straight up, to the right over 0.
  double get _direction => (mirrored ? 1 : -1) * index * _step;

  /// Straight up or down there is no left or right.
  static bool _straight(int index) => index == 0 || index == names.length - 1;

  /// The one after this, now that he looks to [heading].
  RiderFace next(double heading) {
    final away = turnBetween(_direction, turnBetween(0, heading));
    if (away.abs() < _keeps) return this;
    final face = RiderFace.of(heading);
    return _straight(face.index) ? RiderFace._(face.index, mirrored) : face;
  }

  @override
  bool operator ==(Object other) =>
      other is RiderFace && other.index == index && other.mirrored == mirrored;

  @override
  int get hashCode => Object.hash(index, mirrored);

  @override
  String toString() => 'RiderFace($name${mirrored ? ', mirrored' : ''})';
}

double _radians(double degrees) => degrees * math.pi / 180;

/// How far he leans, in degrees, to the right over 0, where his way bends by
/// [bend] degrees.
double leanOf({required double heading, required double bend}) =>
    math.cos(_radians(heading)) * (bend / 60).clamp(-1, 1) * 9;

/// His share of his size, [points] of the screen from the door: the customer's
/// pin stays whole.
double sizeNear(double points) => (points / 100).clamp(0.74, 1);

/// Where the way he came from lies on the screen, one point long.
Offset backOf(double heading) =>
    Offset(-math.sin(_radians(heading)), math.cos(_radians(heading)));

/// The movements he has while he rides. One loop runs them all, as long as the
/// shortest time after which all three begin together.
abstract final class RiderBeat {
  static const puff = Duration(milliseconds: 900);
  static const bump = Duration(milliseconds: 360);
  static const ring = Duration(milliseconds: 2600);
  static const length = Duration(milliseconds: 23400);

  /// How far into [each] of them the loop is at [at], from 0 to 1.
  static double _of(Duration each, double at, [double later = 0]) =>
      (at * length.inMilliseconds / each.inMilliseconds + later) % 1;
}

/// His drawings, and the head of a captain who does not ride a motorbike, as
/// pictures at the size they are shown at: about 200 shapes each are too many
/// to be drawn anew in every frame.
class RiderArt {
  RiderArt._(this._faces, this._head);

  final List<ui.Image> _faces;
  final ui.Image _head;

  /// [side] is his size, in the screen's own points: [ratio] of them in one.
  static Future<RiderArt> load(
    BuildContext context, {
    required double side,
    required double ratio,
  }) async {
    Future<ui.Image> picture(String asset, double side) async {
      final info = await vg.loadPicture(AssetBytesLoader(asset), context);
      final recorder = ui.PictureRecorder();
      final wide = (side * ratio).ceil();
      Canvas(recorder)
        ..scale(wide / info.size.width)
        ..drawPicture(info.picture);
      final drawn = recorder.endRecording();
      final image = drawn.toImageSync(wide, wide);
      drawn.dispose();
      info.picture.dispose();
      return image;
    }

    final all = await Future.wait([
      for (final name in RiderFace.names)
        picture('assets/fox/ride-$name.svg', side),
      picture(FoxHead.fileOf(FoxFace.delivering), Rider.headSide),
    ]);
    return RiderArt._(all.sublist(0, all.length - 1), all.last);
  }

  void dispose() {
    for (final image in _faces) {
      image.dispose();
    }
    _head.dispose();
  }
}

/// The captain on the map, painted with his wheels, or the middle of his
/// circle, on a point.
class Rider {
  const Rider({
    required this.face,
    required this.heading,
    this.bend = 0,
    this.goes = false,
    this.old = false,
    this.scale = 1,
    this.beat,
  });

  /// Null for a captain who does not ride a motorbike: there is no drawing of
  /// another vehicle, so his head is in a circle.
  final RiderFace? face;
  final double heading;
  final double bend;

  /// Whether he is on his way: he shakes a little, and dust rises behind him.
  final bool goes;

  /// Whether his place is an old one: he is grey, and nothing about him moves.
  final bool old;
  final double scale;

  /// Where in [RiderBeat.length] he is, or null where nothing may move.
  final double? beat;

  /// His size, and on a small phone.
  static const side = 98.0;
  static const smallSide = 82.0;

  /// His wheels' place in his drawing.
  static const wheels = Offset(0.5, 0.9);

  static const headSide = 36.0;
  static const _circle = 24.0;
  static const _circleEdge = 3.0;

  static const _groundWidth = 48.0;
  static const _groundHeight = 28.0;
  static const _ringWidth = 3.0;
  static const _ringGrows = 0.9;

  static const _bumps = 1.5;
  static const _puffSide = 5.0;
  static const _puffs = 3;

  static const _grey = ColorFilter.matrix([
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  /// How far around his point he reaches at the most, in a size of [side].
  static Rect roomOf(Offset at, {required bool rides, required double side}) =>
      rides
      ? Rect.fromLTRB(
          at.dx - side * 0.45,
          at.dy - side * 0.8,
          at.dx + side * 0.45,
          at.dy + side * 0.14,
        )
      : Rect.fromCircle(center: at, radius: _circle + _circleEdge * 2);

  void paint(
    Canvas canvas,
    Offset at, {
    required RiderArt? art,
    required double side,
    required FoxColors colors,
    required bool night,
  }) {
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    if (face case final face?) {
      _paintRiding(canvas, face, art, side, colors, night);
    } else {
      _paintHead(canvas, art, colors);
    }
    canvas.restore();
  }

  Paint get _image => Paint()
    ..filterQuality = FilterQuality.medium
    ..colorFilter = old ? _grey : null;

  /// The ring that goes out from him while his place is a live one: how much
  /// larger it is, and how much of it is seen.
  (double, double)? get _ring {
    final beat = this.beat;
    if (beat == null || old) return null;
    final at = (RiderBeat._of(RiderBeat.ring, beat) / 0.7).clamp(0.0, 1.0);
    final out = FoxMotion.out.transform(at);
    return (1 + _ringGrows * out, 0.4 * (1 - out));
  }

  void _paintRiding(
    Canvas canvas,
    RiderFace face,
    RiderArt? art,
    double side,
    FoxColors colors,
    bool night,
  ) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: _groundWidth,
        height: _groundHeight,
      ),
      Paint()
        ..color = night ? colors.scrim : colors.text.withValues(alpha: 0.24),
    );
    if (_ring case (final size, final seen)) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: _groundWidth * size,
          height: _groundHeight * size,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _ringWidth * size
          ..color = colors.action.withValues(alpha: seen),
      );
    }
    final beat = this.beat;
    if (goes && beat != null) _paintPuffs(canvas, beat, colors);
    if (art == null) return;

    final up = goes && beat != null
        ? math.sin(RiderBeat._of(RiderBeat.bump, beat) * math.pi) * _bumps
        : 0.0;
    canvas
      ..rotate(
        _radians(beat == null ? 0 : leanOf(heading: heading, bend: bend)),
      )
      ..scale(scale * (face.mirrored ? -1 : 1), scale)
      ..translate(-side * wheels.dx, -side * wheels.dy - up);
    _draw(canvas, art._faces[face.index], side);
  }

  void _paintPuffs(Canvas canvas, double beat, FoxColors colors) {
    final back = backOf(heading);
    for (var i = 0; i < _puffs; i++) {
      final at = RiderBeat._of(RiderBeat.puff, beat, i / _puffs);
      final seen = 0.9 * (at < 0.25 ? at / 0.25 : (1 - at) / 0.75);
      final place = Offset(
        back.dx * ui.lerpDouble(26, 52, at)!,
        back.dy * ui.lerpDouble(18, 40, at)! - 3,
      );
      final radius = _puffSide * ui.lerpDouble(0.5, 1.1, at)!;
      canvas
        ..drawCircle(
          place,
          radius,
          Paint()..color = colors.surface.withValues(alpha: seen),
        )
        ..drawCircle(
          place,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = FoxStroke.thin
            ..color = colors.outline.withValues(alpha: seen),
        );
    }
  }

  void _paintHead(Canvas canvas, RiderArt? art, FoxColors colors) {
    if (_ring case (final size, final seen)) {
      canvas.drawCircle(
        Offset.zero,
        (_circle + _circleEdge) * size,
        Paint()..color = colors.action.withValues(alpha: seen),
      );
    }
    canvas
      ..drawCircle(
        Offset.zero,
        _circle + _circleEdge,
        Paint()..color = old ? colors.outline : colors.action,
      )
      ..drawCircle(Offset.zero, _circle, Paint()..color = colors.surface);
    if (art == null) return;
    canvas.translate(-headSide / 2, -headSide / 2);
    _draw(canvas, art._head, headSide);
  }

  void _draw(Canvas canvas, ui.Image image, double side) =>
      canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        Offset.zero & Size.square(side),
        _image,
      );
}
