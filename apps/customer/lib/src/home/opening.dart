import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../still_fade.dart';
import '../still_picture.dart';
import 'covered.dart';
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
    this.stands = false,
    this.filled = false,
    this.wide = false,
    required this.builder,
  });

  /// A button full of [ground]: it grows whole before the page comes in it, or
  /// it looks like two buttons, one on the other.
  final bool filled;

  /// Nearly as wide as the page, which is then at its own size from the start
  /// and does not grow: its letters are drawn once, and it looks almost the
  /// same (the owner, 2026-12-30). Out of something narrow its sides would be
  /// cut.
  final bool wide;

  /// The corners of what is pressed.
  final double radius;

  /// The page has the same thing in the same place, as the cart's foot has the
  /// restaurant's bar: it stands still, and only its frame opens.
  final bool stands;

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

  Future<void> open(String path) async {
    if (_asked) return;
    _asked = true;
    await context.push<void>(path, extra: this);
    _asked = false;
  }

  void _left() => _set(true);

  void _back() {
    _asked = false;
    _set(false);
  }

  void _set(bool out) => afterBuild(() {
    if (mounted && out != _out) setState(() => _out = out);
  });

  /// What of it travels to its place on the page, if something does.
  _TravelsFromState? _traveller;

  Widget _copy() =>
      _copyOf(context, _Copied(child: widget.builder(context, (_) async {})));

  @override
  Widget build(BuildContext context) => BackInFront(
    // A page taken away by `go` never ends its `push`.
    onBack: () => _asked = false,
    child: Visibility.maintain(
      visible: !_out,
      child: widget.builder(context, open),
    ),
  );
}

/// Over the copy of what was pressed.
class _Copied extends InheritedWidget {
  const _Copied({required super.child});

  @override
  bool updateShouldNotify(_Copied old) => false;
}

/// Whether [context] is in the copy of what was pressed, which stands over the
/// page: its own page's way in or out is not the copy's.
bool inCopy(BuildContext context) =>
    context.getInheritedWidgetOfExactType<_Copied>() != null;

/// Inside an [OpenFrom]: [child] under [id], which its copy leaves out, since a
/// global key has one place.
class KeyedOnce extends StatelessWidget {
  const KeyedOnce({super.key, required this.id, required this.child});

  final GlobalKey? id;
  final Widget child;

  @override
  Widget build(BuildContext context) => id == null || inCopy(context)
      ? child
      : KeyedSubtree(key: id, child: child);
}

/// The router may add a page, or take one away, while it builds.
void afterBuild(VoidCallback set) {
  final scheduler = SchedulerBinding.instance;
  if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
    scheduler.addPostFrameCallback((_) => set());
  } else {
    set();
  }
}

/// Where [what] is on [over] now, or null when it is not on it: gone, or
/// scrolled out of sight.
Rect? _placeOn(BuildContext? over, BuildContext what) {
  if (!what.mounted) return null;
  final box = what.findRenderObject() as RenderBox?;
  final root = over?.findRenderObject() as RenderBox?;
  if (box == null || root == null || !box.attached || !box.hasSize) {
    return null;
  }
  final place = box.localToGlobal(Offset.zero, ancestor: root) & box.size;
  return place.overlaps(Offset.zero & root.size) ? place : null;
}

/// [child] as [context] shows it now, for a place over the page: a copy does
/// not follow the phone.
Widget _copyOf(BuildContext context, Widget child) => InheritedTheme.captureAll(
  context,
  MediaQuery(
    data: context.getInheritedWidgetOfExactType<MediaQuery>()!.data,
    child: child,
  ),
);

/// Inside an [OpenFrom]: what goes from it to a [TravelsTo] on its page, and
/// comes back, such as the restaurant's logo, which becomes round on its way,
/// or the fox.
class TravelsFrom extends StatefulWidget {
  const TravelsFrom({super.key, required this.radius, required this.child});

  /// The corners of [child]; null for a drawing, which is never cut.
  final double? radius;
  final Widget child;

  @override
  State<TravelsFrom> createState() => _TravelsFromState();
}

class _TravelsFromState extends State<TravelsFrom> {
  OpenFromState? _origin;

  @override
  void initState() {
    super.initState();
    // None in a copy.
    _origin = context.findAncestorStateOfType<OpenFromState>()
      ?.._traveller = this;
  }

