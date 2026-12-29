import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:dio/dio.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../checkout/quote.dart';
import '../device.dart';
import '../emergency_stop.dart';
import '../home/notices.dart';
import '../home/parts.dart';
import '../item/item_photo.dart' show rowPhotoSide;
import '../location/delivery_point.dart';
import '../router.dart';
import 'cart.dart';
import 'cart_bare.dart';
import 'cart_expiry.dart';
import 'cart_foot.dart';
import 'cart_line.dart';
import 'cart_receipt.dart';
import 'cart_sum.dart';
import 'cart_tells.dart';
import 'fox_card.dart';

/// The cart (CU §10.1, §10.2): the fox says where it stands, each line is
/// changed or decided on in its place, the receipt says what it costs, and one
/// button leads to the next thing: checkout, or what stops the order.
class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

/// A line that was removed: the cart it was in, and its place there.
typedef _Lost = ({Cart from, int at});

class _CartScreenState extends ConsumerState<CartScreen> {
  final _scroll = ScrollController();
  final _page = GlobalKey();
  final _card = GlobalKey();
  final _rows = <String, GlobalKey>{};

  /// Whether the page has left its top, and whether its card is out of sight.
  final _left = ValueNotifier(false);
  final _away = ValueNotifier(false);

  _Lost? _lost;
  Timer? _forget;

  /// The line that «راجع» led to.
  String? _hot;

