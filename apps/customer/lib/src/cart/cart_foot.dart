import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../home/opening.dart';
import '../home/parts.dart';
import '../home/place_panel.dart';
import '../home/rolling_digits.dart';
import 'cart.dart';
import 'cart_button.dart' show FootFade, cartSum;
import 'cart_moves.dart';
import 'cart_sum.dart';
import 'cart_tells.dart';
import 'fox_card.dart';

/// What floats over the foot of a page, for its one button.
class FootFrame extends StatelessWidget {
  const FootFrame({
    super.key,
    required this.name,
    this.place,
    required Widget this.child,
  }) : opens = null;

  /// A page grows out of it, whose own foot stands in its place.
  const FootFrame.opens({
    super.key,
    required this.name,
    required Widget Function(
      BuildContext context,
      Future<void> Function(String path) open,
    )
    this.opens,
  }) : place = null,
       child = null;

  /// Of what floats, without what it covers round it.
  final Key name;

  /// Where that is.
  final GlobalKey? place;
  final Widget? child;
  final Widget Function(
    BuildContext context,
    Future<void> Function(String path) open,
  )?
  opens;

  static const pad = 6.0;
  static const radius = 36.0;
  static const _shortUnder = 10.0;

  /// As over the tabs' bar: there is no room for more.
  static const _most = 1.3;

  static double _side(BuildContext context) =>
      shortPhone(context) ? FoxSpace.md : FoxSpace.lg;