  @override
  void dispose() {
    if (_origin?._traveller == this) _origin!._traveller = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Visibility.maintain(
    // In the copy of what was pressed it is the one that travels.
    visible: context.dependOnInheritedWidgetOfExactType<_Without>() == null,
    child: widget.child,
  );
}

/// Over a copy whose [TravelsFrom] is on its way.
class _Without extends InheritedWidget {
  const _Without({required super.child});

  @override
  bool updateShouldNotify(_Without old) => false;
}

/// The place on the page of what a [TravelsFrom] sends. [child] is not seen
/// while that is on its way.
class TravelsTo extends StatefulWidget {
  const TravelsTo({super.key, this.under = 0, required this.child});

  /// How much of the page's top is under its bar: nothing comes back from
  /// there.
  final double under;
  final Widget child;

  @override
  State<TravelsTo> createState() => _TravelsToState();
}

class _TravelsToState extends State<TravelsTo> {
  _OpenedRoute? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route == _route || route is! _OpenedRoute) return;
    _route?._endGone(this);
    _route = route.._ends.add(this);
  }

  @override
  void dispose() {
    _route?._endGone(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => switch (_route) {
    null => widget.child,
    final route => ValueListenableBuilder(
      valueListenable: route._flying,
      child: widget.child,
      builder: (context, flying, child) =>
          Visibility.maintain(visible: !flying, child: child!),
    ),
  };
}

/// The page of a route that may have been opened by an [OpenFrom], or by a
/// [PageEntrance]; without one it only appears, as the app's other pages do.
Page<void> openedPage(GoRouterState state, Widget child) => OpenedPage._(
  key: state.pageKey,
  name: state.name ?? state.path,
  extra: state.extra,
  child: child,
);

/// What a path is opened with when its page comes in a way of its own.
abstract interface class PageEntrance {
  /// Null when it only appears.
  Route<void>? route(OpenedPage page);
}

class OpenedPage extends Page<void> {
  const OpenedPage._({
    super.key,
    super.name,
    required Object? extra,
    required this.child,
  }) : _extra = extra;

  final Object? _extra;
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => switch (_extra) {
    final PageEntrance entrance =>
      entrance.route(this) ?? _OpenedRoute(this, null, context),
    final OpenFromState from => _OpenedRoute(this, from, context),
    _ => _OpenedRoute(this, null, context),
  };
}

class _OpenedRoute extends PageRoute<void> {
  _OpenedRoute(OpenedPage page, OpenFromState? from, BuildContext context)
    : _still = MediaQuery.disableAnimationsOf(context),
      _origin = from,
      super(settings: page) {
    final from = _origin;
    if (from == null || !from.mounted) return;
    _wide = from.widget.wide;
    _from = _placeOn(context, from.context);
    if (_from != null) _pressed = from._copy();
    if (from._traveller case final traveller? when !_still && _from != null) {
      _travelsFrom = _placeOn(context, traveller.context);
      _take(traveller);
      _flying.value = _travelsFrom != null;
      // A page without a place for it: it stays with what was pressed.
      SchedulerBinding.instance.addPostFrameCallback((_) => _needsEnd());
    }
    from._left();
  }

  /// What travels between the two, from where, and its corners there.
  Widget? _travels;
  Rect? _travelsFrom;
  double? _corner;

  void _take(_TravelsFromState traveller) {
    _travels = _copyOf(traveller.context, traveller.widget.child);
    _corner = traveller.widget.radius;
  }

  /// Where it may end on the page; the last one is what the page shows now.
  final _ends = <_TravelsToState>[];
  final _root = GlobalKey();

  void _endGone(_TravelsToState end) {
    _ends.remove(end);
    if (_ends.isEmpty) afterBuild(_needsEnd);
  }

  void _needsEnd() {
    if (_ends.isEmpty) _fly(false);
  }

  /// Whether it is on its way: its place on the page is then empty.
  final _flying = ValueNotifier(false);

  /// Its place on the page, as the page stands when nothing moves.
  Rect? get _end => switch (_ends.lastOrNull) {
    final end? => _placeOn(_root.currentContext, end.context),
    null => null,
  };

  /// As the page leaves: it goes back from a place that is seen, to one that
  /// is.
  bool _fliesBack(BuildContext over) {
    final traveller = _origin?._traveller;
    if (_still || traveller == null) return false;
    _travelsFrom = _placeOn(over, traveller.context);
    // As it is now: the fox may have another face.
    _take(traveller);
    final end = _end;
    return _travelsFrom != null &&
        end != null &&
        end.center.dy > _ends.last.widget.under &&
        _inItsList(_ends.last.context, end);
  }

  /// Whether [end] is not scrolled out of the list it is in.
  bool _inItsList(BuildContext context, Rect end) {
    final list = RenderAbstractViewport.maybeOf(context.findRenderObject());
    final root = _root.currentContext?.findRenderObject();
    if (list is! RenderBox || root == null) return true;
    final box = list as RenderBox;
    final sight = box.localToGlobal(Offset.zero, ancestor: root) & box.size;
    return sight.contains(end.center);
  }

  /// What was pressed. The route keeps it: the router gives the page anew,
  /// without it, whenever the session or the platform changes.
  final OpenFromState? _origin;
  final bool _still;

  /// Where it goes back to. It is asked for again as the page leaves: what was
  /// pressed may have moved, or be gone.
  Rect? _from;
  Widget? _pressed;

  OpenedPage get _page => settings as OpenedPage;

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
      if (status.isCompleted) afterBuild(() => _fly(false));
    });
  }

  @override
  bool didPop(void result) {
    final navigator = this.navigator;
    final origin = _origin;
    if (navigator != null && origin != null) {
      _aim(navigator, origin);
      // What was pressed was not laid out under the page: after this frame it
      // is as it will be found.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (_gone) return;
        if (navigator.mounted) _aim(navigator, origin);
        _leaves.value = _from != null && !_still && !_stands && !_wide;
      });
    }
    return super.didPop(result);
  }

  /// Back to what was pressed, as it is now and not as it was then.
  void _aim(NavigatorState navigator, OpenFromState origin) {
    _from = origin.mounted ? _placeOn(navigator.context, origin.context) : null;
    if (origin.mounted) _wide = origin.widget.wide;
    if (_from != null && !_still) _pressed = origin._copy();
    final flies = _from != null && _fliesBack(navigator.context);
    afterBuild(() => _fly(flies));
    changedInternalState();
  }

  /// Whether it is on its way out, getting smaller, and what travels has left
  /// its place on it.
  final _leaves = ValueNotifier(false);

  bool _gone = false;

  double get _radius => _origin!.mounted ? _origin!.widget.radius : 0;

  /// One tree for the whole way, also when what was pressed is gone.
  late final bool _stands = _origin!.widget.stands;
  late final bool _filled = _origin!.widget.filled;

  /// Asked for again as the page leaves: the button may be narrow by then.
  bool _wide = false;

  Widget? _seenPressed(bool flying) => switch (_pressed) {
    final pressed? when flying => _Without(child: pressed),
    final pressed => pressed,
  };

  void _fly(bool flies) {
    if (!_gone) _flying.value = flies;
  }

  @override
  void dispose() {
    _origin?._back();
    _gone = true;
    _flying.dispose();
    _leaves.dispose();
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
    // It keeps its state, however it leaves.
    final page = KeyedSubtree(key: _root, child: child);
    if (_still || from == null) {
      // smooth: short and rare (reduced motion, or what was pressed is gone).
      return FadeTransition(opacity: animation, child: page);
    }
    return ValueListenableBuilder(
      valueListenable: _flying,
      builder: (context, flying, _) => Stack(
        fit: StackFit.expand,
        children: [
          if (_stands)
            _Opening(
              animation: animation,
              from: from,
              radius: _radius,
              pressed: _seenPressed(flying),
              child: page,
            )
          else
            _Growing(
              animation: animation,
              from: from,
              radius: _radius,
              ground: origin.mounted ? origin.widget.ground : null,
              filled: _filled,
              wide: _wide,
              pressed: _seenPressed(flying),
              child: page,
            ),
          if (flying)
            _Travelling(
              animation: animation,
              from: _travelsFrom!,
              end: () => _end,
              radius: _corner,
              child: _travels!,
            ),
        ],
      ),
    );
  }
}

