import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';

import 'spring.dart';

/// Takes a scrolled page or row to a place of its own while it still takes
/// presses: under `ScrollController.animateTo` a second quick press is lost.
/// A finger on it ends the way ([stop], from a [Listener] over it).
class Glide {
  Glide(this._scroll, TickerProvider vsync)
    : _way = AnimationController(vsync: vsync, duration: _curve.time) {
    _way.addListener(_move);
  }

  static final _curve = SpringCurve(FoxMotion.sheet);

  final ScrollController _scroll;
  final AnimationController _way;
  double _from = 0;
  double _to = 0;

  void to(double offset) {
    _from = _scroll.offset;
    _to = offset;
    unawaited(_way.forward(from: 0));
  }

  void jump(double offset) {
    stop();
    _scroll.jumpTo(offset);
  }

  bool get moves => _way.isAnimating;

  /// Whether it is on its way to the very top.
  bool get rises => _way.isAnimating && _to == 0;

  void stop() => _way.stop();

  void dispose() => _way.dispose();

  void _move() {
    if (!_scroll.hasClients) return;
    _scroll.jumpTo(
      lerpDouble(
        _from,
        _to,
        _curve.transform(_way.value),
      )!.clamp(0, _scroll.position.maxScrollExtent),
    );
  }
}
