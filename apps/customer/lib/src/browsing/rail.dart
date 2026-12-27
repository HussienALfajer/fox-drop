import 'package:core_ui/core_ui.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// A row that goes sideways and rests with one of its parts at the start of the
/// screen: each part begins [step] after the one before it.
class RailPhysics extends ScrollPhysics {
  const RailPhysics({required this.step, super.parent});

  final double step;

  @override
  RailPhysics applyTo(ScrollPhysics? ancestor) =>
      RailPhysics(step: step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final tolerance = toleranceFor(position);
    // Past an end, the platform's own way back.
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final free = FrictionSimulation(0.135, position.pixels, velocity).finalX;
    final rest = velocity.abs() < tolerance.velocity ? position.pixels : free;
    final target = ((rest / step).roundToDouble() * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      FoxMotion.sheet,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
