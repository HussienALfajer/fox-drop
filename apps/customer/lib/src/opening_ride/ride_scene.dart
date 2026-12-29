import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth.dart';
import '../drawn_at.dart';
import '../fox/fox.dart';
import '../fox/order_motion.dart';
import '../home/place.dart';
import '../location/delivery_point.dart';
import '../notifications/push.dart';
import '../router.dart';
import '../scenery/scenery.dart';
import 'ride.dart';
import 'ride_shapes.dart';
import 'ride_spots.dart';

export 'ride_spots.dart' show RidePin, RideSpot, RideSpots;

/// The opening scene around the app (CU §6.3): the sky and the town under it,
/// the rider and the logo over it, and the app itself between them, which
/// comes up as one piece. Once it is over only the app is left.
class RideLayer extends ConsumerStatefulWidget {
  const RideLayer({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<RideLayer> createState() => _RideLayerState();
}

class _RideLayerState extends ConsumerState<RideLayer>
    with SingleTickerProviderStateMixin {
  late final Ride _ride = ref.read(openingRideProvider);
  late final GoRouter _router = ref.read(routerProvider);
  late final Ticker _ticker = createTicker(_tick);
  final _spots = RideSpotsNow();
  final _home = GlobalKey();
  final _listens = <ProviderSubscription<Object?>>[];

  Duration _last = Duration.zero;
  bool _started = false;

  /// Whether the first screen is known and has been laid out.
  bool _known = false;

  /// The tapped notification's place, which the first screen then is.
  String? _to;

  /// Set when nothing plays: how the logo gives way to the first screen.
  bool? _gently;

  /// What the phone's own bars stand on.
  ({bool orangeTop, bool orangeEnd}) _bars = (orangeTop: true, orangeEnd: true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !_ride.on) return;
    _started = true;
    _ride.cover();
    _router.routerDelegate.addListener(_check);
    _listens.add(ref.listenManual(customerAuth.session, (_, _) => _check()));
    unawaited(_begin(still: MediaQuery.disableAnimationsOf(context)));
  }

  @override
  void dispose() {
    _stopListening();
    _pill?.image.dispose();
    _ticker.dispose();
    super.dispose();
  }

  void _stopListening() {
    if (_started) _router.routerDelegate.removeListener(_check);
    for (final each in _listens) {
      each.close();
    }
    _listens.clear();
  }

  /// How long the phone may take to say what started the app.
  static const _answers = Duration(seconds: 1);

  /// The first screen is built under the still logo: its slow frames would cut
  /// the start of the ride. It gets no longer than [_builds], and its sections
  /// come in [_fills] after it (measured on a Galaxy A56, 2026-12-29).
  final _built = Completer<void>();
  static const _builds = Duration(milliseconds: 300);
  static const _fills = Duration(milliseconds: 150);

  Future<void> _holdStill() async {
    await _built.future.timeout(_builds, onTimeout: () {});
    await Future<void>.delayed(_fills);
  }

  /// A touch does not wait for that either.
  final _touched = Completer<void>();

  void _hurry() {
    if (!_touched.isCompleted) _touched.complete();
    _ride.hurry();
  }

  Future<void> _begin({required bool still}) async {
    final tap = await Future.any([
      ref
          .read(initialTapProvider.future)
          .timeout(_answers, onTimeout: () => null)
          .onError((_, _) => null),
      _touched.future.then((_) => null),
    ]);
    if (!mounted) return;
    _to = tap == null ? null : pushTargetPath(tap);
    if (still || _to != null) {
      _gently = !still;
      return _check();
    }
    await Future.any([_touched.future, _holdStill()]);
    if (!mounted) return;
    _ride.begin();
    unawaited(_ticker.start());
  }

  /// Looks at the first screen once what changed is laid out.
  void _check() {
    if (!mounted || !_ride.on) return;
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || !_ride.on) return;
        _known = _isKnown();
        if (_known && !_built.isCompleted) _built.complete();
        if (_gently case final gently? when _known) _show(gently);
      })
      ..ensureVisualUpdate();
  }

  bool _isKnown() {
    if (!ref.read(customerAuth.session).hasValue) return false;
    if (_router.routerDelegate.currentConfiguration.isError) return true;
    final at = placeOnTop(_router);
    if (at == null || at == '/starting') return false;
    if (at != '/') return true;
    if (_to != null && _to != '/') return false;
    if (_listens.length == 1) {
      _listens.add(ref.listenManual(homeShowsProvider, (_, _) => _check()));
    }
    return ref.read(deliveryPointProvider) is! PointRestoring;
  }

  void _show(bool gently) {
    _gently = null;
    _ride.show(gently: gently);
    if (_ride.on) unawaited(_ticker.start());
    _draw();
    setState(() {});
    if (!_ride.on) _stopListening();
  }

  /// Where the logo goes on the first screen, or null while it is not known.
  RideAim? _look() {
    if (!_known) return null;
    if (placeOnTop(_router) != '/') return RideAim.none;
    final home = _homeBox;
    if (home == null || _spots.rectOf(RideSpots.sky, home) == null) {
      return RideAim.none;
    }
    return switch (ref.read(homeShowsProvider)) {
      HomeOpens() when _spots.markIn(home) != null => RideAim.place,
      HomeAsks(ask: Ask.first)
          when _spots.rectOf(RideSpots.pin, home) != null =>
        RideAim.pin,
      _ => RideAim.none,
    };
  }

  void _tick(Duration now) {
    final phase = _ride.phase;
    final passed = now - _last;
    _last = now;
    _ride.tick(
      passed.inMicroseconds / Duration.microsecondsPerMillisecond,
      _look,
    );
    _draw();
    final frame = _ride.frame!;
    final bars = (
      orangeTop:
          frame.sky.computeLuminance() > 0.3 && frame.sky.b < frame.sky.r,
      orangeEnd: frame.ground >= MediaQuery.sizeOf(context).height,
    );
    if (_ride.phase != phase || bars != _bars) setState(() => _bars = bars);
    if (!_ride.on) {
      _ticker.stop();
      _stopListening();
      _pill?.image.dispose();
      _pill = null;
    }
  }

  RenderBox? get _homeBox =>
      _home.currentContext?.findRenderObject() as RenderBox?;

  /// The last places the home gave, when it changes under the scene.
  double? _sky;
  Rect? _mark;

  /// The picture of the pill, and its own place.
  ({ui.Image image, Rect at})? _pill;

  void _draw() {
    final theme = Theme.of(context);
    final home = _homeBox;
    // As it fades, the places are those of a screen that has gone.
    if (home != null && home.hasSize && _ride.phase != RidePhase.leaves) {
      _sky = _spots.rectOf(RideSpots.sky, home)?.bottom ?? _sky;
      _mark =
          switch (_ride.aim) {
            RideAim.place => _spots.markIn(home),
            RideAim.pin => switch (_spots.rectOf(RideSpots.pin, home)) {
              final fox? => RidePin.placeIn(fox.size).shift(fox.topLeft),
              null => null,
            },
            _ => null,
          } ??
          _mark;
      if (_pill == null && _ride.aim == RideAim.place && _ride.bare.value) {
        final at = _spots.rectOf(RideSpots.pill, home);
        final image = _spots.pictureOfPill(
          MediaQuery.devicePixelRatioOf(context),
        );
        if (at != null && image != null) _pill = (image: image, at: at);
      }
    }
    final size = MediaQuery.sizeOf(context);
    _ride.frame = rideFrame(
      _ride,
      RideStand(
        size: size,
        middle: _middle(size),
        colors: theme.extension<FoxColors>()!,
        night: theme.brightness == Brightness.dark,
        sky: _sky,
        mark: _mark,
      ),
    );
  }

  /// The launch screen is as high as the glass; the app may end over the
  /// phone's own bar at the bottom. In a part of the screen it is the app's.
  double _middle(Size size) {
    final view = View.of(context);
    final glass = view.display.size / view.devicePixelRatio;
    final bar = glass.height - size.height;
    final whole = (glass.width - size.width).abs() < 1 && bar >= 0 && bar < 80;
    return (whole ? glass.height : size.height) / 2;
  }

  SystemUiOverlayStyle _barsOver(ThemeData theme) {
    final colors = theme.extension<FoxColors>()!;
    final home = sceneryBars(theme, under: colors.canvas);
    return home.copyWith(
      statusBarIconBrightness: _bars.orangeTop ? Brightness.light : null,
      statusBarBrightness: _bars.orangeTop ? Brightness.dark : null,
      systemNavigationBarColor: _bars.orangeEnd ? colors.action : null,
      systemNavigationBarIconBrightness: _bars.orangeEnd
          ? Brightness.light
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final on = _ride.on;
    final leaves = _ride.phase == RidePhase.leaves;
    // A turned phone or the night coming meanwhile.
    if (on) _draw();
    return RideScope(
      ride: _ride,
      spots: _spots,
      child: Stack(
        fit: StackFit.expand,
        children: [
          KeyedSubtree(
            key: const ValueKey('under'),
            child: on && !leaves
                ? CustomPaint(painter: _Under(_ride))
                : const SizedBox.shrink(),
          ),
          ListenableBuilder(
            key: const ValueKey('app'),
            listenable: _ride,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, _ride.bare.value ? _ride.frame?.drop ?? 0 : 0),
              child: child,
            ),
            child: RepaintBoundary(key: _home, child: widget.child),
          ),
          if (on)
            AnnotatedRegion<SystemUiOverlayStyle>(
              key: const Key('ride'),
              value: _barsOver(Theme.of(context)),
              // The touch ends the scene, and presses nothing under it.
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => _hurry(),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (leaves) CustomPaint(painter: _Under(_ride)),
                    _Rider(ride: _ride),
                    CustomPaint(painter: _Pill(_ride, () => _pill)),
                    CustomPaint(painter: _Logo(_ride)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The sky, the town he rides through, the page's ground and the name.
class _Under extends CustomPainter {
  _Under(this.ride) : super(repaint: ride);

  final Ride ride;

  static final _letters = [for (final data in rideName) glyphPath(data)];
  static const _place = Offset(85, 664);
  static const _width = 220.0;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = ride.frame;
    if (frame == null) return;
    final strength = frame.strength;
    canvas
      ..clipRect(Offset.zero & size)
      ..drawColor(frame.sky.withValues(alpha: strength), BlendMode.srcOver);
    for (final town in frame.towns) {
      final ink = frame.ink.withValues(alpha: town.strength * strength);
      final from = (town.shift / townWidth).floor();
      final to = (town.shift + size.width / town.scale) / townWidth;
      for (var tile = from; tile < to; tile++) {
        canvas
          ..save()
          ..translate(
            (tile * townWidth - town.shift) * town.scale,
            frame.road - townHeight * town.scale,
          )
          ..scale(town.scale);
        paintTown(canvas, ink);
        canvas.restore();
      }
    }
    canvas.drawRect(
      Rect.fromLTRB(0, frame.ground, size.width, size.height),
      Paint()..color = frame.groundColor.withValues(alpha: strength),
    );
    final part = _width * frame.unit / rideNameSize.width;
    canvas
      ..translate(
        size.width / 2 + (_place.dx - 195) * frame.unit,
        size.height / 2 + (_place.dy - 422) * frame.unit,
      )
      ..scale(part);
    for (final (at, letter) in frame.letters.indexed) {
      if (letter.strength == 0) continue;
      canvas
        ..save()
        ..translate(0, letter.under * frame.unit / part)
        ..drawPath(
          _letters[at],
          Paint()
            ..color = frame.nameColor.withValues(
              alpha: letter.strength * strength,
            ),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Under old) => old.ride != ride;
}

/// The fox on his scooter, one whole drawing, with the wind and the dust behind
/// him.
class _Rider extends StatelessWidget {
  const _Rider({required this.ride});

  final Ride ride;

  static const _size = 250.0;

  @override
  Widget build(BuildContext context) {
    final size = _size * (ride.frame?.unit ?? 1);
    final fox = DrawnAt(
      part: Fox.partAt(size),
      child: FittedBox(child: FoxLayer(OrderStage.riding.layer('fox'))),
    );
    return Align(
      alignment: Alignment.topLeft,
      child: SizedBox.square(
        dimension: size,
        child: ListenableBuilder(
          listenable: ride,
          child: fox,
          builder: (context, fox) {
            final frame = ride.frame!;
            final box = frame.rider;
            final scale = (box?.width ?? size) / size;
            // smooth: he is small, and fades only when the scene is cut short.
            return Opacity(
              opacity: frame.strength,
              child: Transform(
                transform: Matrix4.translationValues(
                  // Out of the screen he is made ready without being seen.
                  box?.left ?? -4 * size,
                  box?.top ?? 0,
                  0,
                )..scaleByDouble(scale, scale, 1, 1),
                child: CustomPaint(
                  painter: _Air(ride),
                  child: Transform.rotate(
                    angle: frame.lean * math.pi / 180,
                    alignment: const Alignment(-0.16, 0.86),
                    child: fox,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Air extends CustomPainter {
  _Air(this.ride) : super(repaint: ride);

  final Ride ride;

  static const _lines = [
    Rect.fromLTWH(226, 92, 44, 5),
    Rect.fromLTWH(212, 176, 58, 5),
    Rect.fromLTWH(200, 206, 34, 5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final frame = ride.frame;
    if (frame == null) return;
    Paint light(double strength) =>
        Paint()..color = FoxColors.day.canvas.withValues(alpha: strength);
    canvas.scale(size.width / _Rider._size);
    for (final (at, line) in _lines.indexed) {
      final t = frame.wind[at];
      if (t == null) continue;
      final comes = math.min(1.0, t / 0.3);
      final goes = math.max(0.0, (t - 0.3) / 0.7);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: line.center.translate(-14 * (1 - comes) + 46 * goes, 0),
            width: line.width * (0.4 + 0.6 * comes - 0.3 * goes),
            height: line.height,
          ),
          const Radius.circular(FoxRadius.full),
        ),
        light(goes > 0 ? 1 - goes : comes),
      );
    }
    for (final (at, part) in frame.puffs.indexed) {
      if (part == null) continue;
      final t = Curves.easeOut.transform(part);
      canvas.drawCircle(
        Offset(197 + (26 + at * 20) * t, 233 - (6 + at * 9) * t),
        11 * (0.2 + (0.9 + at * 0.25) * t),
        light(0.95 * (1 - t)),
      );
    }
  }

  @override
  bool shouldRepaint(_Air old) => old.ride != ride;
}

/// The pill of the place, which opens in its own place before the page is up.
class _Pill extends CustomPainter {
  _Pill(this.ride, this.picture) : super(repaint: ride);

  final Ride ride;
  final ({ui.Image image, Rect at})? Function() picture;

  @override
  void paint(Canvas canvas, Size size) {
    final (:strength, :scale) = ride.pill;
    final pill = picture();
    if (pill == null || strength == 0 || !ride.bare.value) return;
    final (:image, :at) = pill;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Rect.fromCenter(
        center: at.center,
        width: at.width * scale,
        height: at.height * scale,
      ),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, strength)
        ..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_Pill old) => old.ride != ride;
}

/// The logo, and the ring of its landing.
class _Logo extends CustomPainter {
  _Logo(this.ride) : super(repaint: ride);

  final Ride ride;

  static final _drop = glyphPath(rideDrop);

  /// The light in it is a little smaller, so none of it shows around the edge
  /// (`mark-orange-on-ivory-drop.svg`).
  static const _less = 0.985;
  static const _middle = Offset(626.5, 626);
  static const _rim = 130.0;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = ride.frame;
    if (frame == null) return;
    final mark = frame.mark;
    final strength = mark.strength * frame.strength;
    if (frame.ping case final ping?) {
      final t = Curves.easeOut.transform(ping);
      canvas.drawCircle(
        mark.rect.center,
        20.5 * (0.5 + 1.2 * t),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (0.5 + 1.2 * t)
          ..color = frame.pingColor.withValues(
            alpha: 0.7 * (1 - t) * frame.strength,
          ),
      );
    }
    if (strength == 0) return;
    final part = mark.rect.width / foxMarkSize.width;
    canvas
      ..translate(mark.rect.center.dx, mark.rect.center.dy)
      ..scale(part * mark.wide, part * mark.high)
      ..translate(-foxMarkSize.width / 2, -foxMarkSize.height / 2);
    if (mark.rim > 0) {
      canvas.drawPath(
        _drop,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _rim
          ..color = FoxColors.day.canvas.withValues(alpha: mark.rim * strength),
      );
    }
    canvas
      ..save()
      ..translate(_middle.dx, _middle.dy)
      ..scale(_less)
      ..translate(-_middle.dx, -_middle.dy)
      ..drawPath(_drop, Paint()..color = mark.inner.withValues(alpha: strength))
      ..restore()
      ..drawPath(
        foxMarkShape,
        Paint()..color = mark.body.withValues(alpha: strength),
      );
  }

  @override
  bool shouldRepaint(_Logo old) => old.ride != ride;
}
