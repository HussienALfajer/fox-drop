import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart' show estimateText;
import '../cart/cart_foot.dart';
import '../cart/cart_moves.dart';
import '../fox/fox.dart';
import '../fox/order_fox.dart';
import '../home/opening.dart';
import '../home/order_card.dart' show OrderSteps;
import '../home/parts.dart';
import '../home/spring.dart';
import '../scenery/scenery.dart';
import 'order_live.dart' show OrderStep;
import 'order_screen.dart' show stepText;

/// An order that was sent a moment ago, as its own screen is opened with it:
/// what its head says until it is read, and where its receipt comes from.
class JustSent implements PageEntrance {
  const JustSent({
    required this.restaurant,
    required this.fromMin,
    required this.toMin,
    this.foot,
  });

  final String restaurant;
  final int fromMin;
  final int toMin;

  /// Checkout's foot on the screen; null when nothing flies.
  final Rect? foot;

  @override
  Route<void>? route(OpenedPage page) => switch (foot) {
    final foot? => _SentRoute(page, foot),
    null => null,
  };
}

/// Opens the order [id] that was just sent, in the place of the cart and
/// checkout: one back from it goes to what the cart was opened from. [foot] is
/// checkout's, whose receipt goes up from there when it is on top.
void openSent(
  GoRouter router,
  String id,
  JustSent Function(Rect? foot) sent, {
  GlobalKey? foot,
}) {
  final path = '/orders/$id';
  final places = router.routerDelegate.currentConfiguration;
  final at = places.matches.indexWhere(
    (place) => const {'/cart', '/checkout'}.contains(place.matchedLocation),
  );
  if (at < 1) return router.go(path, extra: sent(null));
  final flies = places.last.matchedLocation == '/checkout';
  // Taken away together with the push, so that what is under them keeps its
  // place and what is on top stays seen until the page covers it.
  router.routeInformationProvider.push<void>(
    path,
    base: places.remove(places.matches[at]),
    extra: sent(flies ? _footOn(router, foot) : null),
  );
}

Rect? _footOn(GoRouter router, GlobalKey? foot) {
  final context = foot?.currentContext;
  final navigator = router.routerDelegate.navigatorKey.currentContext;
  if (context == null ||
      navigator == null ||
      MediaQuery.disableAnimationsOf(context)) {
    return null;
  }
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return null;
  return box.localToGlobal(
        Offset.zero,
        ancestor: navigator.findRenderObject(),
      ) &
      box.size;
}

/// Whether the receipt is still on its way to the page of [context], which is
/// built again once it has landed.
bool receiptFlies(BuildContext context) =>
    context.dependOnInheritedWidgetOfExactType<_Flight>()?.notifier!.landed ==
    false;

/// Gives the page the way of its receipt.
class _Flight extends InheritedNotifier<_Landing> {
  const _Flight({required super.notifier, required super.child});

  static Animation<double>? wayOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Flight>()?.notifier!.way;
}

class _Landing extends ChangeNotifier {
  _Landing(this.way) {
    way.addStatusListener(_changed);
  }

  final Animation<double> way;
  bool landed = false;

  void _changed(AnimationStatus status) {
    if (landed || !status.isCompleted) return;
    landed = true;
    notifyListeners();
  }

  @override
  void dispose() {
    way.removeStatusListener(_changed);
    super.dispose();
  }
}

/// The page of the order opens out of checkout's foot while the receipt goes up
/// from it into the fox's hand (the drawing of 2026-12-30, move 4).
class _SentRoute extends PageRoute<void> {
  _SentRoute(OpenedPage page, this.foot) : super(settings: page);

  final Rect foot;
  _Landing? _landing;

  static const _time = Duration(milliseconds: 900);

  /// The frame is whole well before the receipt has landed.
  static const _opens = 0.625;

  /// The page under the sky comes last.
  static const _comes = 0.6;
  static const _rise = 40.0;
  static const _turn = -28 * math.pi / 180;
  static const _scale = 2.1;

