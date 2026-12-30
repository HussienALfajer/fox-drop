import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../account/addresses.dart';
import '../account/addresses_screen.dart';
import '../checkout/checkout.dart';
import '../location/delivery_point.dart';
import '../location/pin.dart';
import '../location/position.dart';
import '../router.dart';
import '../still_fade.dart';
import 'parts.dart';
import 'place.dart';

/// Opens the map at the point the customer has, else at the city; null when
/// they came back without a point (CU §7.1).
Future<GeoPoint?> choosePointOnMap(
  BuildContext context,
  DeliveryPointState state,
) => context.push<GeoPoint>(
  pinPath(switch (shownPlace(state)) {
    PointChecked(:final point) => MapCamera(point, streetZoom),
    _ => const MapCamera(cityCentre, cityZoom),
  }),
);

/// A button that the place's panel grows out of, and goes back into.
class PlacePanelOrigin extends StatefulWidget {
  const PlacePanelOrigin({
    super.key,
    required this.builder,
    this.radius,
    this.checkout = false,
    this.onChosen,
  });

  final Widget Function(BuildContext context, VoidCallback open) builder;

  /// The corners of what is pressed; round when null.
  final double? radius;

  /// Whether it is checkout's address that is chosen, and not where to browse.
  final bool checkout;

  /// Once another place is chosen.
  final VoidCallback? onChosen;

  @override
  State<PlacePanelOrigin> createState() => PlacePanelOriginState();
}

class PlacePanelOriginState extends State<PlacePanelOrigin> {
  bool _open = false;

  void open() {
    if (_open) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    final box = context.findRenderObject()! as RenderBox;
    final route = _PanelRoute(
      from:
          box.localToGlobal(
            Offset.zero,
            ancestor: navigator.context.findRenderObject(),
          ) &
          box.size,
      pressed: InheritedTheme.captureAll(
        context,
        MediaQuery(
          // As it is now: a copy does not follow the phone.
          data: context.getInheritedWidgetOfExactType<MediaQuery>()!.data,
          child: widget.builder(context, () {}),
        ),
      ),
      radius: widget.radius,
      checkout: widget.checkout,
      onChosen: widget.onChosen,
      ground: Theme.of(context).extension<FoxColors>()!.surface,
      still: MediaQuery.disableAnimationsOf(context),
      label: AppLocalizations.of(context).signInClose,
    );
    final point = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(deliveryPointProvider.notifier);
    setState(() => _open = true);
    unawaited(navigator.push(route));
    // A choice still on its way does not change the place behind them.
    unawaited(route.popped.then((_) => point.callOff()));
    // What was pressed is in the panel's place until it is back.
    unawaited(
      route.completed.then((_) {
        if (mounted) setState(() => _open = false);
      }),
    );
  }

  @override
  Widget build(BuildContext context) => Visibility.maintain(
    visible: !_open,
    child: widget.builder(context, open),
  );
}

/// The panel on its way out of what was pressed ([from], [pressed]) to its own
/// place at the top of the screen.
class _PanelRoute extends PopupRoute<void> {
  _PanelRoute({
    required this.from,
    required this.pressed,
    required this.radius,
    required this.checkout,
    required this.onChosen,
    required this.ground,
    required this.still,
    required this.label,
  });

  final Rect from;
  final Widget pressed;
  final double? radius;
  final bool checkout;
  final VoidCallback? onChosen;
  final Color ground;
  final bool still;
  final String label;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => label;

  @override
  Duration get transitionDuration => still ? Duration.zero : FoxMotion.close;

  @override
  Simulation? createSimulation({required bool forward}) => still
      ? null
      : SpringSimulation(
          FoxMotion.sheet,
          controller!.value,
          forward ? 1 : 0,
          0,
          snapToEnd: true,
        );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => PlacePanel(onDone: _close, checkout: checkout, onChosen: onChosen);

  /// Closes this panel alone, and once: a place may arrive while it is on its
  /// way out, or while a page is over it.
  void _close() {
    if (!isActive) return;
    if (isCurrent) {
      navigator!.pop();
    } else {
      navigator!.removeRoute(this);
    }
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _Growing(
    animation: animation,
    from: from,
    radius: radius ?? from.height / 2,
    pressed: pressed,
    child: child,
  );
}

class _Growing extends StatelessWidget {
  const _Growing({
    required this.animation,
    required this.from,
    required this.radius,
    required this.pressed,
    required this.child,
  });

  final Animation<double> animation;
  final Rect from;
  final double radius;
  final Widget pressed;
  final Widget child;

  /// How small its content may be drawn while it is narrow.
  static const _least = 0.6;

