import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart.dart';
import '../fox/order_fox.dart';
import '../orders/order_live.dart';
import 'opening.dart';
import 'order_card.dart';
import 'parts.dart';
import 'rolling_digits.dart';
import 'spring.dart';

/// Whether the home shows the running orders' cards now. While it does the thin
/// bar stays away: one of the two is on the home, and never both.
class OrderCardsSeen extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool seen) {
    void set() {
      if (ref.mounted && seen != state) state = seen;
    }

    // The page may be laid out, or gone, when it says so.
    final scheduler = SchedulerBinding.instance;
    if (scheduler.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      scheduler.addPostFrameCallback((_) => set());
    } else {
      set();
    }
  }
}

final orderCardsSeenProvider = NotifierProvider<OrderCardsSeen, bool>(
  OrderCardsSeen.new,
);

/// How many things the cart holds, and what they cost.
({int count, String value, String currency}) cartSum(Cart cart) => (
  count: cart.lines.fold(0, (sum, line) => sum + line.quantity),
  value: cart.lines
      .fold(BigInt.zero, (sum, line) => sum + BigInt.parse(line.lineTotal))
      .toString(),
  currency: cart.lines.first.currency,
);

/// What floats over the tabs on the home and the search (CU §6.1): the running
/// order as a thin bar once its card is out of sight, and the cart. They share
/// one line, whose place is kept for as long as either may stand in it, so
/// nothing in the page moves when they change.
class HomeDock extends ConsumerStatefulWidget {
  const HomeDock({super.key, required this.home, required this.ground});

  /// Whether the home is the open tab: its cards may then be in sight.
  final bool home;

  /// What the page fades into behind them.
  final Color ground;

  @override
  ConsumerState<HomeDock> createState() => _HomeDockState();
}

class _HomeDockState extends ConsumerState<HomeDock> {
  /// The space between them and the tabs' bar.
  static const _under = 10.0;

  /// How far under its place what comes in begins.
  static const _orderFrom = 110.0;
  static const _cartFrom = 90.0;

  /// How much of either is there: all of it, in its place.
  static const _whole = 1.0;

  static final _curve = SpringCurve(FoxMotion.soft);

