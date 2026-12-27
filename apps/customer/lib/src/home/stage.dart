import 'dart:async';

import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../fox/fox_scene.dart';
import '../scenery/scenery.dart';
import 'notices.dart';
import 'parts.dart';
import 'pull.dart';
import 'spring.dart';

/// Where the home's scene stands: lowered by the message over it, pulled by a
/// finger, and gone up as far as the page is scrolled.
class HomeStage extends ChangeNotifier {
  HomeStage(TickerProvider vsync)
    : pull = HomePull(vsync),
      _move = AnimationController(vsync: vsync) {
    pull.addListener(notifyListeners);
    scroll.addListener(notifyListeners);
    _move.addListener(() {
      _lowered = _from + (_to - _from) * _curve.transform(_move.value);
      notifyListeners();
    });
  }

  final HomePull pull;
  final scroll = ScrollController();

  final AnimationController _move;
  final _curve = SpringCurve(FoxMotion.sheet);
  double _lowered = 0;
  double _from = 0;
  double _to = 0;

  /// The height the message takes from the scene.
  double get lowered => _lowered;

  /// How far the message is in, from 0 to 1; one that takes another's place is
  /// in at once.
  double get messageIn => _to > 0 && _from > 0
      ? 1
      : _lowered == 0
      ? 0
      : (_lowered / (_to + _from)).clamp(0, 1);

  double get scrolled =>
      scroll.positions.length == 1 && scroll.position.hasPixels
      ? scroll.offset
      : 0;

  /// How far the scene is from its own place.
  double get shift => _lowered + pull.down - scrolled;

  /// A layout that takes the page's scroll with it, as when the page gets too
  /// short for it, does not tell [scroll]'s listeners.
  void settle() => notifyListeners();

  void lower(double to, {required bool still}) {
    if (to == _to) return;
    _from = _lowered;
    _to = to;
    if (still) {
      _move.stop();
      _lowered = to;
      notifyListeners();
    } else {
      _move
        ..duration = _curve.time
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _move.dispose();
    pull.dispose();
    scroll.dispose();
    super.dispose();
  }
}

/// The sky, the town and the fox behind the home's page.
class StageSky extends ConsumerStatefulWidget {
  const StageSky({super.key, required this.stage, required this.height});

  final HomeStage stage;

  /// Down to the page's edge, with no message over it.
  final double height;

  @override
  ConsumerState<StageSky> createState() => _StageSkyState();
}

class _StageSkyState extends ConsumerState<StageSky> {
  Timer? _hour;

  /// The phone may have slept through the hours.
  late final _lifecycle = AppLifecycleListener(onResume: () => setState(_wait));

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _wait();
  }

  /// The fox changes with the hour of the city.
  void _wait() {
    _hour?.cancel();
    final now = ref.read(serverClockProvider).now();
    _hour = Timer(untilNextHour(now) + const Duration(seconds: 1), () {
      setState(() {});
      _wait();
    });
  }

  @override
  void dispose() {
    _hour?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final FoxScene scene =
        ref.watch(homeNoticeProvider)?.scene ??
        foxOfTheHour(ref.read(serverClockProvider).now());
    // The sky goes on behind the page's round corners and over what is lowered.
    return ListenableBuilder(
      listenable: widget.stage,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, widget.stage.shift),
        child: child,
      ),
      child: OverflowBox(
        alignment: Alignment.bottomCenter,
        maxHeight: double.infinity,
        // A fox who leaves goes under it, not on over the page's ground.
        child: ClipRect(
          // One ground behind all of it: two that meet show a line between
          // them while they move.
          child: ColoredBox(
            color: colors.tintSky,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: widget.height * 2),
                SizedBox(
                  height: widget.height,
                  child: HomeSky(scene: scene, small: shortPhone(context)),
                ),
                _Ground(height: FoxRadius.xl, color: colors.tintSky),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Ground extends StatelessWidget {
  const _Ground({required this.height, required this.color});

  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: ColoredBox(color: color),
  );
}

/// The one message over the scene, which comes from above it and lowers it.
class StageMessage extends ConsumerStatefulWidget {
  const StageMessage({super.key, required this.stage});

  final HomeStage stage;

  @override
  ConsumerState<StageMessage> createState() => _StageMessageState();
}

class _StageMessageState extends ConsumerState<StageMessage> {
  /// The message that is on its way out, until it is.
  HomeNotice? _shown;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final notice = ref.watch(homeNoticeProvider);
    if (notice == null) {
      // Not while this frame is built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.stage.lower(0, still: still);
      });
    } else {
      _shown = notice;
    }
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: widget.stage,
      builder: (context, child) {
        final part = widget.stage.messageIn;
        if (notice == null && part == 0) return const SizedBox.shrink();
        return FractionalTranslation(
          translation: Offset(0, part - 1),
          child: child,
        );
      },
      child: IgnorePointer(
        ignoring: notice == null,
        child: _Measured(
          onHeight: (height) {
            if (mounted && ref.read(homeNoticeProvider) != null) {
              // A little sky is left between the message and the place.
              widget.stage.lower(height - top + FoxSpace.sm, still: still);
            }
          },
          child: HomeNoticeStrip(notice: shown),
        ),
      ),
    );
  }
}

/// The page's ground behind the phone's own bar, once the search is at the top.
class StageMask extends StatelessWidget {
  const StageMask({super.key, required this.stage, required this.height});

  final HomeStage stage;

  /// The sky's, as for [StageSky].
  final double height;

  static const _fades = 20.0;

  @override
  Widget build(BuildContext context) {
    final canvas = Theme.of(context).extension<FoxColors>()!.canvas;
    final top = MediaQuery.paddingOf(context).top;
    return IgnorePointer(
      child: ListenableBuilder(
        listenable: stage,
        builder: (context, _) => Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: double.infinity,
            height: top + stage.lowered,
            child: ColoredBox(
              color: canvas.withValues(
                alpha: share(stage.scrolled, height - top - _fades, _fades),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Says how high its child is, after the frame in which that changed.
class _Measured extends SingleChildRenderObjectWidget {
  const _Measured({required this.onHeight, required super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasured(onHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasured box) {
    box
      ..onHeight = onHeight
      .._last = null
      ..markNeedsLayout();
  }
}

class _RenderMeasured extends RenderProxyBox {
  _RenderMeasured(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    if (size.height == _last) return;
    final height = _last = size.height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}
