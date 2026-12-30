import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'fox_head.dart';

// Distances are shares of the drawing's side, and times shares of one loop.

/// The stages of a running order on the home, with what moves in each. Its
/// layers are written by `scripts/fox-layers.mjs`, and lie here from the lowest
/// to the highest.
enum OrderStage {
  /// The restaurant has not answered: his paper floats.
  waiting(
    'waiting',
    head: FoxFace.smile,
    length: Duration(milliseconds: 3200),
    layers: [(edge, null), ('fox', _nod), (paper, _paper)],
  ),

  /// He tosses the food in the pan.
  cooking(
    'cooking',
    head: FoxFace.cooking,
    length: Duration(seconds: 2),
    layers: [
      ('skewer-edge', _skewer),
      ('onion-edge', _onion),
      ('carrot-edge', _carrot),
      ('steam-edge', _steam),
      ('pan', _pan),
      ('fox', _cook),
      ('steam', _steam),
      ('carrot', _carrot),
      ('onion', _onion),
      ('skewer', _skewer),
      ('pan-wall', _pan),
    ],
  ),

  /// He bounces with the bag. The sparks come out from behind him.
  ready(
    'ready',
    head: FoxFace.delivering,
    length: Duration(milliseconds: 2400),
    layers: [(edge, null), ('sparks', _sparks), ('fox', _cheer)],
  ),

  /// He rides. Two bounces, and one turn of the wheels.
  riding(
    'riding',
    head: FoxFace.riding,
    length: Duration(milliseconds: 1120),
    whole: _ride,
    layers: [
      ('fox', null),
      (edge, null),
      ('line-1', _wind),
      ('line-2', _laterWind),
    ],
  ),

  /// He rings the bell.
  atDoor(
    'at-door',
    head: FoxFace.happy,
    length: Duration(milliseconds: 2800),
    layers: [
      (edge, null),
      (fill, null),
      ('door', null),
      ('fox', _press),
      ('ring', _ring),
    ],
  );

  const OrderStage(
    this._file, {
    required this.head,
    required this.length,
    required this.layers,
    this.whole,
  });

  /// The cream edge as it is drawn. It is shown only while he stands still:
  /// what moves has an edge of its own, and what flies behind him has none.
  static const edge = 'edge';

  /// What closes a hole of that edge while he moves over it, and only then.
  static const fill = 'fill';

  /// What he holds while he is [waiting].
  static const paper = 'paper';

  final String _file;
  final FoxFace head;

  /// How long one loop takes.
  final Duration length;
  final List<(String, OrderMove?)> layers;

  /// How all of them move together.
  final OrderMove? whole;

  String layer(String name) => 'assets/fox/order-$_file-$name.svg';
}

/// Where a layer stands: moved, turned in degrees, grown and faded.
@immutable
class OrderPose {
  const OrderPose(this.dx, this.dy, this.turn, this.scale, this.opacity);

  /// As it is drawn.
  static const rest = OrderPose(0, 0, 0, 1, 1);

  final double dx;
  final double dy;
  final double turn;
  final double scale;
  final double opacity;
}

/// A moment of a loop. What it leaves out is not held there: it goes on from
/// the moment before to the one after that name it.
class OrderBeat {
  const OrderBeat(
    this.at, {
    this.by,
    this.turn,
    this.scale,
    this.opacity,
    this.curve = Curves.ease,
  });

  final double at;

  /// How far it is moved.
  final (double, double)? by;
  final double? turn;
  final double? scale;
  final double? opacity;

  /// How it goes on from here.
  final Curve curve;
}

/// What one layer does, over and over.
class OrderMove {
  const OrderMove(
    this.beats, {
    this.pivot = const Offset(0.5, 0.96),
    this.times = 1,
    this.ahead = 0,
  });

  final List<OrderBeat> beats;

  /// The point it turns and grows around.
  final Offset pivot;

  /// How often it happens in one loop, and by what share of itself it runs ahead.
  final int times;
  final double ahead;

  OrderPose at(double loop) {
    final t = (loop * times + ahead) % 1;
    return OrderPose(
      _at(t, 0, (beat) => beat.by?.$1),
      _at(t, 0, (beat) => beat.by?.$2),
      _at(t, 0, (beat) => beat.turn),
      _at(t, 1, (beat) => beat.scale),
      _at(t, 1, (beat) => beat.opacity),
    );
  }

  double _at(double t, double rest, double? Function(OrderBeat) of) {
    OrderBeat? before;
    for (final beat in beats) {
      final value = of(beat);
      if (value == null) continue;
      if (beat.at > t && before != null) {
        final from = of(before)!;
        final share = (t - before.at) / (beat.at - before.at);
        return from + (value - from) * before.curve.transform(share);
      }
      before = beat;
    }
    return before == null ? rest : of(before)!;
  }
}