  /// «تراجع» stays this long; for the last line, until the customer leaves.
  static const _undoTime = Duration(seconds: 6);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_measure);
    _router.routerDelegate.addListener(_seen);
    ref.listenManual(cartProvider, (was, now) {
      // Another cart began: what was the last one is not part of it.
      final before = was?.value?.cart?.restaurantId;
      final after = now.value?.cart?.restaurantId;
      if (after != null && before != after && _lost != null) {
        setState(() => _lost = null);
      }
    });
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_seen);
    _forget?.cancel();
    _scroll.dispose();
    _left.dispose();
    _away.dispose();
    super.dispose();
  }

  late final _router = ref.read(routerProvider);
  bool _covered = false;

  /// Back from what was over it, it asks again: the restaurant may have closed
  /// or opened meanwhile, and checkout's answers may have said more.
  void _seen() {
    final covered = placeOnTop(_router) != '/cart';
    if (_covered && !covered) ref.invalidate(cartQuoteProvider);
    _covered = covered;
  }

  // The page.

  Rect? _at(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final page = _page.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || page == null || !box.attached || !box.hasSize) {
      return null;
    }
    return box.localToGlobal(Offset.zero, ancestor: page) & box.size;
  }

  void _measure() {
    if (!mounted || !_scroll.hasClients) return;
    _left.value = _scroll.offset > FoxStroke.thick;
    final card = _at(_card);
    // Half of it is enough to be read.
    _away.value = card != null && card.center.dy < 0;
  }

  void _show(GlobalKey? key) {
    final at = key == null ? null : _at(key);
    if (at == null) return;
    final position = _scroll.position;
    position.jumpTo(
      (position.pixels + at.top).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
    );
  }

  // What changes the cart.

  CartController get _carts => ref.read(cartProvider.notifier);

  /// Runs [change]; whether the phone could keep it.
  Future<bool> _change(Future<void> Function() change) async {
    final l10n = AppLocalizations.of(context);
    final fail = badNoteOn(context);
    try {
      await change();
      return true;
    } on Object {
      fail(l10n.customerSaveFailed);
      return false;
    }
  }

  Future<void> _less(Cart cart, CartLine line) => line.quantity > 1
      ? _change(() => _carts.takeOne(line.key))
      : _remove(cart, line);

  /// At once, with «تراجع» in its place.
  Future<void> _remove(Cart cart, CartLine line) async {
    final at = cart.lines.indexOf(line);
    if (at == -1) return;
    final l10n = AppLocalizations.of(context);
    final view = View.of(context);
    final before = _lost;
    // Removing is its last change, from which the 24 hours count.
    final _Lost lost = (from: cart.changed(ref.read(clockProvider)()), at: at);
    _forget?.cancel();
    setState(() => _lost = lost);
    if (!await _change(() => _carts.removeKey(line.key))) {
      if (mounted && _lost == lost) setState(() => _lost = null);
      return;
    }
    if (!mounted || _lost != lost && _lost != before) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        l10n.customerCartRemovedSpoken(line.name),
        TextDirection.rtl,
      ),
    );
    _forgetLater(lost);
  }

  void _forgetLater(_Lost lost) {
    _forget?.cancel();
    if (lost.from.lines.length == 1) return;
    _forget = Timer(_undoTime, () => setState(() => _lost = null));
  }

  Future<void> _undo() async {
    final lost = _lost;
    if (lost == null) return;
    _forget?.cancel();
    setState(() => _lost = null);
    if (await _change(() => _carts.giveBack(lost.from, lost.at))) return;
    // The phone could not keep it: it can be asked for again.
    if (!mounted || _lost != null) return;
    setState(() => _lost = lost);
    _forgetLater(lost);
  }

  // Where it leads.

  void _open(Cart cart, CartLine line) => unawaited(
    context.push<void>(
      Uri(
        path: '/restaurants/${cart.restaurantId}/items/${line.itemId}',
        // By its key: another line may leave while it is open.
        queryParameters: {'line': line.key},
      ).toString(),
    ),
  );

  void _addMore(Cart cart) {
    final menu = '/restaurants/${cart.restaurantId}';
    if (placeUnder(_router) == menu) {
      context.pop();
    } else {
      unawaited(context.push<void>(menu));
    }
  }

  void _browse() => context.go('/');

  void _act(CartAct act, Cart cart, Map<String, LineTrouble> troubles) {
    switch (act) {
      case CartAct.next:
        unawaited(context.push<void>('/checkout'));
      case CartAct.retry:
        ref.invalidate(cartQuoteProvider);
      case CartAct.browse:
        _browse();
      case CartAct.add:
        _addMore(cart);
      case CartAct.trim:
        _show(_rows[cart.lines.first.key]);
      case CartAct.review:
        final first = cart.lines.firstWhere(
          (line) => troubles.containsKey(line.key),
        );
        setState(() => _hot = first.key);
        _show(_rows[first.key]);
      // The place's panel opens from the button itself.
      case CartAct.place:
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final carts = ref.watch(cartProvider);
    final cart = carts.value?.cart;
    final read = ref.watch(cartQuoteProvider);
    final error = read.isLoading ? null : read.error;
    final gone = error is DioException && error.response?.statusCode == 404;
    final stop = ref.watch(stopMessageProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final bare = cart == null || gone;
    return CartExpiry(
      child: Scaffold(
        backgroundColor: colors.canvas,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (stop != null) HomeNoticeStrip(notice: StopNotice(stop)),
            MediaQuery.removePadding(
              context: context,
              // The strip is under the phone's own bar already.
              removeTop: stop != null,
              child: _Head(
                title: bare
                    ? l10n.customerCart
                    : l10n.customerCartOf(cart.restaurantName),
                left: _left,
              ),
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: carts.isLoading && !carts.hasValue
                    ? Center(child: FoxLoader(label: l10n.customerCartLoading))
                    : bare
                    ? _bare(carts.value, gone: gone)
                    : _lines(context, cart, read.value, error, stop),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bare(CartState? state, {required bool gone}) {
    final expired = state?.expired ?? false;
    return CartBare(
      why: gone
          ? BareCart.gone
          : expired
          ? BareCart.expired
          : BareCart.empty,
      onBrowse: _browse,
      onUndo: gone || expired || _lost == null ? null : _undo,
    );
  }

  Widget _lines(
    BuildContext context,
    Cart cart,
    CartQuote? asked,
    Object? error,
    String? stop,
  ) {
    final l10n = AppLocalizations.of(context);
    final page = ref.watch(restaurantPageProvider(cart.restaurantId));
    // Read again for another place, the last one says nothing of this one.
    final menu = page.isReloading ? null : page.value?.body;
    final place = shownPlace(ref.watch(deliveryPointProvider));
    final answer = asked != null && asked.isOf(cart, place) ? asked : null;
    final placed = place is PointChecked || place is PointRestoring;
    final sum = sumOf(cart, asked: answer, page: menu);
    final troubles = troublesOf(cart, answer);
    final tells = tellsOf(
      l10n,
      cart: cart,
      sum: sum,
      asked: answer,
      error: error,
      placed: placed,
      outside:
          place is PointChecked && place.coverage == PointCoverage.outsideZones,
      stop: stop,
      now: ref.watch(clockProvider)(),
      page: menu,
    );
    final fee = tells.blocked && tells.act == CartAct.place
        ? FeeShown.none
        : !placed
        ? FeeShown.noPlace
        : error != null || answer != null && sum.fee == null
        ? FeeShown.unknown
        : FeeShown.amount;
    // Amounts without the delivery are no total.
    final shown = fee == FeeShown.amount ? sum : sum.itemsOnly;
    final foot = CartFoot(
      tells: tells,
      sum: shown,
      code: cart.code,
      counting: fee == FeeShown.amount && sum.total == null,
      away: _away,
      onAct: (act) => _act(act, cart, troubles),
    );
    final photos = {
      for (final category in menu?.menu ?? const <MenuCategory>[])
        for (final item in category.items) item.id: item.photoKey,
    };
    _rows.removeWhere((key, _) => !cart.lines.any((line) => line.key == key));
    final rows = <Widget>[
      for (final (at, line) in cart.lines.indexed)
        KeyedSubtree(
          key: _rows.putIfAbsent(line.key, GlobalKey.new),
          child: CartLineRow(
            index: at,
            line: line,
            photoKey: photos[line.itemId],
            trouble: troubles[line.key],
            blocked: tells.blocked,
            hot: _hot == line.key,
            onOpen: () => _open(cart, line),
            onLess: () => unawaited(_less(cart, line)),
            onMore: () => unawaited(_change(() => _carts.addOne(line.key))),
            onRemove: () => unawaited(_remove(cart, line)),
            onAccept: (price) =>
                unawaited(_change(() => _carts.acceptPrice(line.key, price))),
          ),
        ),
    ];
    if (_lost case final lost?) {
      rows.insert(
        lost.at.clamp(0, rows.length),
        _inset(
          _RemovedLine(name: lost.from.lines[lost.at].name, onUndo: _undo),
        ),
      );
    }
    return Stack(
      key: _page,
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(
          key: const Key('cart-page'),
          controller: _scroll,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: FoxSpace.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (tells.card case final card?)
                      KeyedSubtree(
                        key: _card,
                        child: _inset(
                          FoxCard(
                            key: const Key('cart-card'),
                            card: card,
                            onAdd: () => _addMore(cart),
                          ),
                        ),
                      ),
                    Column(
                      key: const Key('cart-lines'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (at, row) in rows.indexed) ...[
                          if (at > 0) _inset(const _Rule()),
                          row,
                        ],
                        if (!tells.blocked && tells.act != CartAct.add) ...[
                          _inset(const _Rule()),
                          _inset(
                            _AddMore(
                              restaurant: cart.restaurantName,
                              onPressed: () => _addMore(cart),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (sum.value != BigInt.zero)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          FoxSpace.lg,
                          FoxSpace.xs,
                          FoxSpace.lg,
                          0,
                        ),
                        child: CartReceipt(
                          key: const Key('cart-receipt'),
                          sum: sum,
                          fee: fee,
                          code: cart.code,
                        ),
                      ),
                  ],
                ),
              ),
              foot.room(context),
            ],
          ),
        ),
        Align(alignment: Alignment.bottomCenter, child: foot),
      ],
    );
  }
}

/// The page's own sides. A line has them itself, since its counter goes a little
/// over them and is pressed there too.
Widget _inset(Widget child) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
  child: child,
);