  static double _under(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom +
      (shortPhone(context) ? _shortUnder : FoxSpace.lg);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _most,
      child: Builder(
        builder: (context) => Stack(
          clipBehavior: Clip.none,
          children: [
            FootFade(color: colors.canvas),
            // The page is hidden there: a finger that misses the button must
            // not press what it cannot see.
            const Positioned.fill(
              child: MetaData(behavior: HitTestBehavior.opaque),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                _side(context),
                0,
                _side(context),
                _under(context),
              ),
              child: switch (opens) {
                null => KeyedSubtree(key: place, child: _frame(colors, child!)),
                final opens => OpenFrom(
                  radius: radius,
                  stands: true,
                  builder: (context, open) =>
                      _frame(colors, opens(context, open)),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _frame(FoxColors colors, Widget child) => DecoratedBox(
    key: name,
    decoration: BoxDecoration(
      color: colors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: colors.line, width: FoxStroke.thin),
      boxShadow: [colors.float],
    ),
    child: Padding(padding: const EdgeInsets.all(pad), child: child),
  );
}

/// What a [FootFrame] takes of the page's end with what [builder] puts over the
/// button.
class FootRoom extends StatelessWidget {
  const FootRoom({super.key, required this.builder});

  final Widget? Function(BuildContext context) builder;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: FootFrame._most,
    child: Builder(
      builder: (context) => _Room(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            FootFrame._side(context) + FootFrame.pad,
            FoxSpace.md + FootFrame.pad,
            FootFrame._side(context) + FootFrame.pad,
            FootFrame._under(context) + FootFrame.pad,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?builder(context),
              const SizedBox(height: FoxSize.main),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Over the foot of the cart (CU §10.1): the one button that leads to the next
/// thing, with what its amount includes, or the fox's card once the page's own
/// is scrolled away.
class CartFoot extends StatelessWidget {
  const CartFoot({
    super.key,
    required this.cart,
    required this.barWord,
    required this.tells,
    required this.sum,
    required this.counting,
    required this.away,
    required this.onAct,
  });

  final Cart cart;

  /// What the bar that the page was opened from says.
  final String barWord;
  final CartTells tells;
  final CartSum sum;

  /// Whether the total is on its way.
  final bool counting;

  /// Whether the page's own card is out of sight.
  final ValueListenable<bool> away;

  /// [CartAct.next] opens checkout out of the foot by itself.
  final void Function(CartAct act) onAct;

  @override
  Widget build(BuildContext context) => FootFrame.opens(
    name: const Key('cart-foot'),
    opens: (context, open) => OnItsWay(
      builder: (context, way) => ValueListenableBuilder(
        valueListenable: away,
        builder: (context, away, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The button stays where the finger is.
            Folds(
              from: Alignment.bottomCenter,
              // The bar brings its own words over it.
              child: way == PageWay.leaving ? null : _over(context, away: away),
            ),
            _next(context, way, open),
          ],
        ),
      ),
    ),
  );

  /// What it takes of the page's end, with the card over it: the page always
  /// leaves as much, so nothing is covered when the card comes there.
  Widget room(BuildContext context) =>
      FootRoom(builder: (context) => _over(context, away: true));

  /// The count and the amount belong to «متابعة»; any other word stands alone.
  bool _counts(AppLocalizations l10n) =>
      tells.word == l10n.customerContinue && sum.pieces > 0;

  Widget? _over(BuildContext context, {required bool away}) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    if (tells.card case final card? when away) {
      return Padding(
        key: const ValueKey('card'),
        padding: EdgeInsets.only(bottom: card.bar == null ? FootFrame.pad : 0),
        child: FoxCard(
          key: const Key('cart-foot-card'),
          card: card,
          foot: true,
          onAdd: () => onAct(CartAct.add),
        ),
      );
    }
    final line = includes(
      l10n,
      code: cart.code,
      fee: sum.fee,
      currency: sum.currency,
    );
    // Without it, the page's own card said another amount a moment before.
    if (!_counts(l10n) || counting || line.isEmpty) return null;
    return Padding(
      key: const ValueKey('line'),
      padding: const EdgeInsets.fromLTRB(
        FoxSpace.md,
        FoxSpace.xs,
        FoxSpace.md,
        FoxSpace.sm,
      ),
      child: Text(
        line,
        textAlign: TextAlign.center,
        style: FoxType.label.copyWith(color: colors.text),
      ),
    );
  }

  /// What the amount on the button is with and without; empty when nothing is
  /// to be said.
  static String includes(
    AppLocalizations l10n, {
    required String? code,
    required BigInt? fee,
    required String currency,
  }) => [
    if (code != null) l10n.customerCartBeforeCode,
    if (fee != null && fee > BigInt.zero)
      l10n.customerCartIncludes(fromLeft(l10n.formatMoney('$fee', currency))),
  ].join(l10n.listSeparator);

  Widget _next(
    BuildContext context,
    PageWay way,
    Future<void> Function(String path) open,
  ) {
    final act = tells.act;
    // The place's panel grows out of what was pressed.
    if (act == CartAct.place) {
      return PlacePanelOrigin(
        builder: (context, open) => _button(context, way, open),
      );
    }
    return _button(context, way, switch (act) {
      null => null,
      CartAct.next => () => unawaited(open('/checkout')),
      final act => () => onAct(act),
    });
  }

  Widget _button(BuildContext context, PageWay way, VoidCallback? onPressed) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final counts = _counts(l10n);
    final total = sum.total ?? sum.value;
    final amount = total == null || counting
        ? null
        : l10n.formatMoney('$total', sum.currency);
    // The bar's word and value stay until the total can roll in their place,
    // or until the page is there: «متابعة» never stands beside the value.
    final asBar = switch (way) {
      PageWay.begun || PageWay.leaving => true,
      PageWay.coming => counts && counting,
      PageWay.there => false,
    };
    final off = onPressed == null && !asBar;
    final bar = cartSum(cart);
    final style = FoxType.name.copyWith(
      color: off ? colors.text2 : colors.onAction,
    );
    return FoxPress(
      key: const Key('cart-continue'),
      label: !counts
          ? tells.word
          : amount == null
          ? [
              l10n.customerCartNextCount(tells.word, sum.pieces),
              if (counting) l10n.customerCartCounting,
            ].join(l10n.listSeparator)
          : l10n.customerCartNextSpoken(
              tells.word,
              sum.pieces,
              fromLeft(amount),
            ),
      onPressed: onPressed,
      child: Container(
        height: FoxSize.main,
        padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xl),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: off ? colors.sunken : colors.action,
          borderRadius: BorderRadius.circular(FoxRadius.full),
        ),
        child: _inTurn(
          context,
          asBar || counts
              ? _counted(
                  colors,
                  style,
                  word: asBar ? barWord : tells.word,
                  pieces: asBar ? bar.count : sum.pieces,
                  amount: asBar
                      ? l10n.formatMoney(bar.value, bar.currency)
                      : amount,
                  waits: counting ? l10n.customerCartCounting : null,
                  off: off,
                )
              : FittedBox(
                  key: ValueKey(tells.word),
                  fit: BoxFit.scaleDown,
                  child: Text(tells.word, maxLines: 1, style: style),
                ),
        ),
      ),
    );
  }

  /// [now] comes once what was there has gone, so the two are never read as one.
  static Widget _inTurn(BuildContext context, Widget now) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : FoxMotion.swap,
    switchInCurve: const Interval(0.5, 1),
    switchOutCurve: const Interval(0.5, 1),
    child: now,
  );

  /// What a long amount leaves for the count and the word.
  static const _forWords = 132.0;

  Widget _counted(
    FoxColors colors,
    TextStyle style, {
    required String word,
    required int pieces,
    required String? amount,
    required String? waits,
    required bool off,
  }) => LayoutBuilder(
    key: const ValueKey('counted'),
    builder: (context, box) => Row(
      spacing: FoxSpace.sm,
      children: [
        CountCircle(
          child: RollingDigits(
            key: const Key('cart-next-count'),
            '$pieces',
            style: FoxType.strong.copyWith(
              color: off ? colors.text2 : colors.text,
            ),
          ),
        ),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: ChangingText(word, style: style),
          ),
        ),
        _inTurn(
          context,
          amount != null
              ? ConstrainedBox(
                  key: const ValueKey('amount'),
                  constraints: BoxConstraints(
                    maxWidth: math.max(0, box.maxWidth - _forWords),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RollingDigits(
                      key: const Key('cart-next-amount'),
                      amount,
                      style: style,
                    ),
                  ),
                )
              : waits != null
              ? FoxLoader(label: waits, color: style.color)
              : const SizedBox.shrink(),
        ),
      ],
    ),
  );
}