const _nod = OrderMove([
  OrderBeat(0, turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.3, turn: -1.4, curve: Curves.easeInOut),
  OrderBeat(0.7, turn: 1, curve: Curves.easeInOut),
  OrderBeat(1, turn: 0),
]);

const _paper = OrderMove(pivot: Offset(0.74, 0.29), [
  OrderBeat(0, by: (0, 0), turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.25, by: (0, -0.034), turn: -5, curve: Curves.easeInOut),
  OrderBeat(0.5, by: (0, -0.006), turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.75, by: (0, -0.034), turn: 5, curve: Curves.easeInOut),
  OrderBeat(1, by: (0, 0), turn: 0),
]);

const _cook = OrderMove([
  OrderBeat(0, turn: 0),
  OrderBeat(0.26, turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.36, turn: 0.8),
  OrderBeat(0.47, turn: -1.8),
  OrderBeat(0.66, turn: 0),
  OrderBeat(1, turn: 0),
]);

/// It turns about his hand.
const _pan = OrderMove(pivot: Offset(0.65, 0.516), [
  OrderBeat(0, turn: 0),
  OrderBeat(0.24, turn: 0, curve: Curves.easeOut),
  OrderBeat(0.36, turn: 6, curve: Curves.easeIn),
  OrderBeat(0.47, turn: -10, curve: Curves.easeOut),
  OrderBeat(0.64, turn: 2),
  OrderBeat(0.78, turn: 0),
  OrderBeat(1, turn: 0),
]);

const _fall = Cubic(0.5, 0, 0.9, 0.6);
const _fly = Cubic(0.15, 0.6, 0.5, 1);

const _carrot = OrderMove(pivot: Offset(0.717, 0.355), [
  OrderBeat(0, by: (0, 0), turn: 0, curve: _fall),
  OrderBeat(0.27, by: (0.052, 0.07), turn: 60),
  OrderBeat(0.36, by: (0.052, 0.09), turn: 70, curve: Curves.easeIn),
  OrderBeat(0.46, by: (0.046, 0.03), turn: 130, curve: _fly),
  OrderBeat(0.8, by: (0.006, -0.016), turn: 310, curve: Curves.easeInOut),
  OrderBeat(1, by: (0, 0), turn: 360),
]);

const _onion = OrderMove(pivot: Offset(0.837, 0.286), [
  OrderBeat(0, by: (0, 0), turn: 0, curve: _fall),
  OrderBeat(0.26, by: (-0.006, 0.12), turn: 40),
  OrderBeat(0.36, by: (-0.006, 0.144), turn: 50, curve: Curves.easeIn),
  OrderBeat(0.46, by: (-0.004, 0.056), turn: 110, curve: _fly),
  OrderBeat(0.82, by: (0, -0.014), turn: 316, curve: Curves.easeInOut),
  OrderBeat(1, by: (0, 0), turn: 360),
]);

const _skewer = OrderMove(pivot: Offset(0.706, 0.172), [
  OrderBeat(0, by: (0, 0), turn: 0, curve: _fall),
  OrderBeat(0.3, by: (0.076, 0.19), turn: 24),
  OrderBeat(0.37, by: (0.076, 0.214), turn: 26, curve: Curves.easeIn),
  OrderBeat(0.47, by: (0.076, 0.12), turn: 90, curve: _fly),
  OrderBeat(0.84, by: (0, -0.008), turn: 322, curve: Curves.easeInOut),
  OrderBeat(1, by: (0, 0), turn: 360),
]);

const _steam = OrderMove(pivot: Offset(0.85, 0.2), [
  OrderBeat(0, by: (0, 0), scale: 1, opacity: 1),
  OrderBeat(0.22, by: (0.01, -0.04), scale: 1.12, opacity: 0),
  OrderBeat(0.4, by: (-0.01, 0.12), scale: 0.5, opacity: 0),
  OrderBeat(0.7, opacity: 1),
  OrderBeat(1, by: (0, 0), scale: 1, opacity: 1),
]);

const _cheer = OrderMove([
  OrderBeat(0, by: (0, 0), turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.08, by: (0, 0), curve: Curves.easeOut),
  OrderBeat(0.22, by: (0, -0.036), turn: 1.4, curve: Curves.easeIn),
  OrderBeat(0.36, by: (0, 0), turn: 0),
  OrderBeat(0.52, by: (0, 0), turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.74, turn: -1.6, curve: Curves.easeInOut),
  OrderBeat(1, by: (0, 0), turn: 0),
]);