/// The way back and whose cart it is.
class _Head extends StatelessWidget {
  const _Head({required this.title, required this.left});

  final String title;

  /// Whether the page is scrolled under it.
  final ValueNotifier<bool> left;

  /// A longer title is smaller, and takes two lines.
  static const _long = 26;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final style = (title.length > _long ? FoxType.strong : FoxType.name)
        .copyWith(color: colors.text);
    return ValueListenableBuilder(
      valueListenable: left,
      builder: (context, left, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: colors.canvas,
          border: Border(
            bottom: BorderSide(
              color: left ? colors.divider : colors.canvas,
              width: FoxStroke.thin,
            ),
          ),
        ),
        child: child,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          FoxSpace.lg,
          MediaQuery.paddingOf(context).top + FoxSpace.xs,
          FoxSpace.lg,
          FoxSpace.sm,
        ),
        child: Row(
          spacing: FoxSpace.md,
          children: [
            FoxRoundButton(
              key: const Key('page-back'),
              glyph: FoxGlyph.chevronRight,
              label: AppLocalizations.of(context).customerBack,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/'),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: LayoutBuilder(
                  builder: (context, box) => Text(
                    title,
                    // Two lines hold any name but the longest in a large text,
                    // which takes a third: it is never cut.
                    style: fitted(
                      context,
                      title,
                      style,
                      width: box.maxWidth,
                      lines: 2,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) => Divider(
    height: FoxStroke.thin,
    thickness: FoxStroke.thin,
    color: Theme.of(context).extension<FoxColors>()!.divider,
  );
}

/// In the place of a line that was removed.
class _RemovedLine extends StatelessWidget {
  const _RemovedLine({required this.name, required this.onUndo});

  final String name;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: FoxSpace.md),
      padding: const EdgeInsetsDirectional.fromSTEB(
        FoxSpace.lg,
        FoxStroke.thick,
        FoxSpace.sm,
        FoxStroke.thick,
      ),
      decoration: BoxDecoration(
        color: colors.sunken,
        borderRadius: BorderRadius.circular(FoxRadius.md),
      ),
      child: Row(
        spacing: FoxSpace.sm,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: FoxSpace.sm),
              child: Text(
                l10n.customerCartRemoved(name),
                style: FoxType.label.copyWith(color: colors.text),
              ),
            ),
          ),
          FoxButton(
            key: const Key('cart-undo'),
            kind: FoxButtonKind.quiet,
            wide: false,
            label: l10n.customerCartUndo,
            onPressed: onUndo,
          ),
        ],
      ),
    );
  }
}

