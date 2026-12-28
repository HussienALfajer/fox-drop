import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../still_fade.dart';
import 'spring.dart';

/// Something whose page grows out of it when it is pressed, and goes back into
/// it: a restaurant's card, its row, the bell (the drawing of 2026-12-27).
///
/// [builder] gets what opens a path of the router; its page is built by
/// [openedPage].
class OpenFrom extends StatefulWidget {
  const OpenFrom({
    super.key,
    required this.radius,
    this.ground,
    required this.builder,
  });

  /// The corners of what is pressed.
  final double radius;

  /// Its ground, which becomes the page's; the page's own when null.
  final Color? ground;
  final Widget Function(
    BuildContext context,
    Future<void> Function(String path) open,
  )
  builder;

  @override
  State<OpenFrom> createState() => OpenFromState();
}

class OpenFromState extends State<OpenFrom> {
  /// A press is on its way to a page; another one does nothing.
  bool _asked = false;

  /// Its page stands in its place.
  bool _out = false;
  bool _seen = true;

  Future<void> open(String path) async {
    if (_asked) return;
    _asked = true;
    await context.push<void>(path, extra: this);
    _asked = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final seen = TickerMode.valuesOf(context).enabled;
    // Back in front: a page taken away by `go` never ends its `push`.
    if (seen && !_seen) _asked = false;
    _seen = seen;
  }

  void _left() => _set(true);

  void _back() {
    _asked = false;
    _set(false);
  }

  void _set(bool out) {
    void set() {
      if (mounted && out != _out) setState(() => _out = out);
    }

    // The router may add a page, or take one away, while it builds.
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      scheduler.addPostFrameCallback((_) => set());
    } else {
      set();
    }
  }

  /// Where it is on the screen now, or null when it is not on it: gone, or
  /// scrolled out of sight.
  Rect? _place(BuildContext over) {
    if (!mounted) return null;
    final box = context.findRenderObject() as RenderBox?;
    final root = over.findRenderObject() as RenderBox?;
    if (box == null || root == null || !box.attached || !box.hasSize) {
      return null;
    }
    final place = box.localToGlobal(Offset.zero, ancestor: root) & box.size;
    return place.overlaps(Offset.zero & root.size) ? place : null;
  }

  Widget _copy() => InheritedTheme.captureAll(
    context,
    MediaQuery(
      // As it is now: a copy does not follow the phone.
      data: context.getInheritedWidgetOfExactType<MediaQuery>()!.data,
      child: widget.builder(context, (_) async {}),
    ),
  );

  @override
  Widget build(BuildContext context) =>
      Visibility.maintain(visible: !_out, child: widget.builder(context, open));
}

/// The page of a route that may have been opened by an [OpenFrom]; without one
/// it only appears, as the app's other pages do.
Page<void> openedPage(GoRouterState state, Widget child) => _OpenedPage(
  key: state.pageKey,
  name: state.name ?? state.path,
  from: switch (state.extra) {
    final OpenFromState from => from,
    _ => null,
  },
  child: child,
);

class _OpenedPage extends Page<void> {
  const _OpenedPage({
    super.key,
    super.name,
    required this.from,
    required this.child,
  });

  final OpenFromState? from;
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _OpenedRoute(this, context);
}

class _OpenedRoute extends PageRoute<void> {
  _OpenedRoute(_OpenedPage page, BuildContext context)
    : _still = MediaQuery.disableAnimationsOf(context),
      _origin = page.from,
      super(settings: page) {
    final from = _origin;
    if (from == null || !from.mounted) return;
    _from = from._place(context);
    if (_from != null) _pressed = from._copy();
    from._left();
  }

  /// What was pressed. The route keeps it: the router gives the page anew,
  /// without it, whenever the session or the platform changes.
  final OpenFromState? _origin;
  final bool _still;

  /// Where it goes back to. It is asked for again as the page leaves: what was
  /// pressed may have moved, or be gone.
  Rect? _from;
  Widget? _pressed;

  _OpenedPage get _page => settings as _OpenedPage;

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => switch (_origin) {
    null => Duration.zero,
    _ => _still ? FoxMotion.fade : FoxMotion.close,
  };

