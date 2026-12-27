import 'dart:async';
import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'fox.dart';
import 'fox_parts.dart';
import 'order_motion.dart';

export 'order_motion.dart' show OrderStage;

/// The fox of the running order (docs/brand/README.md, «The one exception, the
/// running order»): he goes on doing what the stage is for as long as it lasts.
/// He fills the square he is given; what flies may leave it.
///
/// Nothing asks for a frame while he is scrolled off the screen, under another
/// screen or in the background. With reduced motion he stands still.
class OrderFox extends StatefulWidget {
  const OrderFox(this.stage, {super.key});

  final OrderStage stage;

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
  late final AppLifecycleListener _app;

  late _Doing _now = _Doing(widget.stage);
  final _leaving = <_Doing>[];

  final _scrolls = <ScrollableState>[];
  bool _still = false;
  bool _hidden = false;
  bool _inSight = true;
  bool _looking = false;

  @override
  void initState() {
    super.initState();
    _app = AppLifecycleListener(
      onHide: () => setState(() => _hidden = true),
      onShow: () => setState(() => _hidden = false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) _settle();
    _followScrolls();
    _look();
  }

  @override
  void didUpdateWidget(OrderFox old) {
    super.didUpdateWidget(old);
    if (old.stage != widget.stage) _turnTo(widget.stage);
    _look();
  }

  @override
  void dispose() {
    for (final scroll in _scrolls) {
      scroll.position.removeListener(_look);
    }
    _app.dispose();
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

  /// He listens to every list he is in, one inside another.
  void _followScrolls() {
    for (final scroll in _scrolls) {
      scroll.position.removeListener(_look);
    }
    _scrolls.clear();
    for (
      var scroll = Scrollable.maybeOf(context);
      scroll != null;
      scroll = Scrollable.maybeOf(scroll.context)
    ) {
      _scrolls.add(scroll);
      scroll.position.addListener(_look);
    }
  }

  /// Looks, once this frame has its layout, whether any of him is in sight.
  void _look() {
    if (_looking || _scrolls.isEmpty) return;
    _looking = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _looking = false;
      if (!mounted) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final inSight = _scrolls.every((scroll) {
        final port = scroll.context.findRenderObject();
        if (port is! RenderBox || !port.hasSize) return true;
        return MatrixUtils.transformRect(
          box.getTransformTo(port),
          Offset.zero & box.size,
        ).overlaps(Offset.zero & port.size);
      });
      if (inSight != _inSight) setState(() => _inSight = inSight);
    });
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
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
                  goes: !_still && !_hidden && _inSight,
                  atRest: _still,
                ),
              ),
          ],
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
  const _Stage(this.stage, {required this.goes, required this.atRest});

  final OrderStage stage;
  final bool goes;

  /// He stands as he is drawn; else he stops where he is.
  final bool atRest;

  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: widget.stage.length,
  );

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

  void _run() {
    if (widget.goes) {
      unawaited(_loop.repeat());
    } else {
      _loop.stop();
      if (widget.atRest) _loop.value = 0;
    }
  }

  Widget _moved(OrderMove move, Widget child) => AnimatedBuilder(
    animation: _loop,
    builder: (context, child) {
      final pose = widget.atRest ? OrderPose.rest : move.at(_loop.value);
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
    if (stage.awaited) return const SizedBox.expand();
    final night =
        !widget.atRest && Theme.of(context).brightness == Brightness.dark;
    final layers = Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        for (final (name, move) in stage.layers)
          if (name != (widget.atRest ? OrderStage.fill : OrderStage.edge))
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
  Widget build(BuildContext context) => FittedBox(
    child: SizedBox.square(
      dimension: OrderFox._size,
      child: FoxLayer('assets/fox/head-${stage.head}.svg'),
    ),
  );
}