/// The list's last row: an empty place where the next photo would be.
class _AddMore extends StatelessWidget {
  const _AddMore({required this.restaurant, required this.onPressed});

  final String restaurant;
  final VoidCallback onPressed;

  static const _high = 64.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final under = l10n.customerCartAddMoreFrom(restaurant);
    return FoxPress(
      key: const Key('cart-add-more'),
      label: [l10n.customerCartAddMore, under].join(l10n.listSeparator),
      radius: FoxRadius.md,
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: FoxSpace.lg),
        child: Row(
          spacing: FoxSpace.md,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.customerCartAddMore,
                    style: FoxType.strong.copyWith(color: colors.text),
                  ),
                  Text(
                    under,
                    style: FoxType.label.copyWith(
                      color: colors.text2,
                      fontWeight: FoxType.book,
                    ),
                  ),
                ],
              ),
            ),
            CustomPaint(
              painter: _Dashed(colors.outline),
              child: SizedBox(
                width: rowPhotoSide,
                height: _high,
                child: Center(
                  child: FoxIcon(FoxGlyph.plus, color: colors.text),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dashed extends CustomPainter {
  const _Dashed(this.color);

  final Color color;

  static const _dash = 5.0;
  static const _gap = 4.0;
  static const _wide = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(_wide / 2),
          const Radius.circular(FoxRadius.md),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _wide;
    for (final side in edge.computeMetrics()) {
      for (var at = 0.0; at < side.length; at += _dash + _gap) {
        canvas.drawPath(side.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashed old) => color != old.color;
}
