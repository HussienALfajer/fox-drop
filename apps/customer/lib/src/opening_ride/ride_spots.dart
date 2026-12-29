import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ride.dart';

/// What the home gives the opening scene, and what it leaves to it: the places
/// the scene measures, and the pieces that wait for it. Without a scene, and
/// once it is over, each of these is its child as it is.

/// Whether the scene is under the home. Its messages wait until it is not.
final rideBareProvider = Provider.autoDispose<bool>((ref) {
  final bare = ref.watch(openingRideProvider).bare;
  bare.addListener(ref.invalidateSelf);
  ref.onDispose(() => bare.removeListener(ref.invalidateSelf));
  return bare.value;
});

enum RideSpots {
  /// The home's sky, whose bottom is the edge of the page.
  sky,

  /// The pill of the place, and what is in it.
  pill,
  inPill,

  /// The mark in the pill.
  mark,

  /// The fox who asks for the place.
  pin,
}

/// The home's places that are on the screen now.
class RideSpotsNow {
  final _boxes = <RideSpots, BuildContext>{};

  /// The box of [spot] in [home], as it is laid out.
  Rect? rectOf(RideSpots spot, RenderObject home) {
    final box = _box(spot);
    if (box == null) return null;
    return box.localToGlobal(Offset.zero, ancestor: home) & box.size;
  }

  /// The pill as it is drawn now, with [ratio] points to each of its own.
  ui.Image? pictureOfPill(double ratio) => switch (_box(RideSpots.inPill)) {
    final RenderRepaintBoundary pill => pill.toImageSync(pixelRatio: ratio),
    _ => null,
  };

  /// The mark in the pill's own place, wherever the scene has the pill.
  Rect? markIn(RenderObject home) {
    final inPill = _box(RideSpots.inPill);
    final pill = rectOf(RideSpots.pill, home);
    if (inPill == null || pill == null) return null;
    return rectOf(RideSpots.mark, inPill)?.shift(pill.topLeft);
  }

  RenderBox? _box(RideSpots spot) {
    final context = _boxes[spot];
    if (context == null || !context.mounted) return null;
    final box = context.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize ? box : null;
  }
}

/// Gives the screens the scene that may be over them.
class RideScope extends InheritedWidget {
  const RideScope({
    super.key,
    required this.ride,
    required this.spots,
    required super.child,
  });

  final Ride ride;
  final RideSpotsNow spots;

  static RideScope? _of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RideScope>();

  /// The scene, or null on a screen that is shown alone.
  static Ride? maybeOf(BuildContext context) => _of(context)?.ride;

  @override
  bool updateShouldNotify(RideScope old) => false;
}

/// A place the scene measures. It draws in a layer of its own.
class RideSpot extends StatefulWidget {
  const RideSpot({super.key, required this.at, required this.child});

  final RideSpots at;
  final Widget child;

  @override
  State<RideSpot> createState() => _RideSpotState();
}

class _RideSpotState extends State<RideSpot> {
  RideSpotsNow? _spots;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _spots = RideScope._of(context)?.spots;
    _spots?._boxes[widget.at] = context;
  }

  @override
  void dispose() {
    if (_spots?._boxes[widget.at] == context) _spots!._boxes.remove(widget.at);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: widget.child);
}

/// A ground of the home, which the scene has while it is under it.
class UnderRide extends StatelessWidget {
  const UnderRide({super.key, required this.color, this.child});

  final Color color;
  final Widget? child;

  @override
  Widget build(BuildContext context) => switch (RideScope.maybeOf(context)) {
    null => ColoredBox(color: color, child: child),
    final ride => ValueListenableBuilder(
      valueListenable: ride.bare,
      child: child,
      builder: (context, bare, child) => ColoredBox(
        color: bare ? color.withValues(alpha: 0) : color,
        child: child,
      ),
    ),
  };
}

/// Cuts the home's sky off at its [bottom], a height of the home, and at the
/// scene's ground while that is higher: the page is still on its way up, and the
/// fox would show on the ground between the two.
class RideSkyCut extends StatelessWidget {
  const RideSkyCut({super.key, required this.bottom, required this.child});

  final double bottom;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    clipper: switch (RideScope.maybeOf(context)) {
      null => null,
      final ride => _SkyCut(ride, bottom),
    },
    child: child,
  );
}

class _SkyCut extends CustomClipper<Rect> {
  _SkyCut(this.ride, this.bottom) : super(reclip: ride);

  final Ride ride;
  final double bottom;