  static double _share(double p, double start, double length) =>
      ((p - start) / length).clamp(0, 1);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.viewPaddingOf(context);
    final width = size.width - 2 * FoxSpace.md;
    final top = math.max(padding.top, FoxSpace.xl);
    final most = size.height - top - padding.bottom - FoxSpace.lg;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final p = animation.value.clamp(0.0, 1.0);
        final shown = _share(p, 0.08, 0.42);
        final x = lerpDouble(from.left, FoxSpace.md, p)!;
        final y = lerpDouble(from.top, top, p)!;
        final wide = lerpDouble(from.width, width, p)!;
        final scale = math.max(_least, wide / width);
        final left = x + (wide - width * scale) / 2;
        final frame = _Frame(
          side: (x - left) / scale,
          from: from.height,
          p: p,
          scale: scale,
          radius: lerpDouble(radius, FoxRadius.xl, p)! / scale,
        );
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: colors.scrim.withValues(alpha: colors.scrim.a * p),
                ),
              ),
            ),
            Positioned(
              left: left,
              top: y,
              width: width,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.topLeft,
                child: IgnorePointer(
                  ignoring: p < 0.75,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: most),
                    child: CustomPaint(
                      painter: _FramePainter(frame, colors),
                      child: ClipRRect(
                        clipper: frame,
                        // Its ground over it gives the colours of its content
                        // fading, without a layer of its own.
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            color: shown < 1
                                ? colors.surface.withValues(alpha: 1 - shown)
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
            ),
            if (p < 0.25)
              Positioned(
                left: x,
                top: y,
                width: from.width,
                height: from.height,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Transform.scale(
                      scale: wide / from.width,
                      alignment: Alignment.topLeft,
                      child: StillFade(
                        opacity: 1 - _share(p, 0, 0.25),
                        floats: true,
                        child: pressed,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// How much of the panel shows on its way: all its width at the end, and its
/// height from the pressed part's to its own.
class _Frame extends CustomClipper<RRect> {
  const _Frame({
    required this.side,
    required this.from,
    required this.p,
    required this.scale,
    required this.radius,
  });

  final double side;
  final double from;
  final double p;
  final double scale;
  final double radius;

  @override
  RRect getClip(Size size) => RRect.fromLTRBR(
    side,
    0,
    size.width - side,
    math.min(size.height, lerpDouble(from, size.height, p)! / scale),
    Radius.circular(radius),
  );

  @override
  bool shouldReclip(_Frame old) =>
      old.p != p || old.side != side || old.scale != scale || old.from != from;
}

class _FramePainter extends CustomPainter {
  const _FramePainter(this.frame, this.colors);

  final _Frame frame;
  final FoxColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = frame.getClip(size);
    final float = colors.float;
    canvas
      ..drawRRect(
        shape.shift(float.offset).inflate(float.spreadRadius),
        float.toPaint(),
      )
      ..drawRRect(shape, Paint()..color = colors.surface);
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      frame.shouldReclip(old.frame) || old.colors != colors;
}

/// «أين نوصل طلبك؟» again, for a customer who has a place: where they are, the
/// map, and their saved addresses (CU §7.2, §7.3). The place they have stays
/// until the new one is checked, and [onDone] is called then.
///
/// From [checkout] it is the order's address: one can be added, and the sign-in
/// comes back there.
class PlacePanel extends ConsumerStatefulWidget {
  const PlacePanel({
    super.key,
    required this.onDone,
    this.checkout = false,
    this.onChosen,
  });

  final VoidCallback onDone;
  final bool checkout;
  final VoidCallback? onChosen;

  @override
  ConsumerState<PlacePanel> createState() => _PlacePanelState();
}

class _PlacePanelState extends ConsumerState<PlacePanel>
    with SingleTickerProviderStateMixin {
  /// How long a choice's tick is seen.
  late final AnimationController _seen;

  final _setting = PhoneSetting();

  /// The line that was pressed: a way, or an address's id.
  Object? _pressed;
  bool _arrived = false;
  PointUnavailable? _failed;

  /// Each choice's number: an answer to one that was called off is dropped.
  int _choice = 0;

  DeliveryPointController get _point =>
      ref.read(deliveryPointProvider.notifier);

  @override
  void initState() {
    super.initState();
    _seen = AnimationController(vsync: this, duration: FoxMotion.fade);
    // A read that failed is tried again by the one who needs it now.
    if (ref.read(savedAddressesProvider).hasError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(savedAddressesProvider);
      });
    }
  }

  @override
  void dispose() {
    _seen.dispose();
    _setting.dispose();
    super.dispose();
  }

  Future<void> _choose(
    Object line,
    Future<DeliveryPointState?> Function() ask,
  ) async {
    if (_pressed != null) return;
    setState(() {
      _pressed = line;
      _failed = null;
    });
    final choice = ++_choice;
    final answer = await ask();
    if (!mounted || choice != _choice) return;
    if (answer is PointUnavailable) {
      setState(() {
        _pressed = null;
        _failed = answer;
      });
      return;
    }
    widget.onChosen?.call();
    // Its tick is seen before the panel goes.
    setState(() => _arrived = true);
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _seen.forward();
    }
    if (mounted) widget.onDone();
  }

  void _here() => unawaited(
    _choose(AskWay.here, () => _point.useCurrentLocation(keep: true)),
  );

  Future<void> _map() async {
    if (_pressed != null) return;
    final chosen = await choosePointOnMap(
      context,
      ref.read(deliveryPointProvider),
    );
    if (chosen == null || !mounted) return;
    await _choose(AskWay.map, () => _point.usePin(chosen, keep: true));
  }

  void _address(String id, GeoPoint pin, AddressName name) => unawaited(
    _choose(id, () => _point.useAddress(id, pin, name: name, keep: true)),
  );

  /// A new address, which is chosen when they come back with it.
  Future<void> _add() async {
    if (_pressed != null) return;
    final added = await context.push<AddedAddress>('/account/addresses/new');
    if (added == null || !mounted) return;
    _address(added.id, added.pin, added.name);
  }

  /// They would rather choose from their addresses, which they meet here when
  /// they are back.
  void _signIn() {
    if (!_arrived) {
      _choice++;
      _point.callOff();
      setState(() => _pressed = null);
    }
    unawaited(
      context.push<void>(signInFrom(widget.checkout ? '/checkout' : '/')),
    );
  }

  /// What is awaited on a line, for a screen reader; null at rest.
  String? _busy(AppLocalizations l10n, Object line) =>
      _pressed != line || _arrived
      ? null
      : line == AskWay.here
      ? l10n.customerPlaceLocating
      : l10n.customerPlaceChecking;

  /// What stands at a line's end.
  Widget? _end(
    AppLocalizations l10n,
    Object line, {
    bool chosen = false,
    Widget? rest,
  }) {
    if (_busy(l10n, line) case final busy?) return FoxLoader(label: busy);
    final ticked = _pressed == null ? chosen : _pressed == line;
    return ticked ? const FoxIcon(FoxGlyph.check) : rest;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final place = shownPlace(ref.watch(deliveryPointProvider));
    final chosen = place is PointChecked ? place.addressId : null;
    final signedIn = ref.watch(signedInProvider);
    final lines = [
      _Line(
        key: const Key('place-here'),
        glyph: FoxGlyph.locate,
        name: widget.checkout
            ? l10n.customerDeliverToCurrentLocation
            : l10n.customerUseMyLocation,
        busy: _busy(l10n, AskWay.here),
        end: _end(l10n, AskWay.here),
        onPressed: _here,
      ),
      _Line(
        key: const Key('place-map'),
        glyph: FoxGlyph.pin,
        name: l10n.customerChooseOnMap,
        busy: _busy(l10n, AskWay.map),
        end: _end(
          l10n,
          AskWay.map,
          rest: const FoxIcon(FoxGlyph.chevronLeft, size: FoxSize.iconSm),
        ),
        onPressed: () => unawaited(_map()),
      ),
    ];
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: l10n.customerWhereToDeliver,
      child: DefaultTextStyle(
        style: FoxType.body.copyWith(color: colors.text),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(FoxSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: FoxSpace.sm,
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.customerWhereToDeliver,
                        style: FoxType.heading.copyWith(color: colors.text),
                      ),
                    ),
                  ),
                  FoxRoundButton(
                    glyph: FoxGlyph.close,
                    label: l10n.signInClose,
                    onPressed: widget.onDone,
                  ),
                ],
              ),
              if (_failed case PointUnavailable(:final failure))
                _failure(l10n, failure),
              ..._divided(colors, lines),
              if (signedIn)
                ..._addresses(l10n, colors, chosen)
              else
                Padding(
                  padding: const EdgeInsets.only(top: FoxSpace.sm),
                  child: SignInLine(
                    text: l10n.customerSignInReasonPlace,
                    onSignIn: _signIn,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _failure(AppLocalizations l10n, PositionFailure? failure) => Padding(
    padding: const EdgeInsets.only(top: FoxSpace.sm),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BadNote(switch (failure) {
          PositionFailure.serviceOff => l10n.customerLocationServiceOff,
          PositionFailure.denied ||
          PositionFailure.blocked => l10n.customerLocationDenied,
          PositionFailure.failed => l10n.customerLocationFailed,
          null => l10n.customerPlaceServerFailed,
        }),
        if (failure == PositionFailure.serviceOff ||
            failure == PositionFailure.blocked)
          FoxButton(
            key: const Key('place-setting'),
            kind: FoxButtonKind.quiet,
            label: failure == PositionFailure.blocked
                ? l10n.customerOpenAppSettings
                : l10n.customerLocationServiceOn,
            onPressed: () => unawaited(
              _setting.open(ref.read(positionSourceProvider), failure!, _here),
            ),
          ),
      ],
    ),
  );

  List<Widget> _addresses(
    AppLocalizations l10n,
    FoxColors colors,
    String? chosen,
  ) {
    final saved = ref.watch(savedAddressesProvider);
    final add = _Line(
      key: const Key('place-add'),
      glyph: FoxGlyph.plus,
      name: l10n.customerAddAddress,
      end: const FoxIcon(FoxGlyph.chevronLeft, size: FoxSize.iconSm),
      onPressed: () => unawaited(_add()),
    );
    if (saved.value case final addresses? when addresses.isEmpty) {
      return [
        if (widget.checkout) ..._divided(colors, [const SizedBox(), add]),
      ];
    }
    return [
      Padding(
        padding: const EdgeInsets.only(top: FoxSpace.md),
        child: Semantics(
          header: true,
          child: Text(
            l10n.customerMyAddressesTitle,
            style: FoxType.label.copyWith(color: colors.text2),
          ),
        ),
      ),
      if (saved.value case final addresses?)
        ..._divided(colors, [
          for (final address in addresses) _line(l10n, address, chosen),
          if (widget.checkout && addresses.length < maxAddresses) add,
        ])
      else if (saved.hasError && !saved.isLoading)
        Row(
          spacing: FoxSpace.sm,
          children: [
            Expanded(
              child: Text(
                l10n.customerAddressesFailed,
                style: FoxType.label.copyWith(color: colors.text2),
              ),
            ),
            FoxButton(
              key: const Key('addresses-retry'),
              kind: FoxButtonKind.quiet,
              wide: false,
              label: l10n.customerRetry,
              onPressed: () => ref.invalidate(savedAddressesProvider),
            ),
          ],
        )
      else
        SizedBox(
          height: FoxSize.main,
          child: FoxLoader(label: l10n.customerAddressesLoading),
        ),
    ];
  }

  Widget _line(AppLocalizations l10n, SavedAddress address, String? chosen) {
    final zone = address.neighbourhood;
    return _Line(
      key: Key('place-address-${address.id}'),
      glyph: addressGlyph(nameOf(address)),
      name: addressLabelText(l10n, address),
      // An address outside every active zone cannot be chosen (CU §7.3).
      line: zone == null
          ? l10n.customerOutsideZoneNow
          : [
              zone,
              if (address.landmark.isNotEmpty) address.landmark,
            ].join(l10n.customerPlaceJoin),
      chosen: address.id == chosen,
      busy: _busy(l10n, address.id),
      end: zone == null
          ? null
          : _end(l10n, address.id, chosen: address.id == chosen),
      onPressed: zone == null
          ? null
          : () => _address(address.id, pinOf(address), nameOf(address)),
    );
  }

  static List<Widget> _divided(FoxColors colors, List<Widget> lines) => [
    for (final (n, line) in lines.indexed)
      if (n == 0)
        line
      else
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: colors.divider, width: FoxStroke.thin),
            ),
          ),
          child: line,
        ),
  ];
}

