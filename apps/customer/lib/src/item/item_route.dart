import 'dart:ui' show lerpDouble;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../home/spring.dart';
import 'item_photo.dart';

/// A row of the menu whose photo travels to the top of the item's page when it
/// is pressed, and back (the drawing of 2026-12-28).
///
/// [builder] gets what opens a path of the router, and what its photo stands
/// in; the page is built by [itemPage].
class ItemFrom extends StatefulWidget {
  const ItemFrom({
    super.key,
    required this.photoKey,
    this.radius = 0,
    this.grey = false,
    required this.builder,
  });

  /// Null for an item without a photo: its page only fades in.
  final String? photoKey;

  /// The corners of the photo in the row.
  final double radius;

  /// The item cannot be ordered: its photo travels without its colours.
  final bool grey;
  final Widget Function(
    BuildContext context,
    Future<void> Function(String path) open,
    Widget Function(Widget photo) photo,
  )
  builder;

  @override
  State<ItemFrom> createState() => ItemFromState();
}

class ItemFromState extends State<ItemFrom> {
  final _photo = GlobalKey();

  /// A press is on its way to a page; another one does nothing.
  bool _asked = false;

  /// Its photo is on the page.
  bool _out = false;
  bool _seen = true;

  Future<void> _open(String path) async {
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

  void _set(bool out) => _afterBuild(() {
    if (mounted && out != _out) setState(() => _out = out);
  });

  /// Where the photo is on the screen now, or null when it is out of sight.
  Rect? _place(BuildContext over) {
    if (!mounted || widget.photoKey == null) return null;
    final box = _photo.currentContext?.findRenderObject() as RenderBox?;
    final root = over.findRenderObject() as RenderBox?;
    if (box == null || root == null || !box.attached || !box.hasSize) {
      return null;
    }
    Rect placeOf(RenderBox box) =>
        box.localToGlobal(Offset.zero, ancestor: root) & box.size;
    final place = placeOf(box);
    var sight = Offset.zero & root.size;
    if (RenderAbstractViewport.maybeOf(box) case final RenderBox list?) {
      sight = sight.intersect(placeOf(list));
    }
    return place.overlaps(sight) ? place : null;
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _open,
    (photo) => KeyedSubtree(
      key: _photo,
      child: Visibility.maintain(visible: !_out, child: photo),
    ),
  );
}

/// The router may add a page, or take one away, while it builds.
void _afterBuild(VoidCallback set) {
  final scheduler = SchedulerBinding.instance;
  if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
    scheduler.addPostFrameCallback((_) => set());
  } else {
    set();
  }
}

/// The page of an item, opened by an [ItemFrom] or by its address.
Page<void> itemPage(GoRouterState state, Widget child) => _ItemPage(
  key: state.pageKey,
  name: state.name ?? state.path,
  from: switch (state.extra) {
    final ItemFromState from => from,
    _ => null,
  },
  child: child,
);

class _ItemPage extends Page<void> {
  const _ItemPage({
    super.key,
    super.name,
    required this.from,
    required this.child,
  });

  final ItemFromState? from;
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => ItemRoute._(this, context);
}

class ItemRoute extends PageRoute<void> {
  ItemRoute._(_ItemPage page, BuildContext context)
    : _still = MediaQuery.disableAnimationsOf(context),
      _origin = page.from,
      super(settings: page) {
    if (_still) return;
    _from = _origin?._place(context);
    if (_from == null) return;
    _photoKey = _origin!.widget.photoKey;
    _radius = _origin.widget.radius;
    _grey = _origin.widget.grey;
    flying.value = true;
    _origin._left();
  }

  /// What was pressed. The route keeps it: the router gives the page anew,
  /// without it, whenever the session or the platform changes.
  final ItemFromState? _origin;
  final bool _still;

  /// Where the photo comes from, or goes back to; null when it does not travel.
  Rect? _from;
  String? _photoKey;
  double _radius = 0;
  bool _grey = false;

  /// Whether the photo is on its way: the page leaves its place empty.
  final flying = ValueNotifier(false);

  /// Told by the page: whether its photo is at the top, whole. One that was
  /// scrolled has nowhere to travel from.
  bool Function() photoInPlace = () => true;

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      _from == null ? FoxMotion.fade : FoxMotion.close;