  /// Where the receipt is in the fox's drawing, as shares of its frame, and the
  /// point of it that goes from one place to the other.
  static const _paper = Rect.fromLTRB(0.65, 0.0244, 0.8416, 0.2972);
  static const _hold = Offset(0.745, 0.2);

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => _time;
  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  void dispose() {
    _landing?.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _Flight(
    notifier: _landing ??= _Landing(controller!),
    child: (settings as OpenedPage).child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => LayoutBuilder(
    builder: (context, box) => AnimatedBuilder(
      animation: controller!,
      child: child,
      builder: (context, child) {
        final landed = controller!.isCompleted;
        final way = FoxMotion.out.transform(controller!.value);
        final screen = Offset.zero & box.biggest;
        return ClipRRect(
          clipBehavior: landed ? Clip.none : Clip.antiAlias,
          clipper: FrameClip(
            Rect.lerp(foot, screen, share(way, 0, _opens))!,
            FootFrame.radius * (1 - way),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AbsorbPointer(absorbing: !landed, child: child),
              if (!landed) ...[
                _cover(context, 1 - share(way, _comes, 1 - _comes)),
                _receipt(context, box.biggest, way),
              ],
            ],
          ),
        );
      },
    ),
  );

  /// The ground's colour over the page under the sky, as it comes.
  Widget _cover(BuildContext context, double strength) => Positioned(
    top: OrderSentHead.skyOf(context),
    left: 0,
    right: 0,
    bottom: 0,
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(
            context,
          ).extension<FoxColors>()!.canvas.withValues(alpha: strength),
          borderRadius: OrderSentHead.corners,
        ),
      ),
    ),
  );

  Widget _receipt(BuildContext context, Size screen, double way) {
    final fox = OrderSentHead.foxOn(context, screen);
    final place = Rect.fromLTWH(
      fox.left + _paper.left * fox.width,
      fox.top + _paper.top * fox.height,
      _paper.width * fox.width,
      _paper.height * fox.height,
    );
    final hold =
        fox.topLeft + Offset(_hold.dx * fox.width, _hold.dy * fox.height);
    final by =
        Offset.lerp(foot.center - hold, Offset.zero, way)! -
        Offset(0, math.sin(math.pi * way) * _rise);
    return Positioned.fromRect(
      rect: place,
      child: IgnorePointer(
        child: Transform(
          origin: hold - place.topLeft,
          transform: Matrix4.translationValues(by.dx, by.dy, 0)
            ..rotateZ(_turn * (1 - way))
            ..scaleByDouble(
              _scale + (1 - _scale) * way,
              _scale + (1 - _scale) * way,
              1,
              1,
            ),
          child: SizedBox.fromSize(
            key: const Key('paper-flight'),
            size: place.size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fromRect(
                  rect: fox.shift(-place.topLeft),
                  child: FittedBox(
                    child: FoxLayer(OrderStage.waiting.layer(OrderStage.paper)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The head of an order that waits for the restaurant (CU §11.1): the town, the
/// fox with its receipt, to whom it was sent, when it comes, and the five steps.
class OrderSentHead extends StatelessWidget {
  const OrderSentHead({
    super.key,
    required this.restaurant,
    required this.fromMin,
    required this.toMin,
  });

  final String restaurant;
  final int fromMin;
  final int toMin;

  static const _sky = 444.0;
  static const _smallSky = 320.0;
  static const corners = BorderRadius.vertical(
    top: Radius.circular(FoxRadius.xl),
  );
  static const _gap = 10.0;
  static const _steps = 220.0;
  static const _top = 30.0;
  static const _least = 0.96;

  /// Where he starts to come up, how long he takes, and from how far under his
  /// place, in his own height.
  static const _from = 0.25;
  static const _rises = 0.6;
  static const _under = 0.5;
  static const _seenFrom = 0.2;

  static double skyOf(BuildContext context) =>
      shortPhone(context) ? _smallSky : _sky;

  /// The height of what stands at the top of the page.
  static double barOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + 2 * FoxSpace.sm + FoxSize.touch;

  static double _foxSize(BuildContext context, double width) =>
      SignInScenery.foxSize(
        context,
        most: SceneryRoom.sent.fox(small: shortPhone(context)),
        height: skyOf(context),
        width: width,
        bar: barOf(context),
        wideBar: false,
      );

  /// Where the fox stands on a page of [screen] that is not scrolled.
  static Rect foxOn(BuildContext context, Size screen) {
    final size = _foxSize(context, screen.width);
    return Rect.fromLTWH(
      (screen.width - size) / 2,
      skyOf(context) + SignInScenery.foxSinks - size,
      size,
      size,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final small = shortPhone(context);
    final sky = skyOf(context);
    final flies = receiptFlies(context);
    final fox = Hop(
      on: flies,
      hops: (_) => !flies,
      least: _least,
      child: OrderFox(OrderStage.waiting, carries: !flies),
    );
    return Stack(
      key: const Key('order-sent'),
      children: [
        ColoredBox(
          color: colors.tintSky,
          child: SizedBox(
            width: double.infinity,
            height: sky + FoxRadius.xl,
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                height: sky,
                child: SignInScenery(
                  room: SceneryRoom.sent,
                  small: small,
                  bar: barOf(context),
                  wideBar: false,
                  fox: switch (_Flight.wayOf(context)) {
                    final way? => AnimatedBuilder(
                      animation: way,
                      child: fox,
                      builder: (context, fox) =>
                          _coming(FoxMotion.out.transform(way.value), fox!),
                    ),
                    null => fox,
                  },
                ),
              ),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          margin: EdgeInsets.only(top: sky),
          padding: EdgeInsets.fromLTRB(
            FoxSpace.lg,
            small ? FoxSpace.xl : _top,
            FoxSpace.lg,
            FoxSpace.lg,
          ),
          decoration: BoxDecoration(
            color: colors.canvas,
            borderRadius: corners,
          ),
          child: Column(
            spacing: _gap,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.customerOrderSent(restaurant),
                  textAlign: TextAlign.center,
                  style: FoxType.heading.copyWith(color: colors.text),
                ),
              ),
              // On two lines, each is a whole sentence.
              Wrap(
                alignment: WrapAlignment.center,
                spacing: FoxSpace.xs,
                children: [
                  for (final sentence in [
                    l10n.customerSentWaits,
                    l10n.customerArrivesWithin(
                      estimateText(l10n, fromMin, toMin),
                    ),
                  ])
                    Text(
                      sentence,
                      textAlign: TextAlign.center,
                      style: FoxType.body.copyWith(color: colors.text2),
                    ),
                ],
              ),
              // The bars have no words of their own.
              Semantics(
                label: [
                  l10n.customerOrderStep(1, OrderStep.values.length),
                  stepText(l10n, OrderStep.values.first),
                ].join(l10n.listSeparator),
                child: const Padding(
                  padding: EdgeInsets.only(top: FoxSpace.sm),
                  child: SizedBox(width: _steps, child: OrderSteps(reached: 1)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static Widget _coming(double way, Widget fox) {
    final seen = share(way, _seenFrom, 0.25);
    // smooth: one small fox, once for an order.
    return Opacity(
      opacity: seen,
      child: FractionalTranslation(
        translation: Offset(0, _under * (1 - share(way, _from, _rises))),
        child: fox,
      ),
    );
  }
}
