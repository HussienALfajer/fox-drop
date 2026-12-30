import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../fox/in_sight.dart';
import '../fox/loop.dart';
import '../home/parts.dart';
import '../location/pin.dart';
import '../location/still_map.dart';
import 'following.dart';
import 'rider.dart';

export 'following.dart';

/// The map under the captain (`packages/core_maps`); tests draw a fake.
final rideMapProvider = Provider<RideMapBuilder>(
  (ref) => maplibreRideMap(mapStyleOf),
);

/// The map on the order screen from the pickup until the order ends (CU
/// §11.3): the fox rides where the captain rides, to the customer's pin.
/// Nothing shows until the first read answers.
///
/// Closed, a press opens it and a drag scrolls the page; [wide], it is dragged
/// and pinched, and the phone's back closes it first. Its place on the screen
/// is the caller's.
class CaptainMap extends ConsumerStatefulWidget {
  const CaptainMap({
    super.key,
    required this.orderId,
    required this.rides,
    required this.height,
    required this.wide,
    required this.onWide,
    this.covered = EdgeInsets.zero,
  });

  final String orderId;

  /// Whether he comes on a motorbike; the fox rides only then.
  final bool rides;
  final double height;
  final bool wide;
  final ValueChanged<bool> onWide;

  /// How much of it others cover.
  final EdgeInsets covered;

  @override
  ConsumerState<CaptainMap> createState() => _CaptainMapState();
}

/// What the map was last fitted to; another one is fitted anew.
typedef _Fitted = ({bool wide, bool line, bool seen, bool old, Size size});

class _CaptainMapState extends ConsumerState<CaptainMap> {
  /// How often the line, the names and the words follow him.
  static const _often = Duration(milliseconds: 250);
  static const _moves = Duration(milliseconds: 900);

  final _loop = EndlessLoop(RiderBeat.length);
  Timer? _tick;

  Following? _following;
  Size _size = Size.zero;
  bool _small = false;
  bool _large = false;
  bool _still = false;
  bool _active = false;

  RiderArt? _art;
  (double, double)? _artOf;

  final _sight = ValueNotifier<RideSight?>(null);
  RiderFace? _face;
  final _camera = ValueNotifier<MapCamera?>(null);
  final _drawing = ValueNotifier(const RideDrawing());
  Object? _drawn;

  /// What is said: the metres left, and the minutes of an old position.
  final _said = ValueNotifier<({int? metres, int? minutes})>((
    metres: null,
    minutes: null,
  ));

  MoveMap? _move;
  _Fitted? _fitted;
  DateTime? _movesUntil;
  int _fingers = 0;

  /// Whether the customer moved the map: it stays where they left it.
  bool _free = false;

  @override
  void initState() {
    super.initState();
    _loop.addListener(_ride);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _small = shortPhone(context);
    _large = MediaQuery.textScalerOf(context).scale(10) > 11.5;
    _still = MediaQuery.disableAnimationsOf(context);
    final art = (
      _small ? Rider.smallSide : Rider.side,
      MediaQuery.devicePixelRatioOf(context),
    );
    if (art != _artOf) {
      _artOf = art;
      unawaited(_load(art));
    }
  }

  @override
  void didUpdateWidget(CaptainMap old) {
    super.didUpdateWidget(old);
    if (old.wide && !widget.wide) _free = false;
  }

  @override
  void dispose() {
    _tick?.cancel();
    _loop.dispose();
    _art?.dispose();
    _sight.dispose();
    _camera.dispose();
    _drawing.dispose();
    _said.dispose();
    super.dispose();
  }

  Future<void> _load((double, double) of) async {
    final (side, ratio) = of;
    final art = await RiderArt.load(context, side: side, ratio: ratio);
    if (!mounted || of != _artOf) return art.dispose();
    final before = _art;
    setState(() => _art = art);
    // The picture on the screen is painted once more before it goes.
    WidgetsBinding.instance.addPostFrameCallback((_) => before?.dispose());
  }

  DateTime get _now => ref.read(serverClockProvider).now();

  _View get _view => _View(
    size: _size,
    covered: widget.covered,
    wide: widget.wide,
    small: _small,
    large: _large,
  );