  @override
  Rect getClip(Size size) {
    final frame = ride.bare.value ? ride.frame : null;
    final hidden = frame == null ? 0 : bottom - (frame.ground - frame.drop);
    return Rect.fromLTRB(
      0,
      0,
      size.width,
      size.height - math.min(size.height, math.max(0, hidden)),
    );
  }

  @override
  bool shouldReclip(_SkyCut old) => old.ride != ride || old.bottom != bottom;
}

/// The home's own fox: he comes up from behind the page once the rider is out
/// of the screen.
class RideFigure extends StatelessWidget {
  const RideFigure({super.key, required this.child});

  final Widget child;

  /// How far under his ground he begins, in his own height.
  static const under = 1.12;

  /// Out of the screen, where he is made ready without being seen.
  static const _away = 40.0;

  @override
  Widget build(BuildContext context) => switch (RideScope.maybeOf(context)) {
    null => child,
    final ride => ListenableBuilder(
      listenable: ride,
      child: child,
      builder: (context, child) => FractionalTranslation(
        translation: Offset(0, switch (ride.figure) {
          final part? => part * under,
          null => _away,
        }),
        child: child,
      ),
    ),
  };
}

/// The fox who asks where to deliver, with the pin on his phone covered until
/// the logo lands on it.
class RidePin extends StatelessWidget {
  const RidePin({super.key, required this.child});

  final Widget child;

  /// Measured on `fox-scene-locate.svg`, as shares of its frame.
  static const _middle = Offset(0.6887, 0.4613);
  static const _width = 24 / 310;
  static const _patch = Rect.fromLTWH(0.6567, 0.4209, 0.0605, 0.0898);
  static const _turn = 14 * math.pi / 180;
  static const _glass = Color(0xfffdedd8);

  /// Where the logo lands on a fox of this [size]: never under the least width
  /// of the mark.
  static Rect placeIn(Size size) {
    final width = math.max(FoxSize.icon, _width * size.width);
    return Rect.fromCenter(
      center: Offset(_middle.dx * size.width, _middle.dy * size.height),
      width: width,
      height: width * foxMarkSize.height / foxMarkSize.width,
    );
  }

  @override
  Widget build(BuildContext context) => switch (RideScope.maybeOf(context)) {
    null => child,
    final ride => RideSpot(
      at: RideSpots.pin,
      child: RideFigure(
        child: CustomPaint(foregroundPainter: _Patch(ride), child: child),
      ),
    ),
  };
}

class _Patch extends CustomPainter {
  _Patch(this.ride) : super(repaint: ride);

  final Ride ride;

  @override
  void paint(Canvas canvas, Size size) {
    final strength = ride.patch;
    if (strength == 0) return;
    const patch = RidePin._patch;
    final middle = Offset(
      patch.center.dx * size.width,
      patch.center.dy * size.height,
    );
    canvas
      ..save()
      ..translate(middle.dx, middle.dy)
      ..rotate(RidePin._turn)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: patch.width * size.width,
            height: patch.height * size.height,
          ),
          Radius.circular(size.width * 0.02),
        ),
        Paint()..color = RidePin._glass.withValues(alpha: strength),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_Patch old) => old.ride != ride;
}

/// The pill of the place. While the page rises the scene shows a picture of it,
/// since each page is cut off at its own top edge, and the pill opens above it.
class RidePill extends StatelessWidget {
  const RidePill({super.key, required this.child});

  final Widget child;

  /// Out of the screen, where it is drawn for its picture without being seen.
  static const _away = Offset(0, -10000);

  @override
  Widget build(BuildContext context) => switch (RideScope.maybeOf(context)) {
    null => child,
    final ride => RideSpot(
      at: RideSpots.pill,
      child: ValueListenableBuilder(
        valueListenable: ride.bare,
        child: RideSpot(at: RideSpots.inPill, child: child),
        builder: (context, bare, child) => Transform.translate(
          offset: bare ? _away : Offset.zero,
          child: child,
        ),
      ),
    ),
  };
}

/// The mark in the pill, which is not there until the logo has landed.
class RideMarkPlace extends StatelessWidget {
  const RideMarkPlace({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => switch (RideScope.maybeOf(context)) {
    null => child,
    final ride => RideSpot(
      at: RideSpots.mark,
      child: ValueListenableBuilder(
        valueListenable: ride.bare,
        child: child,
        builder: (context, bare, child) {
          // smooth: all or nothing, which takes no layer.
          return Opacity(opacity: bare ? 0 : 1, child: child);
        },
      ),
    ),
  };
}
