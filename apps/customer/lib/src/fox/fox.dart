import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

import 'fox_board.dart';
import 'fox_motion.dart';
import 'fox_parts.dart';
import 'fox_scene.dart';

/// The fox of a screen (docs/brand/README.md, «How the fox moves»). He fills
/// the square he is given and moves outside it when he enters and leaves, from
/// below: the screen covers or clips what is under his ground.
class Fox extends StatefulWidget {
  const Fox({
    super.key,
    required this.scene,
    this.typed = '',
    this.of = 9,
    this.refusals = 0,
    this.board,
  });

  final FoxScene scene;

  /// What his board says, in a scene that has one.
  final FoxBoard? board;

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

  /// What part of his drawing's size he is when shown [width] wide, for
  /// `DrawnAt`.
  static double partAt(double width) => width / _size;

  /// Below this height his board has room for one line alone.
  static const _twoLines = 130.0;

  @override
  State<Fox> createState() => _FoxState();
}

class _FoxState extends State<Fox> with TickerProviderStateMixin {
  // These run apart, so none cuts another short: a drawing taking the stage,
  // what he does where he stands, and the things he holds, which move once when
  // the scene comes. The clocks count milliseconds from the start of each, and
  // from the last digit.
  late final _stageClock = AnimationController.unbounded(vsync: this);
  late final _placeClock = AnimationController.unbounded(vsync: this, value: 1);
  late final _heldClock = AnimationController.unbounded(vsync: this);
  late final _touch = AnimationController.unbounded(
    vsync: this,
    value: FoxTypedPainter.touchLength,
  );
  late final _moves = Listenable.merge([_stageClock, _placeClock]);

  late FoxAct _stage;
  FoxAct _place = FoxAct.of(FoxMove.none);

  /// How the scene came, for the things he holds, and their time.
  late FoxAct _arrival;
  late Animation<double> _held;
  bool _started = false;
  bool _still = false;

  /// The one leaving the stage, with what was typed, and where he was then.
  Fox? _old;
  FoxPose _oldFrom = const FoxPose();

  /// What was left of a movement in his place that another one cut short.
  FoxPose _cut = const FoxPose();

  @override
  void initState() {
    super.initState();
    _stageClock.addStatusListener((status) {
      if (status.isCompleted && _old != null) setState(() => _old = null);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      _takeStage(FoxEntrance.rise);
    } else if (_still) {
      _old = null;
      _stageClock.value = _stage.length;
      _placeClock.value = _place.length;
      _heldClock.value = _arrival.length;
      _touch.value = FoxTypedPainter.touchLength;
    }
  }

  @override
  void didUpdateWidget(Fox old) {
    super.didUpdateWidget(old);
    final grew = widget.typed.length - old.typed.length;
    if (old.scene != widget.scene) {
      if (widget.scene.standsLike(old.scene)) {
        final act = FoxAct.arrive(widget.scene, FoxEntrance.inPlace);
        _move(act);
        _hold(act);
      } else {
        _leave(old);
        _takeStage(FoxEntrance.change);
      }
    } else if (widget.refusals > old.refusals) {
      _move(FoxAct.of(FoxMove.shake));
    } else if (grew > 0 &&
        widget.scene == FoxScene.numberAsk &&
        widget.typed.length == widget.of) {
      _move(FoxAct.of(FoxMove.ready));
    }
    if (grew == 1 && old.scene == widget.scene && !_still) {
      _play(_touch, FoxTypedPainter.touchLength);
    } else if (grew != 0) {
      _touch.value = FoxTypedPainter.touchLength;
    }
  }

  @override
  void dispose() {
    _stageClock.dispose();
    _placeClock.dispose();
    _heldClock.dispose();
    _touch.dispose();
    super.dispose();
  }

  /// [old] begins to leave from where he is. When he had not come up yet, the
  /// one before him is still leaving and goes on.
  void _leave(Fox old) {
    if (_pose.dy < 1) {
      _oldFrom = _pose;
      _old = old;
    } else {
      _oldFrom = _leavingPose;
    }
    if (_still) _old = null;
  }

  void _takeStage(FoxEntrance entrance) {
    _stage = FoxAct.arrive(widget.scene, entrance);
    _play(_stageClock, _stage.length);
    _hold(_stage);
    _cut = const FoxPose();
    _placeClock.value = _place.length;
  }

  void _move(FoxAct act) {
    _cut = _placePose;
    _place = act;
    _play(_placeClock, act.length);
  }

  void _hold(FoxAct arrival) {
    _arrival = arrival;
    _held = _heldClock.drive(_HeldTime(arrival));
    _play(_heldClock, arrival.length);
  }

  void _play(AnimationController clock, double length) {
    if (_still) {
      clock.value = length;
      return;
    }
    clock.value = 0;
    unawaited(
      clock.animateTo(
        length,
        duration: Duration(microseconds: (length * 1000).round()),
      ),
    );
  }

  /// Where he stands now.
  FoxPose get _pose => _stage.pose(_stageClock.value).plus(_placePose);

  /// What he does in his place. A movement cut short by another melts into it,
  /// so he never jumps.
  FoxPose get _placePose {
    final ms = _placeClock.value;
    final pose = _place.pose(ms);
    // At rest there is nothing left of any other.
    if (ms >= _place.length || ms >= 160) return pose;
    return pose.plus(_cut, 1 - ms / 160);
  }

  FoxPose get _leavingPose =>
      _oldFrom.plus(FoxPose(dy: _stage.leaving(_stageClock.value)));

  static Matrix4 _matrix(FoxPose pose) =>
      Matrix4.translationValues(pose.dx * Fox._size, pose.dy * Fox._size, 0)
        ..rotateZ(pose.turn * math.pi / 180)
        ..scaleByDouble(pose.scale, pose.scale, 1, 1);

  @override
  Widget build(BuildContext context) {
    final fox = _build();
    return ExcludeSemantics(
      // Only a board needs his height; the measuring costs a frame a blink.
      child: widget.board == null
          ? fox
          : LayoutBuilder(
              builder: (context, box) => _Small(
                small: box.biggest.shortestSide < Fox._twoLines,
                child: fox,
              ),
            ),
    );
  }

  Widget _build() {
    final old = _old;
    return FittedBox(
      child: SizedBox.square(
        dimension: Fox._size,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            if (old != null)
              AnimatedBuilder(
                key: ValueKey(('leaving', old.scene)),
                animation: _stageClock,
                builder: (context, child) => Transform(
                  alignment: Alignment.bottomCenter,
                  transform: _matrix(_leavingPose),
                  child: child,
                ),
                child: _Drawing(
                  old.scene,
                  typed: old.typed,
                  of: old.of,
                  board: old.board,
                ),
              ),
            AnimatedBuilder(
              key: const ValueKey('stage'),
              animation: _moves,
              builder: (context, child) => Transform(
                key: Fox.bodyKey,
                alignment: Alignment.bottomCenter,
                transform: _matrix(_pose),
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
                  board: widget.board,
                  held: _held,
                  touch: _touch,
                  drawingKey: Fox.drawingKey,
                ),
              ),
            ),
            // What he can change to in place is read ahead, so he never
            // leaves an empty stage. The others have the time to come.
            for (final next in FoxScene.values)
              if (next != widget.scene && next.standsLike(widget.scene))
                Offstage(
                  key: ValueKey(('ahead', next)),
                  child: _Drawing(next, typed: '', of: widget.of),
                ),
          ],
        ),
      ),
    );
  }
}

