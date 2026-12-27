import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// A spring of `FoxMotion` as a curve from 0 to 1, for what is moved by a
/// curve; [time] is how long it takes to rest.
class SpringCurve extends Curve {
  SpringCurve(SpringDescription spring)
    : _spring = SpringSimulation(spring, 0, 1, 0, snapToEnd: true),
      time = _rest(spring);

  final SpringSimulation _spring;
  final Duration time;

  /// Until it is within a thousandth of its end.
  static Duration _rest(SpringDescription spring) {
    final fades = spring.damping / (2 * spring.mass);
    return Duration(microseconds: (math.log(1000) / fades * 1e6).round());
  }

  @override
  double transformInternal(double t) =>
      _spring.x(t * time.inMicroseconds / Duration.microsecondsPerSecond);
}

/// [value]'s share of the way from [start] to [start] + [length], in 0 to 1.
double share(double value, double start, double length) =>
    ((value - start) / length).clamp(0, 1);