/// One place to choose. A null [onPressed] closes it, and [line] says why.
class _Line extends StatelessWidget {
  const _Line({
    super.key,
    required this.glyph,
    required this.name,
    this.line,
    this.chosen,
    this.busy,
    this.end,
    required this.onPressed,
  });

  final FoxGlyph glyph;
  final String name;
  final String? line;
  final bool? chosen;
  final String? busy;
  final Widget? end;
  final VoidCallback? onPressed;

  /// The place kept for the loader and the tick.
  static const _endWidth = 32.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final open = onPressed != null;
    return FoxPress(
      label: [name, ?line].join(AppLocalizations.of(context).customerPlaceJoin),
      radius: FoxRadius.sm,
      selected: chosen,
      value: busy,
      onPressed: onPressed,
      child: Container(
        constraints: const BoxConstraints(minHeight: FoxSize.main),
        padding: const EdgeInsets.symmetric(vertical: FoxSpace.xs),
        child: Row(
          spacing: FoxSpace.md,
          children: [
            FoxIcon(
              glyph,
              color: open ? colors.text : colors.text2,
              ember: open,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: FoxType.strong.copyWith(
                      color: open ? colors.text : colors.text2,
                    ),
                  ),
                  if (line case final line?)
                    Text(
                      line,
                      style: FoxType.caption.copyWith(color: colors.text2),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: _endWidth,
              child: Center(child: end),
            ),
          ],
        ),
      ),
    );
  }
}
