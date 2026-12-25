import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:vector_graphics/vector_graphics.dart';

import 'fox_motion.dart';
import 'fox_parts.dart';
import 'fox_scene.dart';

/// The fox of the sign-in (docs/brand/README.md, «How the fox moves»). He fills
/// the square he is given and moves outside it when he enters and leaves, from
/// below: the screen covers or clips what is under his ground.
class Fox extends StatefulWidget {
  const Fox({
    super.key,
    required this.scene,
    this.typed = '',
    this.of = 9,
    this.refusals = 0,
  });

  final FoxScene scene;

  /// The digits typed so far, and how many a whole number or code has.
  final String typed;
  final int of;

  /// Counts the mistakes: when it grows while the scene stays, the same mistake
  /// was made again.
  final int refusals;

  @visibleForTesting
  static const bodyKey = ValueKey('body');
  @visibleForTesting
  static const drawingKey = ValueKey('drawing');
  @visibleForTesting
  static const shutKey = ValueKey('shut');

  /// He is always laid out at this size and only transformed to the size he is
  /// given: each layout size would cost a new picture of about 230 shapes.
  static const _size = 340.0;

  @override
  State<Fox> createState() => _FoxState();
}

class _FoxState extends State<Fox> with TickerProviderStateMixin {
  /// Milliseconds since what happened last, and since the last digit.
  late final _clock = AnimationController.unbounded(vsync: this);
  late final _touch = AnimationController.unbounded(
    vsync: this,
    value: FoxTypedPainter.touchLength,
  );
  late final _held = _clock.drive(_HeldTime(() => _act));

  late FoxAct _act;
  bool _started = false;
  bool _still = false;

  /// The one leaving the stage, with what was typed.
  Fox? _old;

  /// What was left of a movement that another one cut short.
  FoxPose _cut = const FoxPose();

