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
import '../home/opening.dart';
import '../home/parts.dart';
import '../home/spring.dart';
import '../item/item_photo.dart' show rowPhotoSide;
import '../location/delivery_point.dart';
import '../router.dart';
import 'cart.dart';
import 'cart_bare.dart';
import 'cart_expiry.dart';
import 'cart_foot.dart';
import 'cart_line.dart';
import 'cart_moves.dart';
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

/// A place of the list, and what stands in it: a line, or since [lost] «تراجع»
/// for it. It closes when neither is there any more.
class _Place {
  _Place(this.line, {this.lost = false});

  String? line;
  bool lost;

  /// Whether the last build had its line.
  bool shown = false;
  final key = UniqueKey();
  final row = GlobalKey();
}

class _CartScreenState extends ConsumerState<CartScreen>
    with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  final _page = GlobalKey();
  final _card = GlobalKey();
  final _foot = GlobalKey();

  /// The places of the list from its top: the lines, the one that was removed,
  /// and those that still close.
  final _places = <_Place>[];
  String? _placesOf;

  /// What waits, or the counters, answer the button that led to them.
  late final _answer = AnimationController(
    vsync: this,
    duration: Shakes.time,
    value: 1,
  );
  CartAct? _answers;

  /// Whether the last build had lines; null before the first.
  bool? _hadLines;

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
    _under = placeUnder(_router) ?? '';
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
    _answer.dispose();
    _scroll.dispose();
    _left.dispose();
    _away.dispose();
    super.dispose();
  }

  late final _router = ref.read(routerProvider);

  /// The page it was opened from: another restaurant's bar names whose cart it
  /// is.
  late final String _under;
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

  static final _glide = SpringCurve(FoxMotion.sheet);

  /// Glides to [line], which then answers once; one that is whole in
  /// sight answers where it is, but the counters begin with the first of them.
  Future<void> _lead(CartAct act, CartLine line) async {
    final row = _places.where((place) => !place.lost && place.line == line.key);
    final at = row.isEmpty ? null : _at(row.first.row);
    final (page, foot) = (_at(_page), _at(_foot));
    if (at == null || page == null || foot == null) return;
    final still = MediaQuery.disableAnimationsOf(context);
    final position = _scroll.position;
    final seen = at.top >= 0 && at.bottom <= foot.top;
    if (act == CartAct.trim || !seen) {
      // The line has its own space over it; more would show what is above.
      final to = (position.pixels + at.top).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (still) {
        position.jumpTo(to);
      } else if ((to - position.pixels).abs() > 1) {
        await position.animateTo(to, duration: _glide.time, curve: _glide);
        // A finger took the page meanwhile.
        if (!mounted || (position.pixels - to).abs() > 1) return;
      }
    }
    if (still) return;
    setState(() => _answers = act);
    unawaited(_answer.forward(from: 0));
  }

  Animation<double> _answerOf(CartAct? act) => act != null && _answers == act
      ? _answer
      : const AlwaysStoppedAnimation(1);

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
        unawaited(_lead(act, cart.lines.first));
      case CartAct.review:
        final first = cart.lines.firstWhere(
          (line) => troubles.containsKey(line.key),
        );
        setState(() => _hot = first.key);
        unawaited(_lead(act, first));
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
    final hadLines = _hadLines;
    if (carts.hasValue) _hadLines = !bare;
    if (bare) _places.clear();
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
                    : _OutOfGround(
                        key: ValueKey(bare),
                        moves: hadLines == bare,
                        child: bare
                            ? _bare(carts.value, gone: gone)
                            : _lines(context, cart, read.value, error, stop),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Gives each line of [cart], and the one that was removed, its place. A place
  /// goes on with what it had, so the list moves from where it was.
  void _settle(Cart cart) {
    if (_placesOf != cart.restaurantId) _places.clear();
    _placesOf = cart.restaurantId;
    final keys = {for (final line in cart.lines) line.key};
    final lost = _lost;
    final gone = lost?.from.lines[lost.at].key;
    for (final place in _places) {
      // Given back, or gone for good.
      if (place.lost && place.line != gone) {
        // Added again meanwhile, it has another place already.
        if (_places.any(
          (other) => other != place && other.line == place.line,
        )) {
          place.line = null;
        }
        place.lost = false;
      }
      if (place.line == gone && !keys.contains(gone)) place.lost = true;
    }
    bool stands(_Place place) => !place.lost && keys.contains(place.line);
    var at = 0;
    for (final line in cart.lines) {
      var found = _places.indexWhere(
        (place) => !place.lost && place.line == line.key,
      );
      if (found < at) {
        // It is further down now: where it was closes.
        if (found != -1) _places[found].line = null;
        while (at < _places.length &&
            !stands(_places[at]) &&
            !_places[at].shown) {
          at++;
        }
        if (at < _places.length && !stands(_places[at])) {
          // The same line after «تعديل»: another choice is another key.
          _places[at].line = line.key;
        } else {
          _places.insert(at, _Place(line.key));
        }
        found = at;
      }
      at = found + 1;
    }
    if (lost != null &&
        !keys.contains(gone) &&
        !_places.any((place) => place.lost)) {
      _places.insert(
        lost.at.clamp(0, _places.length),
        _Place(gone, lost: true),
      );
    }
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
      cart: cart,
      barWord:
          _under.startsWith('/restaurants/') &&
              _under != '/restaurants/${cart.restaurantId}'
          ? l10n.customerCartOf(cart.restaurantName)
          : l10n.customerCart,
      tells: tells,
      sum: shown,
      counting: fee == FeeShown.amount && sum.total == null,
      away: _away,
      onAct: (act) => _act(act, cart, troubles),
    );
    final photos = {
      for (final category in menu?.menu ?? const <MenuCategory>[])
        for (final item in category.items) item.id: item.photoKey,
    };
    _settle(cart);
    final rows = <Widget>[];
    var first = true;
    for (final place in _places) {
      final at = place.lost
          ? -1
          : cart.lines.indexWhere((line) => line.key == place.line);
      final Widget? inside;
      if (_lost case final lost? when place.lost) {
        inside = _inset(
          _RemovedLine(name: lost.from.lines[lost.at].name, onUndo: _undo),
        );
      } else if (at != -1) {
        final line = cart.lines[at];
        inside = CartLineRow(
          key: place.row,
          index: at,
          line: line,
          photoKey: photos[line.itemId],
          trouble: troubles[line.key],
          blocked: tells.blocked,
          hot: _hot == line.key,
          noticeAnswer: _answerOf(_hot == line.key ? CartAct.review : null),
          counterAnswer: _answerOf(CartAct.trim),
          onOpen: () => _open(cart, line),
          onLess: () => unawaited(_less(cart, line)),
          onMore: () => unawaited(_change(() => _carts.addOne(line.key))),
          onRemove: () => unawaited(_remove(cart, line)),
          onAccept: (price) =>
              unawaited(_change(() => _carts.acceptPrice(line.key, price))),
        );
      } else {
        inside = null;
      }
      rows.add(
        Folds(
          key: place.key,
          onClosed: () => setState(() => _places.remove(place)),
          child: inside == null
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [if (!first) _inset(const _Rule()), inside],
                ),
        ),
      );
      place.shown = at != -1;
      if (inside != null) first = false;
    }
    return Stack(
      key: _page,
      fit: StackFit.expand,
      children: [
        LeavesStill(
          child: SingleChildScrollView(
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
                      Folds(
                        child: switch (tells.card) {
                          null => null,
                          final card => KeyedSubtree(
                            key: _card,
                            child: _inset(
                              FoxCard(
                                key: const Key('cart-card'),
                                card: card,
                                onAdd: () => _addMore(cart),
                              ),
                            ),
                          ),
                        },
                      ),
                      Column(
                        key: const Key('cart-lines'),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...rows,
                          Folds(
                            child: tells.blocked || tells.act == CartAct.add
                                ? null
                                : _inset(
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const _Rule(),
                                        _AddMore(
                                          restaurant: cart.restaurantName,
                                          onPressed: () => _addMore(cart),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                        ],
                      ),
                      Folds(
                        child: sum.value == BigInt.zero
                            ? null
                            : Padding(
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
                      ),
                    ],
                  ),
                ),
                foot.room(context),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: KeyedSubtree(key: _foot, child: foot),
        ),
      ],
    );
  }
}

/// [child] comes out of the ground, which is painted over it and fades.
class _OutOfGround extends StatefulWidget {
  const _OutOfGround({super.key, required this.moves, required this.child});

  /// Whether another page was here before it.
  final bool moves;
  final Widget child;

  @override
  State<_OutOfGround> createState() => _OutOfGroundState();
}

class _OutOfGroundState extends State<_OutOfGround>
    with SingleTickerProviderStateMixin {
  late final _over = AnimationController(
    vsync: this,
    duration: FoxMotion.swap,
    value: widget.moves ? 1 : 0,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _over.value = 0;
    } else if (_over.value > 0) {
      unawaited(_over.reverse());
    }
  }

  @override
  void dispose() {
    _over.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ground = Theme.of(context).extension<FoxColors>()!.canvas;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _over,
            builder: (context, _) => _over.value == 0
                ? const SizedBox.shrink()
                : ColoredBox(color: ground.withValues(alpha: _over.value)),
          ),
        ),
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
