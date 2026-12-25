import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

import 'fox_scene.dart';

// Every time here is in milliseconds, and every distance a share of his height.

/// Where the whole of him stands: moved, grown evenly and turned in degrees
/// around the ground under him. He is never bent or stretched.
class FoxPose {
  const FoxPose({this.dx = 0, this.dy = 0, this.scale = 1, this.turn = 0});

  final double dx;
  final double dy;
  final double scale;
  final double turn;

  /// This pose with a [share] of [other] on top of it.
  FoxPose plus(FoxPose other, [double share = 1]) => FoxPose(
    dx: dx + other.dx * share,
    dy: dy + other.dy * share,
    scale: scale + (other.scale - 1) * share,
    turn: turn + other.turn * share,
  );

  static FoxPose lerp(FoxPose a, FoxPose b, double t) => FoxPose(
    dx: a.dx + (b.dx - a.dx) * t,
    dy: a.dy + (b.dy - a.dy) * t,
    scale: a.scale + (b.scale - a.scale) * t,
    turn: a.turn + (b.turn - a.turn) * t,
  );
}

/// One short movement of the whole of him, from rest to rest.
enum FoxMove {
  none(0, []),

  /// The number is whole, or he greets the customer.
  ready(460, [
    (0, FoxPose()),
    (0.22, FoxPose(dy: 0.025)),
    (0.55, FoxPose(scale: 1.03)),
    (1, FoxPose()),
  ]),
  cheer(460, [
    (0, FoxPose()),
    (0.22, FoxPose(dy: 0.025)),
    (0.55, FoxPose(scale: 1.07)),
    (1, FoxPose()),
  ]),
  wonder(900, [
    (0, FoxPose()),
    (0.35, FoxPose(dy: 0.015, turn: -2.5)),
    (0.65, FoxPose(dy: 0.015, turn: -2.5)),
    (1, FoxPose()),
  ]),

  /// A mistake, or the same one again.
  shake(420, [
    (0, FoxPose()),
    (0.2, FoxPose(dx: -0.022)),
    (0.4, FoxPose(dx: 0.02)),
    (0.6, FoxPose(dx: -0.014)),
    (0.8, FoxPose(dx: 0.008)),
    (1, FoxPose()),
  ], Curves.easeOut),
  bow(1200, [
    (0, FoxPose()),
    (0.45, FoxPose(dy: 0.03)),
    (0.6, FoxPose(dy: 0.03)),
    (1, FoxPose()),
  ]);

  const FoxMove(this.length, this._frames, [this._curve = Curves.easeInOut]);

  final double length;
  final List<(double, FoxPose)> _frames;
  final Curve _curve;

  FoxPose at(double ms) {
    if (ms <= 0 || ms >= length) return const FoxPose();
    final t = _curve.transform(ms / length);
    final next = _frames.indexWhere((frame) => frame.$1 >= t);
    if (next <= 0) return const FoxPose();
    final (from, a) = _frames[next - 1];
    final (to, b) = _frames[next];
    return FoxPose.lerp(a, b, (t - from) / (to - from));
  }
}

/// How a drawing takes the stage.
enum FoxEntrance {
  /// He was standing there already.
  inPlace(from: 0, start: 0),

  /// He is the first to come.
  rise(from: 160, start: 520),

  /// Another drawing leaves before him.
  change(from: 300, start: 520);

  const FoxEntrance({required this.from, required this.start});

  /// When he begins to rise, and when he does what he came to do.
  final double from;
  final double start;
}

/// All that moves for one thing that happened.
class FoxAct {
  FoxAct.arrive(FoxScene scene, FoxEntrance entrance)
    : this._(
        scene.arrival,
        entrance,
        scene.held == 0 ? 0 : _heldFrom + scene.held,
      );

  /// A movement of the whole of him, with all he holds in place.
  FoxAct.of(FoxMove move) : this._(move, FoxEntrance.inPlace, null);

  FoxAct._(this._move, this._entrance, this._held);

  /// How long a drawing takes to leave.
  static const leave = 320.0;
  static const _heldFrom = 120.0;
  static const _risen = 900.0;
  static const _below = 1.15;
  static const _falling = Cubic(0.5, 0, 0.8, 0.4);

  final FoxMove _move;
  final FoxEntrance _entrance;
  final double? _held;

  late final double length = [
    // A scene where nothing acts still takes a frame, to be seen at rest.
    1.0,
    _entrance.start + _move.length,
    _entrance.start + (_held ?? 0),
    if (_entrance != FoxEntrance.inPlace) _entrance.from + _risen,
  ].reduce(math.max);

  FoxPose pose(double ms) {
    if (ms >= length) return const FoxPose();
    final move = _move.at(ms - _entrance.start);
    if (_entrance == FoxEntrance.inPlace) return move;
    final up = foxSpring(FoxMotion.sheet, ms - _entrance.from);
    return FoxPose(
      dx: move.dx,
      dy: move.dy + _below * (1 - up),
      scale: move.scale,
      turn: move.turn,
    );
  }

  /// How far down the drawing before this one has gone.
  double leaving(double ms) =>
      _below * _falling.transform((ms / leave).clamp(0, 1));

  /// How long the things he holds have been moving; endless once they rest.
  double held(double ms) => _held == null || ms >= length
      ? double.infinity
      : ms - _entrance.start - _heldFrom;
}

/// Where a spring from 0 to 1 is after [ms].
double foxSpring(SpringDescription spring, double ms) {
  if (ms <= 0) return 0;
  if (ms == double.infinity) return 1;
  return SpringSimulation(spring, 0, 1, 0).x(ms / 1000);
}