/// Whether his board has room for one line alone. Only passing the limit
/// rebuilds what reads it, not each size on the way.
class _Small extends InheritedWidget {
  const _Small({required this.small, required super.child});

  final bool small;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Small>()!.small;

  @override
  bool updateShouldNotify(_Small old) => old.small != small;
}

class _HeldTime extends Animatable<double> {
  _HeldTime(this._act);

  final FoxAct _act;

  @override
  double transform(double t) => _act.held(t);
}

/// One scene: the drawing, what he holds, and what follows the digits. Each
/// layer is painted once and then only moved.
class _Drawing extends StatelessWidget {
  const _Drawing(
    this.scene, {
    super.key,
    required this.typed,
    required this.of,
    this.board,
    this.held,
    this.touch,
    this.drawingKey,
  });

  final FoxScene scene;
  final String typed;
  final int of;
  final FoxBoard? board;
  final Animation<double>? held;
  final Animation<double>? touch;
  final Key? drawingKey;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    fit: StackFit.expand,
    children: [
      FoxLayer(scene.drawing, key: drawingKey),
      for (final part in scene.parts)
        AnimatedBuilder(
          animation: held ?? kAlwaysCompleteAnimation,
          builder: (context, child) {
            final at = foxPartAt(part, held?.value ?? double.infinity);
            // smooth: a small part of the drawing, once as he comes.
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
          child: FoxLayer(
            scene.layer(part),
            color: switch (part) {
              FoxPart.far || FoxPart.near || FoxPart.still
                  when Theme.of(context).brightness == Brightness.dark =>
                FoxInk.nightWave,
              _ => null,
            },
          ),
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
      if (board case final board? when scene.hasBoard)
        RepaintBoundary(
          child: CustomPaint(
            painter: FoxBoardPainter(
              board: board,
              small: _Small.of(context),
              held: held,
            ),
          ),
        ),
    ],
  );
}

/// One layer of a drawing, which fills the place of the whole and is painted
/// once.
class FoxLayer extends StatelessWidget {
  const FoxLayer(this.asset, {super.key, this.color});

  final String asset;

  /// Drawn in this one colour, or in its own when null.
  final Color? color;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: VectorGraphic(
      loader: AssetBytesLoader(asset),
      width: Fox._size,
      height: Fox._size,
      excludeFromSemantics: true,
      colorFilter: switch (color) {
        final color? => ColorFilter.mode(color, BlendMode.srcIn),
        null => null,
      },
    ),
  );
}

/// Shuts his eyes now and then, in a scene drawn with them shut too, by a
/// timer: between two blinks nothing asks for a frame. It stops while his screen or the app is hidden.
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
    if (!widget.scene.blinks ||
        widget.still ||
        _hidden ||
        !TickerMode.valuesOf(context).enabled) {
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
      if (widget.scene.blinks)
        Visibility(
          key: Fox.shutKey,
          visible: _shut,
          maintainState: true,
          child: FoxLayer(widget.scene.eyesShut, key: ValueKey(widget.scene)),
        ),
    ],
  );
}