  /// The cart is kept for a day after its last change (CU §10.1): it goes then,
  /// though nothing touches it.
  Timer? _expiry;
  late final _lifecycle = AppLifecycleListener(
    onResume: () => unawaited(ref.read(cartProvider.notifier).current()),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _expiry?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _expire(Cart? cart) {
    _expiry?.cancel();
    if (cart == null) return;
    final controller = ref.read(cartProvider.notifier);
    _expiry = Timer(
      controller.left(cart) + const Duration(seconds: 1),
      () => unawaited(controller.current()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(runningOrdersProvider);
    ref.listen(cartProvider, (was, now) {
      if (was?.value?.cart != now.value?.cart) _expire(now.value?.cart);
    });
    final cart = ref.watch(cartProvider).value?.cart;
    if (cart != null && _expiry == null) _expire(cart);
    if (orders.isEmpty && cart == null) return const SizedBox.shrink();
    final seen = widget.home && ref.watch(orderCardsSeenProvider);
    final time = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _curve.time;
    // As the tabs' bar: there is no room for more.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Builder(
        builder: (context) {
          final height = _OrderBar.heightOf(context);
          return SizedBox(
            height: height + _under,
            child: LayoutBuilder(
              builder: (context, box) {
                final width = box.maxWidth - 2 * FoxSpace.lg;
                final tight = cart == null
                    ? 0.0
                    : _CartButton.tightWidth(context, cart, width);
                final beside = cart == null ? 0.0 : tight + FoxSpace.sm;
                return TweenAnimationBuilder<double>(
                  tween: Tween(
                    begin: 0,
                    end: orders.isEmpty || seen ? 0 : _whole,
                  ),
                  duration: time,
                  curve: _curve,
                  builder: (context, shown, _) {
                    final part = shown.clamp(0.0, 1.0);
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _Fade(
                          color: widget.ground,
                          strength: cart == null ? part : 1,
                        ),
                        // The page is hidden there: a finger that misses them
                        // must not press what it cannot see.
                        if (cart != null || shown > 0.5)
                          const Positioned.fill(
                            child: MetaData(behavior: HitTestBehavior.opaque),
                          ),
                        if (orders.isNotEmpty)
                          PositionedDirectional(
                            key: const ValueKey('order'),
                            start: FoxSpace.lg,
                            width: width - beside,
                            bottom: _under,
                            height: height,
                            child: _InReach(
                              reached: shown > 0.5,
                              // smooth: one thin bar.
                              child: Opacity(
                                opacity: (part * 4).clamp(0, 1),
                                child: Transform.translate(
                                  offset: Offset(0, (1 - shown) * _orderFrom),
                                  child: _OrderBar(
                                    orders: orders,
                                    width: width - beside,
                                    beside: cart != null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (cart != null)
                          PositionedDirectional(
                            key: const ValueKey('cart'),
                            end: FoxSpace.lg,
                            width: orders.isEmpty
                                ? width
                                : lerpDouble(width, tight, part),
                            bottom: _under,
                            height: height,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: _whole),
                              duration: time,
                              curve: _curve,
                              builder: (context, up, child) =>
                                  Transform.translate(
                                    offset: Offset(0, (1 - up) * _cartFrom),
                                    child: child,
                                  ),
                              child: _CartButton(
                                cart: cart,
                                tight: orders.isNotEmpty && part > 0.5,
                                // Its words change while they cannot be read.
                                strength: orders.isEmpty
                                    ? 1
                                    : (2 * part - 1).abs(),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Out of the way of a finger, the keyboard and a screen reader until it is
/// there.
class _InReach extends StatelessWidget {
  const _InReach({required this.reached, required this.child});

  final bool reached;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !reached,
    child: ExcludeFocus(
      excluding: !reached,
      child: ExcludeSemantics(excluding: !reached, child: child),
    ),
  );
}

/// The page's ground behind what floats, which the page fades into.
class _Fade extends StatelessWidget {
  const _Fade({required this.color, required this.strength});

  final Color color;
  final double strength;

  static const _over = 26.0;

  /// As far down as the bar's own fade is not whole yet.
  static const _below = 28.0;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    top: -_over,
    bottom: -_below,
    child: IgnorePointer(
      // smooth: one gradient at the foot of the page.
      child: Opacity(
        opacity: strength,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              stops: const [0.82, 1],
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    ),
  );
}

/// [name] and when it arrives. The time is apart from the name: after Latin
/// letters its digits would else be read with them, on the other side.
String _timed(String name, String? time) =>
    time == null ? name : '$name · \u2067$time\u2069';

/// The running order as a thin bar with his head; several of them as their
/// number, which opens their list.
class _OrderBar extends StatelessWidget {
  const _OrderBar({
    required this.orders,
    required this.width,
    required this.beside,
  });

  final List<CustomerOrder> orders;
  final double width;

  /// Whether the cart stands beside it.
  final bool beside;

  static const _head = 46.0;
  static const _face = 36.0;
  static const _side = FoxSpace.sm;
  static const _end = 14.0;

  /// Beside the cart every point counts for the words.
  static const _endBeside = 10.0;
  static const _pad = 6.0;

  /// The state's name: a label, in bold.
  static final _title = FoxType.label.copyWith(fontWeight: FoxType.bold);

  static double heightOf(BuildContext context) => math.max(
    FoxSize.main,
    2 * (_pad + FoxStroke.thin) +
        math.max(
          textHeight(context, '0', FoxType.caption) +
              textHeight(context, '0', _title),
          2 * textHeight(context, '0', _title),
        ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (orders.length > 1) {
      return FoxPress(
        key: const Key('active-orders'),
        label: l10n.customerRunningOrdersSpoken(orders.length),
        onPressed: () => unawaited(_openList(context)),
        child: _pill(
          context,
          mark: _Count(orders.length),
          title: l10n.customerRunningOrders,
          bare: l10n.customerRunningOrdersSpoken(orders.length),
          line: orders
              .map((order) => order.restaurant.nameAr)
              .toSet()
              .join(l10n.listSeparator),
        ),
      );
    }
    final words = OrderWords(l10n, orders.single);
    final colors = Theme.of(context).extension<FoxColors>()!;
    // Beside the cart the restaurant's name alone: there is no room for more.
    final name = beside && words.order.redeliveryOf == null
        ? words.order.restaurant.nameAr
        : words.whose;
    return OpenFrom(
      radius: FoxRadius.full,
      ground: colors.surface,
      builder: (context, open) => FoxPress(
        key: const Key('active-order'),
        label: words.spoken,
        onPressed: () => unawaited(open('/orders/${words.order.id}')),
        child: _pill(
          context,
          mark: Container(
            width: _head,
            height: _head,
            padding: const EdgeInsets.all((_head - _face) / 2),
            decoration: BoxDecoration(
              color: colors.tintSky,
              shape: BoxShape.circle,
            ),
            child: OrderHead(orderStageOf(words.order.status.name)),
          ),
          title: words.title,
          line: name,
          time: words.time,
        ),
      ),
    );
  }

  Widget _pill(
    BuildContext context, {
    required Widget mark,
    required String title,
    required String line,
    String? bare,
    String? time,
  }) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final timed = _timed(line, time);
    final end = beside ? _endBeside : _end;
    // What its words have beside the head and the arrow.
    final room =
        width -
        _side -
        _head -
        2 * FoxSpace.sm -
        FoxSize.iconSm -
        end -
        2 * FoxStroke.thin;
    final wide = room + _side + _head + FoxSpace.sm - FoxSpace.lg;
    // With little room, first without the time, then without the head, then
    // the state alone.
    final marked =
        !beside ||
        textWidth(context, title, _title) <= room &&
            textWidth(context, line, FoxType.caption) <= room;
    final words = marked ? title : bare ?? title;
    final alone = !marked && textWidth(context, words, _title) > wide;
    final timeFits =
        textWidth(context, timed, FoxType.caption) <= (marked ? room : wide);
    // Alone they are all there is to read: smaller sooner than cut.
    final ink =
        (alone ? fitted(context, words, _title, width: wide, lines: 2) : _title)
            .copyWith(color: colors.text);
    return Container(
      padding: EdgeInsetsDirectional.only(
        start: marked ? _side : FoxSpace.lg,
        end: end,
        top: _pad,
        bottom: _pad,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(FoxRadius.full),
        border: Border.all(color: colors.outline, width: FoxStroke.thin),
        boxShadow: [colors.float],
      ),
      child: Row(
        spacing: FoxSpace.sm,
        children: [
          if (marked) mark,
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!alone)
                  Text(
                    timeFits ? timed : line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FoxType.caption.copyWith(color: colors.text2),
                  ),
                ChangingText(words, lines: alone ? 2 : 1, style: ink),
              ],
            ),
          ),
          FoxIcon(
            FoxGlyph.chevronLeft,
            size: FoxSize.iconSm,
            color: colors.text,
          ),
        ],
      ),
    );
  }

  Future<void> _openList(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final id = await showFoxSheet<String>(
      context,
      title: l10n.customerRunningOrders,
      closeLabel: l10n.signInClose,
      fill: false,
      builder: (context) => const _OrderList(),
    );
    if (id == null || !context.mounted) return;
    await context.push<void>('/orders/$id');
  }
}

class _Count extends StatelessWidget {
  const _Count(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      width: _OrderBar._head,
      height: _OrderBar._head,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: colors.pick, shape: BoxShape.circle),
      child: Text('$count', style: FoxType.name.copyWith(color: colors.onPick)),
    );
  }
}

/// The running orders in the sheet, as live as on the home.
class _OrderList extends ConsumerWidget {
  const _OrderList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final orders = ref.watch(runningOrdersProvider);
    // The last one ended while they were looked at.
    ref.listen(runningOrdersProvider, (_, now) {
      // Closing already, it would take the screen under it.
      final open = ModalRoute.of(context)?.isCurrent ?? false;
      if (now.isEmpty && open) Navigator.of(context).pop();
    });
    return Column(
      children: [
        for (final (i, words)
            in orders.map((order) => OrderWords(l10n, order)).indexed) ...[
          if (i > 0) Divider(height: FoxStroke.thin, color: colors.divider),
          FoxPress(
            key: Key('active-order-${words.order.id}'),
            label: words.spoken,
            radius: FoxRadius.sm,
            onPressed: () => Navigator.of(context).pop(words.order.id),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: FoxSpace.sm),
              child: Row(
                spacing: FoxSpace.md,
                children: [
                  Container(
                    width: _OrderBar._head,
                    height: _OrderBar._head,
                    padding: const EdgeInsets.all(
                      (_OrderBar._head - _OrderBar._face) / 2,
                    ),
                    decoration: BoxDecoration(
                      color: colors.tintSky,
                      shape: BoxShape.circle,
                    ),
                    child: OrderHead(orderStageOf(words.order.status.name)),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          words.title,
                          style: FoxType.strong.copyWith(color: colors.text),
                        ),
                        Text(
                          _timed(words.whose, words.time),
                          style: FoxType.caption.copyWith(color: colors.text2),
                        ),
                      ],
                    ),
                  ),
                  FoxIcon(
                    FoxGlyph.chevronLeft,
                    size: FoxSize.iconSm,
                    color: colors.text,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The cart, one press away: how many things are in it and their value. Beside
/// a running order it is narrow.
class _CartButton extends StatelessWidget {
  const _CartButton({
    required this.cart,
    required this.tight,
    required this.strength,
  });

  final Cart cart;
  final bool tight;

  /// How much of its first part is seen.
  final double strength;

  static const _side = FoxSpace.xl;
  static const _tightEnd = 14.0;
  static const _tightGap = 6.0;
  static const _circle = 32.0;
  static const _badge = 22.0;

  /// What a long amount leaves for the number of things and «السلة».
  static const _forWords = 112.0;

  /// The most of the line that it takes from the order.
  static const _most = 0.55;

  static TextStyle _style(FoxColors colors) =>
      FoxType.name.copyWith(color: colors.onAction);

  static String _value(AppLocalizations l10n, Cart cart) {
    final sum = cartSum(cart);
    return l10n.formatMoney(sum.value, sum.currency);
  }

  static double tightWidth(BuildContext context, Cart cart, double line) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final value = RollingDigits.widthOf(
      context,
      _value(AppLocalizations.of(context), cart),
      _style(colors),
    );
    return math.min(
      _side + FoxSize.icon + _tightGap + value + _tightEnd,
      line * _most,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final count = cartSum(cart).count;
    final value = _value(l10n, cart);
    final style = _style(colors);
    return OpenFrom(
      radius: FoxRadius.full,
      ground: colors.action,
      builder: (context, open) => FoxPress(
        key: const Key('open-cart'),
        label: l10n.customerCartSpoken(count, value),
        onPressed: () => unawaited(open('/cart')),
        child: Container(
          padding: EdgeInsetsDirectional.only(
            start: _side,
            end: tight ? _tightEnd : _side,
          ),
          decoration: BoxDecoration(
            color: colors.action,
            borderRadius: BorderRadius.circular(FoxRadius.full),
            boxShadow: [colors.float],
          ),
          child: LayoutBuilder(
            builder: (context, box) => Row(
              children: [
                // smooth: a number, or one icon.
                Opacity(
                  opacity: strength,
                  child: tight ? _bag(colors, count) : _number(colors, count),
                ),
                Expanded(
                  child: tight
                      ? const SizedBox.shrink()
                      // smooth: one word.
                      : Opacity(
                          opacity: strength,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: FoxSpace.sm,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                l10n.customerCart,
                                maxLines: 1,
                                style: style,
                              ),
                            ),
                          ),
                        ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: math.max(
                      0,
                      box.maxWidth -
                          (tight ? FoxSize.icon + _tightGap : _forWords),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RollingDigits(value, style: style),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _number(FoxColors colors, int count) => Container(
    constraints: const BoxConstraints(minWidth: _circle, minHeight: _circle),
    padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
    decoration: BoxDecoration(
      color: colors.surface,
      borderRadius: BorderRadius.circular(FoxRadius.full),
    ),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: RollingDigits(
        '$count',
        style: FoxType.strong.copyWith(color: colors.text),
      ),
    ),
  );

  Widget _bag(FoxColors colors, int count) => Stack(
    clipBehavior: Clip.none,
    children: [
      FoxIcon(FoxGlyph.bag, color: colors.onAction, ember: false),
      PositionedDirectional(
        top: -FoxSpace.sm,
        start: -FoxSpace.sm,
        child: Container(
          constraints: const BoxConstraints(
            minWidth: _badge,
            minHeight: _badge,
          ),
          padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(FoxRadius.full),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: RollingDigits(
              '$count',
              style: FoxType.caption.copyWith(
                color: colors.text,
                fontWeight: FoxType.bold,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