  /// Where he is now, and which way he looks.
  RideSight? _ride() {
    final sight = _following?.ride.sight(_now, landed: _still);
    if (sight != null) {
      _face = _face?.next(sight.heading) ?? RiderFace.of(sight.heading);
    }
    // One who stands is not painted again.
    final before = _sight.value;
    if (before?.point != sight?.point ||
        before?.heading != sight?.heading ||
        before?.bend != sight?.bend ||
        before?.old != sight?.old ||
        before?.speed != sight?.speed) {
      _sight.value = sight;
    }
    return sight;
  }

  /// Everything that follows him, a few times a second.
  void _look() {
    if (!mounted || _following == null || _size.isEmpty) return;
    final sight = _ride();
    _said.value = (
      metres: switch (sight?.left) {
        final left? => spokenMetres(left),
        null => null,
      },
      minutes: sight != null && sight.old ? sight.age.inMinutes : null,
    );
    _steer(sight);
    _draw(sight);
    _run();
  }

  void _run() {
    final sight = _sight.value;
    _active && !_still && sight != null && !sight.old
        ? _loop.run()
        : _loop.stop();
  }

  void _turn({required bool active}) {
    if (active == _active) return;
    _active = active;
    _tick?.cancel();
    _tick = active ? Timer.periodic(_often, (_) => _look()) : null;
    if (active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _look());
    } else {
      _loop.stop();
    }
  }

  MapFrame _fit(RideSight? sight) =>
      _view.fit(sight, _following!.destination, _following!.restaurant);

  _Fitted _fittedTo(RideSight? sight) => (
    wide: widget.wide,
    line: sight?.ahead != null,
    seen: sight != null,
    old: sight?.old ?? false,
    size: _size,
  );

  /// The map stays still under him. It is fitted anew when what is shown is
  /// another thing, when what is left has become small, or when he would leave
  /// what is seen.
  void _steer(RideSight? sight) {
    final move = _move;
    final camera = _camera.value;
    if (_free || move == null || camera == null) return;
    final now = _now;
    final to = _fittedTo(sight);
    final before = _fitted!;
    if (to == before) {
      if (_movesUntil case final until? when now.isBefore(until)) return;
      if (sight == null) return;
    }
    final fit = _fit(sight);
    if (to == before) {
      final at = MapFrame(camera, _size);
      final closer = fit.camera.zoom - camera.zoom > _View.closesIn;
      final away = at.place(fit.camera.centre) - _size.center(Offset.zero);
      final other =
          (fit.camera.zoom - camera.zoom).abs() > 0.02 || away.distance > 4;
      if (!closer && !(other && _view.loses(at.place(sight!.point)))) return;
    }
    _fitted = to;
    // Its size changes at once, so the map does too.
    final over = _still || to.size != before.size ? null : _moves;
    _movesUntil = over == null ? null : now.add(over);
    move(fit.camera, over: over);
  }

  void _draw(RideSight? sight) {
    final camera = _camera.value;
    if (camera == null) return;
    // What has not changed is not written to the map again.
    final now = (
      sight?.point,
      sight?.ahead?.length,
      sight?.behind.length,
      sight?.old,
      camera,
      _size,
      _free,
    );
    if (now == _drawn) return;
    _drawn = now;
    final following = _following!;
    _drawing.value = RideDrawing(
      ahead: sight?.ahead,
      dotted: sight != null && sight.ahead == null
          ? [sight.point, following.destination]
          : null,
      // Without a way he goes from place to place, not along the streets.
      behind: sight?.ahead == null ? const [] : sight!.behind,
      rooms: _rooms(MapFrame(camera, _size), sight),
    );
  }

  /// Half of each of the three squares that the old position's words take.
  static const _wordsRoom = 20.0;

  /// Where a name would lie under something.
  List<({GeoPoint at, double side})> _rooms(MapFrame frame, RideSight? sight) {
    final view = _view;
    final pin = frame.place(_following!.destination);
    final boxes = [
      Rect.fromCenter(
        center: pin - Offset(0, view.pin / 2),
        width: view.pin,
        height: view.pin,
      ),
      if (sight != null) ...[
        Rider.roomOf(
          frame.place(sight.point),
          rides: widget.rides,
          side: view.rider,
        ),
        if (sight.old)
          for (final x in const [-1, 0, 1])
            Rect.fromCircle(
              center:
                  frame.place(sight.point) +
                  Offset(x * 2 * _wordsRoom, widget.rides ? 28 : -44),
              radius: _wordsRoom,
            ),
      ],
      if (_signAt(frame, view, sight) case final sign?)
        Rect.fromCircle(center: sign, radius: _MarksPainter.sign),
      ...view.buttons(free: _free),
    ];
    return [
      for (final box in boxes)
        (at: frame.pointAt(box.center), side: box.longestSide),
    ];
  }

  /// The restaurant's sign is seen whole or not at all.
  Offset? _signAt(MapFrame frame, _View view, RideSight? sight) {
    final at = frame.place(_following!.restaurant);
    const edge = _MarksPainter.sign + 2;
    final sees = Rect.fromLTRB(
      edge,
      view.covered.top + (view.covered.top == 0 ? edge : view.signTop),
      _size.width - edge,
      _size.height - view.covered.bottom - edge,
    );
    if (!sees.contains(at)) return null;
    if (view.buttons(free: _free).any((b) => b.inflate(edge).contains(at))) {
      return null;
    }
    if (sight == null) return at;
    if (sight.old && widget.rides) return null;
    final him = frame.place(sight.point) - Offset(0, widget.rides ? 26 : 0);
    return (at - him).distance < (widget.rides ? 56 : 44) ? null : at;
  }

  void _onCamera(MapCamera camera) {
    _camera.value = camera;
    if (_fingers > 0 && widget.wide && !_free) setState(() => _free = true);
  }

  void _toCaptain() {
    setState(() => _free = false);
    final sight = _sight.value;
    _fitted = _fittedTo(sight);
    final over = _still ? null : _moves;
    _movesUntil = over == null ? null : _now.add(over);
    _move?.call(_fit(sight).camera, over: over);
  }

  /// Before the map is there: where it begins.
  void _begin(Size size) {
    final changed = size != _size;
    _size = size;
    if (_camera.value == null) {
      final sight = _ride();
      _fitted = _fittedTo(sight);
      _camera.value = _fit(sight).camera;
    } else if (changed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _look());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(followingProvider(widget.orderId), (_, _) {
      // After this frame, which may be the first one with a map.
      WidgetsBinding.instance.addPostFrameCallback((_) => _look());
      WidgetsBinding.instance.scheduleFrame();
    });
    final following = ref.watch(followingProvider(widget.orderId)).value;
    if (following == null) return const SizedBox.shrink();
    if (_following?.ride != following.ride) _face = null;
    _following = following;
    final front = ModalRoute.isCurrentOf(context) ?? true;
    return PopScope(
      canPop: !widget.wide,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) widget.onWide(false);
      },
      child: SizedBox(
        key: const Key('captain-map'),
        height: widget.height,
        child: InSight(
          builder: (context, inSight) {
            _turn(active: inSight && front);
            return LayoutBuilder(
              builder: (context, box) {
                _begin(box.biggest);
                return _shown(context);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _shown(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final night = theme.brightness == Brightness.dark;
    final view = _view;
    final following = _following!;
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        ValueListenableBuilder(
          valueListenable: _said,
          builder: (context, said, child) => Semantics(
            container: true,
            label: [
              switch (said.metres) {
                final metres? => l10n.customerCaptainAway(
                  l10n.formatDistance(metres),
                ),
                null => l10n.customerCaptainOnMap,
              },
              if (said.minutes case final minutes?)
                l10n.customerCaptainLastSeen(minutes),
            ].join('، '),
            child: child,
          ),
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.wide ? null : () => widget.onWide(true),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(
                    ignoring: !widget.wide,
                    child: Listener(
                      onPointerDown: (_) => _fingers++,
                      onPointerUp: (_) => _fingers--,
                      onPointerCancel: (_) => _fingers--,
                      child: ref.watch(rideMapProvider)(
                        look: mapLookOf(context),
                        colours: RideColours(
                          line: colors.pick,
                          edge: night ? colors.canvas : colors.surface,
                          behind: colors.text2,
                        ),
                        initial: _camera.value!,
                        drawing: _drawing,
                        onReady: (move) => _move = move,
                        onCamera: _onCamera,
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _MarksPainter(
                          this,
                          view: view,
                          pin: following.destination,
                          colors: colors,
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        key: const Key('captain'),
                        painter: _RiderPainter(
                          this,
                          art: _art,
                          rides: widget.rides,
                          view: view,
                          pin: following.destination,
                          colors: colors,
                          night: night,
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(child: _oldWords(l10n, colors)),
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: FoxSpace.sm,
          bottom: FoxSpace.xs + view.covered.bottom,
          child: const MapCredit(),
        ),
        PositionedDirectional(
          start: _View.buttonSide,
          bottom: _View.buttonBottom + view.covered.bottom,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: _View.buttonGap,
            children: [
              if (_free)
                FoxRoundButton(
                  key: const Key('map-to-captain'),
                  glyph: FoxGlyph.locate,
                  label: l10n.customerMapToCaptain,
                  onPressed: _toCaptain,
                ),
              FoxRoundButton(
                key: const Key('map-wide'),
                glyph: widget.wide ? FoxGlyph.shrink : FoxGlyph.grow,
                label: widget.wide
                    ? l10n.customerMapClose
                    : l10n.customerMapOpen,
                onPressed: () => widget.onWide(!widget.wide),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// «آخر موقع قبل 4 د», by him.
  Widget _oldWords(AppLocalizations l10n, FoxColors colors) =>
      ValueListenableBuilder(
        valueListenable: _said,
        builder: (context, said, _) => switch (said.minutes) {
          null => const SizedBox.shrink(),
          final minutes => CustomSingleChildLayout(
            delegate: _ByHim(this, below: widget.rides),
            child: Container(
              key: const Key('captain-last-seen'),
              padding: const EdgeInsets.symmetric(
                horizontal: FoxSpace.md,
                vertical: FoxSpace.xs,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(FoxRadius.full),
                border: Border.all(
                  color: colors.outline,
                  width: FoxStroke.thin,
                ),
              ),
              child: Text(
                l10n.customerCaptainLastSeen(minutes),
                style: FoxType.label.copyWith(color: colors.text),
              ),
            ),
          ),
        },
      );
}

/// What of the map can be seen, and how what is on it is fitted there.
class _View {
  const _View({
    required this.size,
    required this.covered,
    required this.wide,
    required this.small,
    required this.large,
  });

  final Size size;
  final EdgeInsets covered;
  final bool wide;
  final bool small;
  final bool large;

  double get rider => small ? Rider.smallSide : Rider.side;
  double get pin => small ? PlaceMap.lowPin : PlaceMap.tallPin;

  /// Clear of the time that stands over the map.
  double get signTop => 78;

  static const buttonSide = FoxSpace.lg;
  static const buttonBottom = FoxSpace.md;
  static const buttonGap = 10.0;

  /// He is brought closer once this much is won: 1.22 times.
  static const closesIn = 0.2869;

  static const _farthest = 14.23;
  static const _least = 40.0;

  /// The buttons, on the start side: the right, in Arabic.
  Iterable<Rect> buttons({required bool free}) sync* {
    for (var i = 0; i < (free ? 2 : 1); i++) {
      yield Rect.fromLTWH(
        size.width - buttonSide - FoxSize.touch,
        size.height -
            covered.bottom -
            buttonBottom -
            FoxSize.touch -
            i * (FoxSize.touch + buttonGap),
        FoxSize.touch,
        FoxSize.touch,
      );
    }
  }

  /// [above] the pin he needs room for his height, and [old] for the words
  /// under him, beside the button.
  Rect _free({required bool above, required bool old}) {
    final box = Rect.fromLTRB(
      wide ? 44 : 58,
      covered.top +
          (wide
              ? 90
              : large
              ? 66
              : 50) +
          (above ? (small ? 24 : 48) : (small ? 10 : 20)),
      size.width -
          (wide
              ? 44
              : large
              ? 150
              : old
              ? 136
              : 98),
      size.height - covered.bottom - (wide ? 110 : (small ? 44 : 50)),
    );
    // A map that is hardly there still shows him in its middle.
    return box.width > _least && box.height > _least
        ? box
        : Rect.fromCenter(
            center: size.center(Offset.zero),
            width: _least,
            height: _least,
          );
  }

  MapFrame fit(RideSight? sight, GeoPoint pin, GeoPoint restaurant) {
    final points = [
      pin,
      if (sight != null) sight.point,
      ...?sight?.ahead,
      if (wide || sight == null) restaurant,
      if (wide) ...?sight?.behind,
    ];
    // The nearer he is, the closer the map: up to the last street.
    final base = small && !wide ? 1.1 : 1.35;
    final metres = sight == null
        ? 1000.0
        : sight.left ?? sight.point.metresTo(pin);
    final closest = (base * 150 / math.max(1, metres)).clamp(base, 2.2);
    return MapFrame.around(
      points,
      size: size,
      free: _free(
        above: sight != null && sight.point.latitude > pin.latitude,
        old: sight?.old ?? false,
      ),
      farthest: _farthest,
      closest: _zoomOf(closest),
    );
  }

  /// The zoom at which one point of the screen is 1 / [scale] of a metre.
  static double _zoomOf(double scale) =>
      math.log(62837 * scale / 0.982) / math.ln2;

  /// Whether he stands at [at] where he is hardly seen.
  bool loses(Offset at) =>
      at.dx < 44 ||
      at.dx > size.width - 60 ||
      at.dy < covered.top + (small ? 76 : 90) ||
      at.dy > size.height - covered.bottom - 40;
}

/// The pin and the restaurant's sign, on their places under any camera.
class _MarksPainter extends CustomPainter {
  _MarksPainter(
    this.map, {
    required this.view,
    required this.pin,
    required this.colors,
  }) : super(repaint: Listenable.merge([map._camera, map._drawing]));

  final _CaptainMapState map;
  final _View view;
  final GeoPoint pin;
  final FoxColors colors;

  static const sign = 20.0;
  static const _signEdge = 3.0;
  static const _grid = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = MapFrame(map._camera.value!, size);
    if (map._signAt(frame, view, map._sight.value) case final at?) {
      const scale = FoxSize.iconSm / _grid;
      canvas
        ..drawCircle(at, sign, Paint()..color = colors.surface)
        ..drawCircle(at, sign - _signEdge, Paint()..color = colors.pick)
        ..save()
        ..translate(at.dx - FoxSize.iconSm / 2, at.dy - FoxSize.iconSm / 2)
        ..drawPath(
          _shop.transform(Matrix4.diagonal3Values(scale, scale, 1).storage),
          Paint()
            ..color = colors.onPick
            ..style = PaintingStyle.stroke
            ..strokeWidth = FoxStroke.icon
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        )
        ..restore();
    }
    paintPin(canvas, frame.place(pin), height: view.pin, colors: colors);
  }

  static final _shop = glyphPath(
    '${FoxGlyph.shop.line} ${FoxGlyph.shop.ember ?? ''} ${FoxGlyph.shop.gap}',
  );

  @override
  bool shouldRepaint(_MarksPainter old) => true;
}

/// The captain, alone in his layer: it is painted anew in every frame.
class _RiderPainter extends CustomPainter {
  _RiderPainter(
    this.map, {
    required this.art,
    required this.rides,
    required this.view,
    required this.pin,
    required this.colors,
    required this.night,
  }) : super(repaint: Listenable.merge([map._sight, map._camera, map._loop]));

  final _CaptainMapState map;
  final RiderArt? art;
  final bool rides;
  final _View view;
  final GeoPoint pin;
  final FoxColors colors;
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    final sight = map._sight.value;
    if (sight == null) return;
    final frame = MapFrame(map._camera.value!, size);
    final at = frame.place(sight.point);
    Rider(
      face: rides ? map._face : null,
      heading: sight.heading,
      bend: sight.bend,
      goes: sight.speed > 0,
      old: sight.old,
      scale: sizeNear((at - frame.place(pin)).distance),
      beat: map._still ? null : map._loop.value,
    ).paint(
      canvas,
      at,
      art: art,
      side: view.rider,
      colors: colors,
      night: night,
    );
  }

  @override
  bool shouldRepaint(_RiderPainter old) => true;
}

/// Under his wheels, or over the circle with his head; never out of the map.
class _ByHim extends SingleChildLayoutDelegate {
  _ByHim(this.map, {required this.below})
    : super(relayout: Listenable.merge([map._camera, map._sight]));

  final _CaptainMapState map;
  final bool below;

  static const _under = 14.0;
  static const _over = 33.0;
  static const _side = FoxSpace.sm;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(const EdgeInsets.all(_side));

  @override
  Offset getPositionForChild(Size size, Size child) {
    final sight = map._sight.value;
    if (sight == null) return Offset.zero;
    final at = MapFrame(map._camera.value!, size).place(sight.point);
    final top = at.dy + (below ? _under : -_over - child.height);
    // Beside the buttons, never under one.
    var end = size.width - _side;
    for (final button in map._view.buttons(free: map._free)) {
      if (top < button.bottom && top + child.height > button.top) {
        end = button.left - _side;
      }
    }
    return Offset(
      (at.dx - child.width / 2).clamp(
        _side,
        math.max(_side, end - child.width),
      ),
      top,
    );
  }

  @override
  bool shouldRelayout(_ByHim old) => old.below != below || old.map != map;
}
