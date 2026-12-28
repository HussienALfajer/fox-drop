import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// A movement without an end, from 0 to 1 and again, at about 60 pictures a
/// second also on a screen of 120: it would keep the phone at work for as long
/// as it is seen (docs/performance/customer-app.md, problem 8).
class EndlessLoop extends ChangeNotifier implements ValueListenable<double> {
  EndlessLoop(this.length);

  /// The time from 0 to 1.
  final Duration length;

  /// Longer than a refresh of a 120 Hz screen and shorter than one of a 60 Hz
  /// screen, so each step falls on a refresh: every second one, or every one.
  static const _rest = Duration(milliseconds: 10);

  double _value = 0;
  bool _runs = false;
  Duration? _last;
  Timer? _wait;
  int? _frame;

  @override
  double get value => _value;

  /// Goes on from where it stopped.
  void run() {
    if (_runs) return;
    _runs = true;
    _ask();
  }

  void stop() {
    _runs = false;
    _last = null;
    _wait?.cancel();
    if (_frame case final frame?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(frame);
      _frame = null;
    }
  }

  void _ask() =>
      _frame = SchedulerBinding.instance.scheduleFrameCallback(_step);

  void _step(Duration now) {
    _frame = null;
    if (_last case final last?) {
      _value =
          (_value + (now - last).inMicroseconds / length.inMicroseconds) % 1;
      notifyListeners();
    }
    _last = now;
    _wait = Timer(_rest, _ask);
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