const _sparks = OrderMove(pivot: Offset(0.64, 0.5), [
  OrderBeat(0, by: (0, 0), scale: 1, opacity: 1, curve: Curves.easeInOut),
  OrderBeat(0.12, scale: 0.7, opacity: 0.2),
  OrderBeat(0.24, by: (0.014, -0.036), scale: 1.16, opacity: 1),
  OrderBeat(0.4, by: (0, 0), scale: 1, opacity: 1, curve: Curves.easeInOut),
  OrderBeat(0.62, scale: 0.86, opacity: 0.55),
  OrderBeat(0.78, scale: 1.06, opacity: 1),
  OrderBeat(1, by: (0, 0), scale: 1, opacity: 1),
]);

const _ride = OrderMove(pivot: Offset(0.4, 0.96), times: 2, [
  OrderBeat(0, by: (0, 0), turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.3, by: (0, -0.011), turn: 0.5, curve: Curves.easeInOut),
  OrderBeat(0.62, by: (0, 0.002), turn: -0.3, curve: Curves.easeInOut),
  OrderBeat(1, by: (0, 0), turn: 0),
]);

/// A line falls behind him, fades, and comes again.
const _windBeats = [
  OrderBeat(0, by: (0, 0), opacity: 1),
  OrderBeat(0.55, by: (0.09, 0), opacity: 0),
  OrderBeat(0.56, by: (-0.05, 0), opacity: 0),
  OrderBeat(1, by: (0, 0), opacity: 1),
];
const _wind = OrderMove(_windBeats, times: 2);
const _laterWind = OrderMove(_windBeats, times: 2, ahead: 0.5);

/// He leans to the bell twice, then waits.
const _press = OrderMove(pivot: Offset(0.42, 0.94), [
  OrderBeat(0, turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.1, turn: -2.4, curve: Curves.easeIn),
  OrderBeat(0.17, turn: 0, curve: Curves.easeOut),
  OrderBeat(0.25, turn: -2, curve: Curves.easeIn),
  OrderBeat(0.32, turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.62, turn: 0, curve: Curves.easeInOut),
  OrderBeat(0.82, turn: -1.2),
  OrderBeat(1, turn: 0),
]);

const _ring = OrderMove(pivot: Offset(0.58, 0.37), [
  OrderBeat(0, scale: 1, opacity: 1),
  OrderBeat(0.08, scale: 0.8, opacity: 0.35),
  OrderBeat(0.15, scale: 0.8, opacity: 0.35),
  OrderBeat(0.2, scale: 1.15, opacity: 1),
  OrderBeat(0.26, scale: 0.8, opacity: 0.35),
  OrderBeat(0.3, scale: 0.8, opacity: 0.35),
  OrderBeat(0.36, scale: 1.2, opacity: 1),
  OrderBeat(0.44, scale: 0.95),
  OrderBeat(0.52, scale: 1.12),
  OrderBeat(0.6, scale: 1, opacity: 1),
  OrderBeat(1, scale: 1, opacity: 1),
]);

/// His wheels are round, so marks on the tyre and on the white ring show them
/// turning, behind the fork and the guard. At rest there are none.
class OrderWheels extends CustomPainter {
  OrderWheels(this.loop) : super(repaint: loop);

  final ValueListenable<double> loop;

  static const _frame = 552.0;
  static final _wheels = [
    (
      const Offset(122, 480),
      _sight(const [
        (0.12, 0.81),
        (0.203, 0.81),
        (0.215, 0.85),
        (0.212, 0.877),
        (0.234, 0.888),
        (0.254, 0.866),
        (0.272, 0.82),
        (0.312, 0.844),
        (0.312, 0.97),
        (0.12, 0.97),
      ]),
    ),
    (
      const Offset(357, 482),
      _sight(const [
        (0.676, 0.836),
        (0.745, 0.836),
        (0.745, 0.97),
        (0.56, 0.97),
        (0.589, 0.907),
        (0.625, 0.904),
        (0.67, 0.888),
        (0.676, 0.87),
      ]),
    ),
  ];

  /// The part of a wheel that is not behind anything.
  static Path _sight(List<(double, double)> points) => Path()
    ..addPolygon([for (final (x, y) in points) Offset(x, y) * _frame], true);

  @override
  void paint(Canvas canvas, Size size) {
    final tyre = Paint()
      ..color = const Color(0xFF5A86D6)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4.5;
    final ring = Paint()
      ..color = const Color(0xFF174AA0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.scale(size.width / _frame);
    for (final (centre, sight) in _wheels) {
      canvas
        ..save()
        ..clipPath(sight)
        ..translate(centre.dx, centre.dy)
        // He rides to the left.
        ..rotate(-2 * math.pi * loop.value);
      for (var mark = 0; mark < 6; mark++) {
        canvas.drawLine(const Offset(0, 36), const Offset(0, 44), tyre);
        if (mark.isEven) {
          canvas.drawLine(const Offset(0, 21), const Offset(0, 26), ring);
        }
        canvas.rotate(math.pi / 3);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(OrderWheels old) => old.loop != loop;
}