/// How many things are in the cart, before the button's word.
class CountCircle extends StatelessWidget {
  const CountCircle({super.key, required this.child});

  final Widget child;

  static const _size = 32.0;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: _size, minHeight: _size),
    padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
    decoration: BoxDecoration(
      color: Theme.of(context).extension<FoxColors>()!.surface,
      borderRadius: BorderRadius.circular(FoxRadius.full),
    ),
    child: Center(widthFactor: 1, heightFactor: 1, child: child),
  );
}

/// Where a page is on its way in or out.
enum PageWay {
  /// What was pressed still lies over the button.
  begun,
  coming,
  there,
  leaving,
}

/// Builds again when the page's [PageWay] changes, not on each of its frames.
class OnItsWay extends StatefulWidget {
  const OnItsWay({super.key, required this.builder});

  final Widget Function(BuildContext context, PageWay way) builder;

  @override
  State<OnItsWay> createState() => _OnItsWayState();
}

class _OnItsWayState extends State<OnItsWay> {
  /// By then the bar that was pressed no longer lies over the button.
  static const _uncovered = 0.4;

  Animation<double>? _page;
  PageWay _way = PageWay.there;

  PageWay get _now => switch (_page?.status) {
    _ when MediaQuery.disableAnimationsOf(context) || inCopy(context) =>
      PageWay.there,
    // Its first frame is only measured, with its opening taken as over: what
    // it says there would fade away over the first words that are seen.
    _ when ModalRoute.of(context)?.offstage ?? false => PageWay.begun,
    AnimationStatus.reverse => PageWay.leaving,
    AnimationStatus.forward =>
      _page!.value < _uncovered ? PageWay.begun : PageWay.coming,
    _ => PageWay.there,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final page = ModalRoute.of(context)?.animation;
    if (page != _page) {
      _page?.removeListener(_look);
      _page?.removeStatusListener(_turned);
      _page = page
        ?..addListener(_look)
        ..addStatusListener(_turned);
    }
    _way = _now;
    // A page that comes without a movement tells nothing after that frame.
    if (ModalRoute.of(context)?.offstage ?? false) _look();
  }

  void _turned(AnimationStatus status) => _look();

  void _look() => afterBuild(() {
    if (mounted && _now != _way) setState(() => _way = _now);
  });

  @override
  void dispose() {
    _page?.removeListener(_look);
    _page?.removeStatusListener(_turned);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _way);
}

/// As large as [child], and nothing else of it: it is not seen, read, pressed
/// or found.
class _Room extends SingleChildRenderObjectWidget {
  const _Room({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRoom();

  @override
  SingleChildRenderObjectElement createElement() => _RoomElement(this);
}

class _RoomElement extends SingleChildRenderObjectElement {
  _RoomElement(super.widget);

  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {}
}

class _RenderRoom extends RenderProxyBox {
  @override
  void paint(PaintingContext context, Offset offset) {}

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {}
}