  @override
  Simulation? createSimulation({required bool forward}) =>
      _still || _origin == null
      ? null
      : SpringSimulation(
          FoxMotion.sheet,
          controller!.value,
          forward ? 1 : 0,
          0,
          snapToEnd: true,
        );

  @override
  void install() {
    super.install();
    // What was pressed is back in the frame in which its copy goes with the
    // page, which is taken away for good only after it.
    controller!.addStatusListener((status) {
      if (status.isDismissed) _origin?._back();
    });
  }

  @override
  bool didPop(void result) {
    final navigator = this.navigator;
    if (navigator != null && _origin != null) {
      _from = _origin._place(navigator.context);
      changedInternalState();
    }
    return super.didPop(result);
  }

  @override
  void dispose() {
    _origin?._back();
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _page.child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final origin = _origin;
    if (origin == null) return child;
    final from = _from;
    if (_still || from == null) {
      // smooth: short and rare (reduced motion, or what was pressed is gone).
      return FadeTransition(opacity: animation, child: child);
    }
    return _Growing(
      animation: animation,
      from: from,
      radius: origin.mounted ? origin.widget.radius : 0,
      ground: origin.mounted ? origin.widget.ground : null,
      pressed: _pressed,
      child: child,
    );
  }
}

/// The page on its way out of what was pressed: its frame goes from there to
/// the whole screen, and its content shows inside.
class _Growing extends StatelessWidget {
  const _Growing({
    required this.animation,
    required this.from,
    required this.radius,
    required this.ground,
    required this.pressed,
    required this.child,
  });

  final Animation<double> animation;
  final Rect from;
  final double radius;
  final Color? ground;
  final Widget? pressed;
  final Widget child;

  /// How small the page may be drawn while its frame is narrow.
  static const _least = 0.6;

  @override
  Widget build(BuildContext context) {
    final canvas = Theme.of(context).extension<FoxColors>()!.canvas;
    return LayoutBuilder(
      builder: (context, box) {
        final screen = Offset.zero & box.biggest;
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) {
            final p = animation.value.clamp(0.0, 1.0);
            final frame = Rect.lerp(from, screen, p)!;
            final scale = math.max(_least, frame.width / screen.width);
            final left = frame.center.dx - screen.width * scale / 2;
            final corner = math.min(radius, from.shortestSide / 2);
            // Never seen through: only what is in it fades.
            final under = Color.lerp(
              ground ?? canvas,
              canvas,
              share(p, 0, 0.4),
            )!;
            final shown = share(p, 0.08, 0.42);
            // One tree for the whole way, so the page keeps its state.
            return Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: p < 0.75,
                    child: ClipRRect(
                      clipper: _Frame(
                        frame,
                        p == 1 ? 0 : lerpDouble(corner, FoxRadius.xl, p)!,
                      ),
                      clipBehavior: p == 1 ? Clip.none : Clip.antiAlias,
                      child: ColoredBox(
                        color: under,
                        child: Transform(
                          transform: Matrix4.translationValues(
                            left,
                            frame.top,
                            0,
                          )..scaleByDouble(scale, scale, 1, 1),
                          // The ground over the page gives the colours of the
                          // page fading, without a layer of its own.
                          child: DecoratedBox(
                            position: DecorationPosition.foreground,
                            decoration: BoxDecoration(
                              color: shown < 1
                                  ? under.withValues(alpha: 1 - shown)
                                  : null,
                            ),
                            // smooth: all or nothing, which takes no layer.
                            child: Opacity(
                              opacity: shown == 0 ? 0 : 1,
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (pressed != null && p < 0.25)
                  Positioned.fromRect(
                    rect: from.shift(frame.topLeft - from.topLeft),
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        child: Transform.scale(
                          scale: frame.width / from.width,
                          alignment: Alignment.topLeft,
                          child: StillFade(
                            opacity: 1 - share(p, 0, 0.25),
                            floats: true,
                            child: pressed!,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _Frame extends CustomClipper<RRect> {
  const _Frame(this.frame, this.radius);

  final Rect frame;
  final double radius;

  @override
  RRect getClip(Size size) =>
      RRect.fromRectAndRadius(frame, Radius.circular(radius));

  @override
  bool shouldReclip(_Frame old) => old.frame != frame || old.radius != radius;
}