/// What of a page does not move while the page goes back into what it came out
/// of: it is drawn once, and not anew at each size the page has on its way
/// (docs/performance/customer-app.md, problem 1).
class LeavesStill extends StatelessWidget {
  const LeavesStill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => switch (ModalRoute.of(context)) {
    final _OpenedRoute route => ValueListenableBuilder(
      valueListenable: route._leaves,
      child: child,
      builder: (context, leaves, child) =>
          StillPicture(still: leaves, child: child!),
    ),
    _ => child,
  };
}

/// What travels, over the page: from its place in what was pressed to its place
/// on the page, growing and becoming round.
class _Travelling extends StatelessWidget {
  const _Travelling({
    required this.animation,
    required this.from,
    required this.end,
    required this.radius,
    required this.child,
  });

  final Animation<double> animation;
  final Rect from;

  /// Null before the page's first layout, and on a page without such a place.
  final Rect? Function() end;

  /// Null for what is not cut.
  final double? radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: AnimatedBuilder(
        animation: animation,
        child: RepaintBoundary(child: child),
        builder: (context, child) {
          final p = animation.value.clamp(0.0, 1.0);
          final at = Rect.lerp(from, end() ?? from, p)!;
          return Stack(
            children: [
              Positioned(
                left: at.left,
                top: at.top,
                width: from.width,
                height: from.height,
                child: Transform.scale(
                  scale: at.width / from.width,
                  alignment: Alignment.topLeft,
                  child: switch (radius) {
                    null => KeyedSubtree(
                      key: const Key('fox-flight'),
                      child: child!,
                    ),
                    final radius => ClipRRect(
                      key: const Key('logo-flight'),
                      borderRadius: BorderRadius.circular(
                        lerpDouble(radius, from.shortestSide / 2, p)!,
                      ),
                      child: child,
                    ),
                  },
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// A page that stands where it is while its frame opens out of what was pressed.
/// What was pressed goes from over its own like, and comes back over it once
/// what that says has become the same.
class _Opening extends StatelessWidget {
  const _Opening({
    required this.animation,
    required this.from,
    required this.radius,
    required this.pressed,
    required this.child,
  });

  final Animation<double> animation;
  final Rect from;
  final double radius;
  final Widget? pressed;
  final Widget child;

  /// It comes back in the second half of this.
  static const _return = FoxMotion.swap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final screen = Offset.zero & box.biggest;
      return AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final p = animation.value.clamp(0.0, 1.0);
          final leaves = animation.status == AnimationStatus.reverse;
          final opacity = leaves ? 1.0 : 0.0;
          return Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: p < 0.75,
                  child: ClipRRect(
                    clipper: FrameClip(
                      Rect.lerp(from, screen, p)!,
                      math.min(radius, from.shortestSide / 2) * (1 - p),
                    ),
                    clipBehavior: p == 1 ? Clip.none : Clip.antiAlias,
                    child: child,
                  ),
                ),
              ),
              if (pressed case final pressed?)
                Positioned.fromRect(
                  rect: from,
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 1, end: opacity),
                        duration: leaves ? _return : FoxMotion.press,
                        curve: leaves ? const Interval(0.5, 1) : Curves.linear,
                        builder: (context, seen, pressed) => seen == 0
                            ? const SizedBox.shrink()
                            : StillFade(
                                opacity: seen,
                                floats: true,
                                child: pressed!,
                              ),
                        child: pressed,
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

/// The page on its way out of what was pressed: its frame goes from there to
/// the whole screen, and its content shows inside.
class _Growing extends StatelessWidget {
  const _Growing({
    required this.animation,
    required this.from,
    required this.radius,
    required this.ground,
    required this.filled,
    required this.wide,
    required this.pressed,
    required this.child,
  });

  final Animation<double> animation;
  final Rect from;
  final double radius;
  final Color? ground;
  final bool filled;
  final bool wide;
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
            final scale = wide
                ? 1.0
                : math.max(_least, frame.width / screen.width);
            final left = frame.center.dx - screen.width * scale / 2;
            final corner = math.min(radius, from.shortestSide / 2);
            // Never seen through: only what is in it fades.
            final under = Color.lerp(
              ground ?? canvas,
              canvas,
              filled ? share(p, 0.2, 0.5) : share(p, 0, 0.4),
            )!;
            final shown = filled ? share(p, 0.24, 0.54) : share(p, 0.08, 0.42);
            // One tree for the whole way, so the page keeps its state.
            return Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: p < 0.75,
                    child: ClipRRect(
                      clipper: FrameClip(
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
                            floats: !filled,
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

/// Cuts a page to a frame on its way.
class FrameClip extends CustomClipper<RRect> {
  const FrameClip(this.frame, this.radius);

  final Rect frame;
  final double radius;

  @override
  RRect getClip(Size size) =>
      RRect.fromRectAndRadius(frame, Radius.circular(radius));

  @override
  bool shouldReclip(FrameClip old) =>
      old.frame != frame || old.radius != radius;
}