  @override
  Simulation? createSimulation({required bool forward}) => _from == null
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
    controller!.addStatusListener((status) {
      if (status.isCompleted) _afterBuild(() => flying.value = false);
      // The row has its photo again in the frame in which the page goes.
      if (status.isDismissed) _origin?._back();
    });
  }

  @override
  bool didPop(void result) {
    final navigator = this.navigator;
    if (navigator != null && !_still) {
      final place = _origin?._place(navigator.context);
      // On its way in it turns round, wherever the row is by now.
      final turns = flying.value;
      _from = turns
          ? place ?? _from
          : photoInPlace() && _photoKey != null
          ? place
          : null;
      final flies = _from != null;
      _afterBuild(() => flying.value = flies);
      if (!flies) _origin?._back();
      controller!.reverseDuration = transitionDuration;
      changedInternalState();
    }
    return super.didPop(result);
  }

  @override
  void dispose() {
    _origin?._back();
    flying.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => (settings as _ItemPage).child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _Arriving(
    animation: animation,
    flying: flying,
    still: _still,
    from: _from,
    radius: _radius,
    grey: _grey,
    photoKey: _photoKey,
    child: child,
  );
}

/// The page's ground comes over what is under it, then the page out of its
/// ground, a little from below; the photo travels over both.
class _Arriving extends StatelessWidget {
  _Arriving({
    required this.animation,
    required this.flying,
    required this.still,
    required this.from,
    required this.radius,
    required this.grey,
    required this.photoKey,
    required this.child,
  });

  final Animation<double> animation;
  final ValueNotifier<bool> flying;
  final bool still;
  final Rect? from;
  final double radius;
  final bool grey;
  final String? photoKey;
  final Widget child;

  late final _moves = Listenable.merge([animation, flying]);

  static const _rise = 48.0;

  @override
  Widget build(BuildContext context) {
    final canvas = Theme.of(context).extension<FoxColors>()!.canvas;
    final screen = MediaQuery.sizeOf(context);
    final top = Offset.zero & Size(screen.width, itemPhotoHeight(context));
    return AnimatedBuilder(
      animation: _moves,
      child: child,
      builder: (context, child) {
        final p = animation.value.clamp(0.0, 1.0);
        final shown = share(p, 0.42, 0.58);
        final from = this.from;
        // One tree for the whole way, so the page keeps its state.
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                ignoring: p < 0.75,
                child: ColoredBox(
                  color: canvas.withValues(alpha: share(p, 0, 0.42)),
                  child: Transform.translate(
                    offset: Offset(0, still ? 0 : _rise * (1 - shown)),
                    // The ground over the page gives the colours of the page
                    // fading, without a layer of its own.
                    // Neither is there before, or it would hide the menu at once.
                    // smooth: all or nothing, which takes no layer.
                    child: Opacity(
                      opacity: shown == 0 ? 0 : 1,
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          color: shown < 1
                              ? canvas.withValues(alpha: 1 - shown)
                              : null,
                        ),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // As long as the page leaves its photo's place empty, also in the
            // first frame of the way back, where [p] is still 1.
            if (from != null && flying.value)
              Positioned.fromRect(
                key: const Key('item-flight'),
                rect: Rect.lerp(from, top, p)!,
                child: IgnorePointer(
                  child: _Flight(
                    size: Rect.lerp(from, top, p)!.size,
                    way: p,
                    radius: lerpDouble(radius, 0, p)!,
                    grey: grey,
                    photoKey: photoKey!,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The photo on its way, with the page's way back coming up over it.
class _Flight extends StatelessWidget {
  const _Flight({
    required this.size,
    required this.way,
    required this.radius,
    required this.grey,
    required this.photoKey,
  });

  final Size size;
  final double way;
  final double radius;
  final bool grey;
  final String photoKey;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ClipPath(
        clipper: _Notch(radius: radius, notch: photoOverlap * way),
        child: ItemPhoto(
          photoKey: photoKey,
          grey: grey,
          width: size.width,
          height: size.height,
        ),
      ),
      Align(
        alignment: Alignment.topCenter,
        child: PhotoShade(shown: share(way, 0.6, 0.4)),
      ),
      PositionedDirectional(
        top: MediaQuery.paddingOf(context).top + itemBarGap,
        start: FoxSpace.lg,
        child: ExcludeSemantics(
          // smooth: one small button.
          child: Opacity(
            opacity: share(way, 0.6, 0.4),
            child: FoxRoundButton(
              glyph: FoxGlyph.chevronRight,
              label: AppLocalizations.of(context).customerBack,
              onPressed: () {},
            ),
          ),
        ),
      ),
    ],
  );
}

/// How far the way back stands under the phone's own bar.
const itemBarGap = FoxSpace.xs;

/// The photo without what the page's words will cover: their ground has round
/// corners at its top.
class _Notch extends CustomClipper<Path> {
  const _Notch({required this.radius, required this.notch});

  final double radius;
  final double notch;

  @override
  Path getClip(Size size) {
    final whole = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    if (notch < 1) return whole;
    final ground = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(0, size.height - notch, size.width, size.height * 2),
          topLeft: const Radius.circular(FoxRadius.xl),
          topRight: const Radius.circular(FoxRadius.xl),
        ),
      );
    return Path.combine(PathOperation.difference, whole, ground);
  }

  @override
  bool shouldReclip(_Notch old) => old.radius != radius || old.notch != notch;
}