  @override
  void initState() {
    super.initState();
    _clock.addStatusListener((status) {
      if (status.isCompleted) {
        setState(() {
          _old = null;
          _cut = const FoxPose();
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      _run(FoxAct.arrive(widget.scene, FoxEntrance.rise));
    } else if (_still && _clock.isAnimating) {
      _run(_act);
    }
  }

  @override
  void didUpdateWidget(Fox old) {
    super.didUpdateWidget(old);
    final grew = widget.typed.length - old.typed.length;
    if (old.scene != widget.scene) {
      final inPlace = widget.scene.standsLike(old.scene);
      if (!inPlace) _old = old;
      _run(
        FoxAct.arrive(
          widget.scene,
          inPlace ? FoxEntrance.inPlace : FoxEntrance.change,
        ),
        from: inPlace ? _pose : const FoxPose(),
      );
    } else if (widget.refusals > old.refusals) {
      _run(FoxAct.of(FoxMove.shake), from: _pose);
    } else if (grew > 0 &&
        widget.scene == FoxScene.numberAsk &&
        widget.typed.length == widget.of) {
      _run(FoxAct.of(FoxMove.ready), from: _pose);
    }
    if (grew == 1 && old.scene == widget.scene && !_still) {
      _play(_touch, FoxTypedPainter.touchLength);
    } else if (grew != 0) {
      _touch.value = FoxTypedPainter.touchLength;
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _touch.dispose();
    super.dispose();
  }

  void _run(FoxAct act, {FoxPose from = const FoxPose()}) {
    _act = act;
    if (_still) {
      _old = null;
      _cut = const FoxPose();
      _clock.value = act.length;
    } else {
      _cut = from;
      _play(_clock, act.length);
    }
  }

  void _play(AnimationController clock, double length) {
    clock.value = 0;
    unawaited(
      clock.animateTo(
        length,
        duration: Duration(microseconds: (length * 1000).round()),
      ),
    );
  }

  /// Where he stands now. A movement cut short by another melts into it, so he
  /// never jumps.
  FoxPose get _pose {
    final pose = _act.pose(_clock.value);
    final left = 1 - (_clock.value / 160).clamp(0.0, 1.0);
    if (left == 0) return pose;
    return FoxPose(
      dx: pose.dx + _cut.dx * left,
      dy: pose.dy + _cut.dy * left,
      scale: pose.scale + (_cut.scale - 1) * left,
      turn: pose.turn + _cut.turn * left,
    );
  }

  static Matrix4 _place(FoxPose pose) =>
      Matrix4.translationValues(pose.dx * Fox._size, pose.dy * Fox._size, 0)
        ..rotateZ(pose.turn * math.pi / 180)
        ..scaleByDouble(pose.scale, pose.scale, 1, 1);

  @override
  Widget build(BuildContext context) {
    final old = _old;
    return ExcludeSemantics(
      child: FittedBox(
        child: SizedBox.square(
          dimension: Fox._size,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              if (old != null)
                AnimatedBuilder(
                  key: ValueKey(('leaving', old.scene)),
                  animation: _clock,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, _act.leaving(_clock.value) * Fox._size),
                    child: child,
                  ),
                  child: _Drawing(old.scene, typed: old.typed, of: old.of),
                ),
              AnimatedBuilder(
                key: const ValueKey('stage'),
                animation: _clock,
                builder: (context, child) => Transform(
                  key: Fox.bodyKey,
                  alignment: Alignment.bottomCenter,
                  transform: _place(_pose),
                  child: child,
                ),
                child: _Blinking(
                  scene: widget.scene,
                  still: _still,
                  child: _Drawing(
                    key: ValueKey(widget.scene),
                    widget.scene,
                    typed: widget.typed,
                    of: widget.of,
                    held: _held,
                    touch: _touch,
                    drawingKey: Fox.drawingKey,
                  ),
                ),
              ),
              // What he can change to in place is read ahead, so he never
              // leaves an empty stage. The others have the time to come.
              if (!_clock.isAnimating)
                for (final next in FoxScene.values)
                  if (next != widget.scene && next.standsLike(widget.scene))
                    Offstage(
                      key: ValueKey(('ahead', next)),
                      child: _Drawing(next, typed: '', of: widget.of),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeldTime extends Animatable<double> {
  _HeldTime(this._act);

  final FoxAct Function() _act;

  @override
  double transform(double t) => _act().held(t);
}

/// One scene: the drawing, what he holds, and what follows the digits. Each
/// layer is painted once and then only moved.
class _Drawing extends StatelessWidget {
  const _Drawing(
    this.scene, {
    super.key,
    required this.typed,
    required this.of,
    this.held,
    this.touch,
    this.drawingKey,
  });

  final FoxScene scene;
  final String typed;
  final int of;
  final Animation<double>? held;
  final Animation<double>? touch;
  final Key? drawingKey;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    fit: StackFit.expand,
    children: [
      _Layer(scene.drawing, key: drawingKey),
      for (final part in scene.parts)
        AnimatedBuilder(
          animation: held ?? kAlwaysCompleteAnimation,
          builder: (context, child) {
            final at = foxPartAt(part, held?.value ?? double.infinity);
            return Opacity(
              opacity: at.opacity,
              child: Transform(
                origin: Offset(part.x, part.y) * (Fox._size / 1024),
                transform: Matrix4.rotationZ(at.turns * 2 * math.pi)
                  ..scaleByDouble(at.scale, at.scale, 1, 1),
                child: child,
              ),
            );
          },
          child: _Layer(scene.layer(part)),
        ),
      RepaintBoundary(
        child: CustomPaint(
          painter: FoxTypedPainter(
            scene: scene,
            typed: typed,
            of: of,
            held: held,
            touch: touch,
          ),
        ),
      ),
    ],
  );
}

class _Layer extends StatelessWidget {
  const _Layer(this.asset, {super.key});

  final String asset;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: VectorGraphic(
      loader: AssetBytesLoader(asset),
      width: Fox._size,
      height: Fox._size,
      excludeFromSemantics: true,
    ),
  );
}

/// Shuts his eyes now and then, by a timer: between two blinks nothing asks for
/// a frame. It stops while his screen or the app is hidden.
class _Blinking extends StatefulWidget {
  const _Blinking({
    required this.scene,
    required this.still,
    required this.child,
  });

  final FoxScene scene;
  final bool still;
  final Widget child;

  @override
  State<_Blinking> createState() => _BlinkingState();
}

class _BlinkingState extends State<_Blinking> {
  static const _rests = [2200, 4300, 3400, 5200];
  static const _between = 110;

  late final AppLifecycleListener _app;
  Timer? _timer;
  bool _shut = false;
  bool _hidden = false;
  int _beat = 0;

  @override
  void initState() {
    super.initState();
    _app = AppLifecycleListener(
      onHide: () => _show(hidden: true),
      onShow: () => _show(hidden: false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(_Blinking old) {
    super.didUpdateWidget(old);
    if (old.scene != widget.scene || old.still != widget.still) _start();
  }

  @override
  void dispose() {
    _app.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _show({required bool hidden}) {
    _hidden = hidden;
    setState(_start);
  }

  /// Opens his eyes and waits for the next blink.
  void _start() {
    _timer?.cancel();
    _shut = false;
    if (widget.still || _hidden || !TickerMode.valuesOf(context).enabled) {
      return;
    }
    // A tired fox blinks slowly.
    final shut = widget.scene == FoxScene.codeAttemptsSpent ? 240 : 130;
    final beat = _beat++ % _rests.length;
    _next([
      _rests[beat],
      shut,
      if (beat == 2) ...[_between, shut],
    ]);
  }

  /// Waits out the first of [steps], then turns his eyes and goes on.
  void _next(List<int> steps) {
    if (steps.isEmpty) return _start();
    _timer = Timer(
      Duration(milliseconds: steps.first),
      () => setState(() {
        _shut = !_shut;
        _next(steps.sublist(1));
      }),
    );
  }

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    fit: StackFit.expand,
    children: [
      widget.child,
      // Kept while his eyes are open, so the first blink finds it read.
      Visibility(
        key: Fox.shutKey,
        visible: _shut,
        maintainState: true,
        child: _Layer(widget.scene.eyesShut, key: ValueKey(widget.scene)),
      ),
    ],
  );
}
