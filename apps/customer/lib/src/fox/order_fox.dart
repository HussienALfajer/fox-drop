import 'dart:async';
import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'fox.dart';
import 'fox_head.dart';
import 'fox_parts.dart';
import 'in_sight.dart';
import 'loop.dart';
import 'order_motion.dart';

export 'order_motion.dart' show OrderStage;

/// The fox of the running order (docs/brand/README.md, «The one exception, the
/// running order»): he goes on doing what the stage is for as long as it lasts.
/// He fills the square he is given; what flies may leave it.
///
/// Nothing asks for a frame while he is scrolled off the screen, under another
/// screen or in the background. With reduced motion he stands still.
class OrderFox extends StatefulWidget {
  const OrderFox(this.stage, {super.key, this.carries = true});

  final OrderStage stage;

  /// Whether his paper is in his hand. Until it is he waits for it without
  /// moving, so that it lands where he holds it.
  final bool carries;

  /// He is always laid out at this size and only transformed to the size he is
  /// given, as [Fox] is.
  static const _size = 340.0;

  @override
  State<OrderFox> createState() => _OrderFoxState();
}

class _OrderFoxState extends State<OrderFox>
    with SingleTickerProviderStateMixin {
  /// From one stage to the next: he leaves the way the order goes, and the next
  /// one comes after him.
  late final _change = AnimationController.unbounded(vsync: this, value: 1);

  late _Doing _now = _Doing(widget.stage);
  final _leaving = <_Doing>[];

  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) _settle();
  }

  @override
  void didUpdateWidget(OrderFox old) {
    super.didUpdateWidget(old);
    if (old.stage != widget.stage) _turnTo(widget.stage);
  }

  @override
  void dispose() {
    _change.dispose();
    super.dispose();
  }

  void _turnTo(OrderStage stage) {
    // Whoever is on the way leaves from where he is, still doing what he does.
    for (final one in [..._leaving, _now]) {
      one.from = _place(one);
    }
    _leaving.add(_now);
    _now = _Doing(stage);
    if (_still) return _settle();
    unawaited(
      _change
          .animateWith(SpringSimulation(FoxMotion.soft, 0, 1, 0))
          .then((_) => setState(_settle)),
    );
  }

  void _settle() {
    _leaving.clear();
    _change.value = 1;
  }

  /// Where [one] is now, and how much of him is seen.
  ({double dx, double seen}) _place(_Doing one) {
    final x = _change.value;
    final from = one.from;
    if (from == null) {
      return (dx: 0.34 * (1 - x), seen: (x * 2 - 0.5).clamp(0, 1));
    }
    return (
      dx: from.dx + (-0.24 - from.dx) * x,
      seen: from.seen * (1 - x * 2).clamp(0, 1),
    );
  }

  @override
  Widget build(BuildContext context) => InSight(
    builder: (context, inSight) => ExcludeSemantics(
      child: FittedBox(
        child: SizedBox.square(
          dimension: OrderFox._size,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              for (final one in [..._leaving, _now])
                AnimatedBuilder(
                  key: ObjectKey(one),
                  animation: _change,
                  builder: (context, child) {
                    final (:dx, :seen) = _place(one);
                    // smooth: one small fox, once for each stage.
                    return Opacity(
                      opacity: seen,
                      child: Transform.translate(
                        offset: Offset(dx * OrderFox._size, 0),
                        child: child,
                      ),
                    );
                  },
                  child: _Stage(
                    one.stage,
                    goes: !_still && inSight && widget.carries,
                    carries: widget.carries,
                    atRest: _still,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One who is on the way in, or on the way out of [from].
class _Doing {
  _Doing(this.stage);

  final OrderStage stage;
  ({double dx, double seen})? from;
}

/// One stage: its layers, each with its own movement.
class _Stage extends StatefulWidget {
  const _Stage(
    this.stage, {
    required this.goes,
    required this.carries,
    required this.atRest,
  });

  final OrderStage stage;
  final bool goes;
  final bool carries;

  /// He stands as he is drawn; else he stops where he is.
  final bool atRest;

  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> {
  late final _loop = EndlessLoop(widget.stage.length);

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void didUpdateWidget(_Stage old) {
    super.didUpdateWidget(old);
    if (old.goes != widget.goes || old.atRest != widget.atRest) _run();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  void _run() => widget.goes ? _loop.run() : _loop.stop();

  Widget _moved(OrderMove move, Widget child) => AnimatedBuilder(
    animation: _loop,
    builder: (context, child) {
      final pose = widget.atRest ? OrderPose.rest : move.at(_loop.value);
      // smooth: one layer of a small drawing, whole for most of the loop.
      return Opacity(
        opacity: pose.opacity,
        child: Transform(
          origin: move.pivot * OrderFox._size,
          transform:
              Matrix4.translationValues(
                  pose.dx * OrderFox._size,
                  pose.dy * OrderFox._size,
                  0,
                )
                ..rotateZ(pose.turn * math.pi / 180)
                ..scaleByDouble(pose.scale, pose.scale, 1, 1),
          child: child,
        ),
      );
    },
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final stage = widget.stage;
    final night =
        !widget.atRest && Theme.of(context).brightness == Brightness.dark;
    final layers = Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        for (final (name, move) in stage.layers)
          if (name != (widget.atRest ? OrderStage.fill : OrderStage.edge) &&
              (widget.carries || name != OrderStage.paper))
            switch (move) {
              null => FoxLayer(stage.layer(name)),
              final move => _moved(
                move,
                FoxLayer(
                  stage.layer(name),
                  // Bare lines, so at night they take the edge's colour.
                  color: night && name.startsWith('line') ? FoxInk.edge : null,
                ),
              ),
            },
        if (stage == OrderStage.riding && !widget.atRest)
          RepaintBoundary(child: CustomPaint(painter: OrderWheels(_loop))),
      ],
    );
    return switch (stage.whole) {
      null => layers,
      final move => _moved(move, layers),
    };
  }
}

/// The fox's head for the thin bar of the running order, one for each stage.
class OrderHead extends StatelessWidget {
  const OrderHead(this.stage, {super.key});

  final OrderStage stage;

  @override
  Widget build(BuildContext context) => FoxHead(stage.head, size: _largest);

  /// In the bar.
  static const _largest = 41.0;
}
