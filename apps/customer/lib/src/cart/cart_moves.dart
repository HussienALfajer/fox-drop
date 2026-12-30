import 'dart:async';
import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../home/parts.dart' show fromLeft;
import '../home/rolling_digits.dart';
import '../home/spring.dart';

/// A place that goes to the height of [child] with a spring, whatever it holds;
/// null closes it, over what it held last. The first one is there at once.
class Folds extends StatefulWidget {
  const Folds({
    super.key,
    required this.child,
    this.from = Alignment.topCenter,
    this.onClosed,
  });

  final Widget? child;

  /// The side of [child] that stays in its place meanwhile.
  final Alignment from;

  /// It closed for good.
  final VoidCallback? onClosed;

  @override
  State<Folds> createState() => _FoldsState();
}

class _FoldsState extends State<Folds> {
  static final _curve = SpringCurve(FoxMotion.soft);

  /// What it holds, and while it closes what it held.
  late Widget? _held = widget.child;

  @override
  void didUpdateWidget(Folds old) {
    super.didUpdateWidget(old);
    if (widget.child != null) {
      _held = widget.child;
    } else if (old.child != null) {
      // Shut as soon as it opened, it closes without a movement and its end.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && context.size!.height == 0) _rested();
      });
    }
  }

  void _rested() {
    if (!mounted || widget.child != null || _held == null) return;
    setState(() => _held = null);
    widget.onClosed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final shut = widget.child == null;
    final held = IgnorePointer(
      ignoring: shut,
      child: ExcludeSemantics(
        excluding: shut,
        child: Align(
          alignment: widget.from,
          heightFactor: shut ? 0 : 1,
          // As wide as the place, whatever it holds.
          child: switch (_held) {
            null => null,
            final held => SizedBox(width: double.infinity, child: held),
          },
        ),
      ),
    );
    return ClipRect(
      // Open, what is round it is seen too: a focus ring.
      clipBehavior: shut ? Clip.hardEdge : Clip.none,
      child: MediaQuery.disableAnimationsOf(context)
          ? held
          : AnimatedSize(
              duration: _curve.time,
              curve: _curve,
              alignment: widget.from,
              onEnd: _rested,
              child: held,
            ),
    );
  }
}

/// An amount by itself, as `formatMoney` gives it, whose digits roll.
class RollingAmount extends StatelessWidget {
  const RollingAmount(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Semantics(
    label: fromLeft(text),
    child: RollingDigits(text, style: style),
  );
}

/// A [RollingAmount] that may be waited for: [waits] stands in its place
/// meanwhile, and the digits then roll from the last amount to the new one.
class WaitedAmount extends StatefulWidget {
  const WaitedAmount(
    this.text, {
    super.key,
    required this.style,
    required this.waits,
  });

  /// Null while it is on its way.
  final String? text;
  final TextStyle style;
  final Widget waits;

  @override
  State<WaitedAmount> createState() => _WaitedAmountState();
}

class _WaitedAmountState extends State<WaitedAmount> {
  late String? _last = widget.text;

  @override
  void didUpdateWidget(WaitedAmount old) {
    super.didUpdateWidget(old);
    _last = widget.text ?? _last;
  }

  @override
  Widget build(BuildContext context) {
    final waits = widget.text == null;
    return Stack(
      alignment: AlignmentDirectional.centerEnd,
      children: [
        if (_last case final last?)
          Offstage(
            offstage: waits,
            child: RollingAmount(last, style: widget.style),
          ),
        if (waits) widget.waits,
      ],
    );
  }
}

/// [child] answers with one small hop when [on] changes and [hops] says so of
/// what it was.
class Hop<T> extends StatefulWidget {
  const Hop({
    super.key,
    required this.on,
    required this.hops,
    this.least = 0.6,
    required this.child,
  });

  final T on;
  final bool Function(T before) hops;

  /// How small it begins.
  final double least;
  final Widget child;

  @override
  State<Hop<T>> createState() => _HopState<T>();
}

class _HopState<T> extends State<Hop<T>> with SingleTickerProviderStateMixin {
  late final _size = AnimationController.unbounded(vsync: this, value: 1);

  @override
  void didUpdateWidget(Hop<T> old) {
    super.didUpdateWidget(old);
    if (old.on == widget.on ||
        !widget.hops(old.on) ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    unawaited(
      _size.animateWith(
        SpringSimulation(FoxMotion.settle, widget.least, 1, 0, snapToEnd: true),
      ),
    );
  }

  @override
  void dispose() {
    _size.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _size, child: widget.child);
}

/// How far a field that was refused shakes, as [Shakes.far].
const wrongFieldShakes = 6.0;

/// [child] shakes its head as [way] goes from 0 to 1, up to [far] to each side.
class Shakes extends StatelessWidget {
  const Shakes({
    super.key,
    required this.way,
    required this.far,
    required this.child,
  });

  final Animation<double> way;
  final double far;
  final Widget child;

  static const time = Duration(milliseconds: 420);
  static const _times = 3;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: way,
    child: child,
    builder: (context, child) => Transform.translate(
      offset: Offset(
        math.sin(way.value * 2 * math.pi * _times) * far * (1 - way.value),
        0,
      ),
      child: child,
    ),
  );
}
