import 'dart:async';

import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_platform/core_platform.dart' show updateUrl;
import 'package:core_ui/core_ui.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../account/account_state.dart';
import '../account/addresses.dart';
import '../account/office_sheet.dart';
import '../auth.dart';
import '../browsing/browsing.dart';
import '../cart/cart.dart';
import '../cart/cart_bare.dart';
import '../cart/cart_button.dart' show cartSum;
import '../cart/cart_expiry.dart';
import '../cart/cart_foot.dart' show CartFoot;
import '../cart/cart_moves.dart';
import '../cart/cart_sum.dart';
import '../content.dart';
import '../device.dart';
import '../emergency_stop.dart';
import '../home/page_head.dart';
import '../home/parts.dart';
import '../home/place_panel.dart';
import '../home/spring.dart';
import '../location/delivery_point.dart';
import '../location/pin.dart';
import '../location/position.dart';
import '../notifications/permission.dart';
import '../orders/my_orders.dart';
import '../profile/profile.dart';
import '../router.dart';
import 'address_card.dart';
import 'address_form.dart';
import 'bell_sheet.dart';
import 'checkout.dart';
import 'checkout_card.dart';
import 'checkout_foot.dart';
import 'checkout_receipt.dart';
import 'checkout_tells.dart';
import 'codes.dart';
import 'codes_sheet.dart';
import 'coupon.dart';
import 'far_pin_sheet.dart';
import 'note_part.dart';
import 'pay_part.dart';
import 'pay_with.dart';
import 'place_order.dart';
import 'problems.dart';
import 'quote.dart';

/// Checkout (CU §10.3 to §10.7): the fox says what stops the order, then where
/// it goes, the note, the code, and the receipt with how it is paid; one button
/// at the foot sends it, or settles what stops it.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

/// A line that was deleted from here: the cart it was in, and its place there.
typedef _Lost = ({Cart from, int at});

class _CheckoutScreenState extends ConsumerState<CheckoutScreen>
    with TickerProviderStateMixin {
  /// What was refused and is not mended yet.
  Set<FormProblem> _wrong = const {};

  /// Where each part of the form is, so that the first wrong one can be shown.
  final _places = {
    for (final problem in FormProblem.values)
      problem: GlobalKey(debugLabel: problem.name),
  };
  final _panel = GlobalKey<PlacePanelOriginState>();
  final _scroll = ScrollController();
  final _page = GlobalKey();
  final _card = GlobalKey();
  final _address = GlobalKey();

  /// The wrong fields and the card's lines, once the page has come to them.
  late final _fieldsShake = AnimationController(
    vsync: this,
    duration: Shakes.time,
  );
  late final _cardShakes = AnimationController(
    vsync: this,
    duration: Shakes.time,
  );
  static final _glide = SpringCurve(FoxMotion.sheet);

  /// Whether something stops the order, and whether the form is still there:
  /// both close over what they held.
  bool _stopped = false;
  bool _formShown = false;

  /// Whether the order was confirmed before it was known if the form is needed.
  bool _formAsked = false;

  /// Whether the page is scrolled under its head, and whether its card, or its
  /// address while there is no card, is out of sight.
  final _left = ValueNotifier(false);
  final _away = ValueNotifier(false);

  /// Whether the address was preselected, or the customer chose it.
  bool _addressSettled = false;
  late final CheckoutOpening _opening;
  late final AppLifecycleListener _lifecycle;

  /// Whether a press of the button is still on its way through its questions.
  bool _busy = false;
  final _foot = GlobalKey();
  final _footPlace = GlobalKey();

  /// The order as it was sent, shown until its own screen comes: the cart is
  /// already empty then.
  SentOrder? _sent;
  bool _placed = false;

  _Lost? _lost;
  Timer? _forget;

  /// «تراجع» stays this long.
  static const _undoTime = Duration(seconds: 6);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_measure);
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(placeOrderProvider.notifier).look(),
    );
    // CU §4.7: the quote asked on opening checkout says so. When the cart's
    // quote is still alive, none would be asked: ask it again.
    _opening = ref.read(checkoutOpeningProvider)
      ..mark()
      ..foot = _footPlace;
    final alive = ref.exists(quoteProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (alive) ref.invalidate(quoteProvider);
      // An earlier attempt's failure is not shown again, one without an answer
      // whose day has passed is let go, and an old cart empties (CU §10.1).
      ref.read(placeOrderProvider.notifier)
        ..done()
        ..look();
      unawaited(_carts.current().then<void>((_) {}, onError: (Object _) {}));
      _preselect();
    });
  }

  @override
  void dispose() {
    _opening.clear();
    if (_opening.foot == _footPlace) _opening.foot = null;
    _fieldsShake.dispose();
    _cardShakes.dispose();
    _lifecycle.dispose();
    _forget?.cancel();
    _scroll.dispose();
    _left.dispose();
    _away.dispose();
    super.dispose();
  }

  CartController get _carts => ref.read(cartProvider.notifier);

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
    final shown = _at(_stopped ? _card : _address);
    // Half of it is enough to be read.
    _away.value = shown != null && shown.center.dy < 0;
  }

  /// Brings what the fox says into sight.
  void _toCard() {
    if (!_scroll.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) return _scroll.jumpTo(0);
    unawaited(
      _thenShake(
        _cardShakes,
        _scroll.offset == 0
            ? null
            : _scroll.animateTo(0, duration: _glide.time, curve: _glide),
      ),
    );
  }

  Future<void> _thenShake(
    AnimationController shake,
    Future<void>? glide,
  ) async {
    await glide;
    if (mounted) unawaited(shake.forward(from: 0));
  }

  // The place.

  /// CU §10.3 item 1: the saved address the point came from, or one within
  /// 200 m, or else the point as an unsaved address. The first answer decides,
  /// unless the customer chose a point or typed an address before it came.
  void _preselect() {
    ref.listenManual(savedAddressesProvider, (previous, next) {
      final saved = next.value;
      if (_addressSettled || saved == null) return;
      _addressSettled = true;
      final point = ref.read(deliveryPointProvider);
      if (point is! PointChecked) return;
      final address = preselectedAddress(point, saved);
      if (address == null) return;
      _chooseSaved(address);
    }, fireImmediately: true);
  }

  void _chooseSaved(SavedAddress address) {
    final point = ref.read(deliveryPointProvider);
    if (point is PointChecked && point.addressId == address.id) return;
    ref
        .read(deliveryPointProvider.notifier)
        .useAddress(address.id, pinOf(address), name: nameOf(address));
  }

  void _useCurrentLocation() {
    _addressSettled = true;
    ref.read(deliveryPointProvider.notifier).useCurrentLocation();
  }

  /// A place that could not be checked is asked about again, whichever it was;
  /// a position that was not found is looked for again.
  void _retry(DeliveryPointState point) {
    if (point case PointUnavailable(failure: null)) {
      unawaited(ref.read(deliveryPointProvider.notifier).retry());
    } else {
      _useCurrentLocation();
    }
  }

  /// CU §7.4: a position worse than 100 m is adjusted on the map, which
  /// opens at it.
  Future<void> _adjustPin(GeoPoint point) async {
    final chosen = await context.push<GeoPoint>(
      pinPath(MapCamera(point, streetZoom)),
    );
    if (chosen != null && mounted) {
      _addressSettled = true;
      await ref.read(deliveryPointProvider.notifier).usePin(chosen);
    }
  }

  // The fields.

  /// The whole note as it stands (CU §10.3 item 2).
  String get _note => orderNote(
    ref.read(contentProvider).value?.orderNotes ?? const [],
    ref.read(checkoutFormProvider),
  );

  Set<FormProblem> _check() {
    final point = ref.read(deliveryPointProvider);
    return formProblems(
      ref.read(checkoutFormProvider),
      unsaved: point is PointChecked && point.addressId == null,
      note: _note,
    );
  }

  /// Takes away what is mended.
  void _mend() {
    if (_wrong.isEmpty) return;
    final still = _wrong.intersection(_check());
    if (still.length != _wrong.length) setState(() => _wrong = still);
  }

  /// A phone number in the note is refused as soon as it is left (Q25).
  void _noteLeft() {
    if (!mounted || !_check().contains(FormProblem.notePhone)) return;
    setState(() => _wrong = {..._wrong, FormProblem.notePhone});
  }

  void _refuse(Set<FormProblem> problems) {
    setState(() => _wrong = problems);
    final first = FormProblem.values.firstWhere(problems.contains);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final place =
          _places[_noteProblems.contains(first)
                  ? FormProblem.notePhone
                  : first]!
              .currentContext;
      if (place == null) return;
      Future<void> show(Duration time) => Scrollable.ensureVisible(
        place,
        alignment: _errorAt,
        duration: time,
        curve: _glide,
      );
      unawaited(
        MediaQuery.disableAnimationsOf(context)
            ? show(Duration.zero)
            : _thenShake(_fieldsShake, show(_glide.time)),
      );
    });
  }

  void _showForm() {
    setState(() => _formAsked = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final place = _places[FormProblem.street]!.currentContext;
      if (place == null) return;
      unawaited(
        Scrollable.ensureVisible(
          place,
          alignment: _errorAt,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : _glide.time,
          curve: _glide,
        ),
      );
    });
  }

  static const _noteProblems = {FormProblem.noteTooLong, FormProblem.notePhone};

  /// How far down the page the first wrong field is brought.
  static const _errorAt = 0.15;

  /// Says what went wrong over the button, which is pressed again.
  void Function(String text) _failOn() =>
      badNoteOn(context, over: _foot.currentContext?.size?.height ?? 0);

  // What changes the cart.

  /// Runs [change]; whether the phone could keep it.
  Future<bool> _change(Future<void> Function() change) async {
    final l10n = AppLocalizations.of(context);
    final fail = _failOn();
    try {
      await change();
      return true;
    } on Object {
      fail(l10n.customerSaveFailed);
      return false;
    }
  }

  /// At once, with «تراجع» for a while.
  Future<void> _remove(String key) async {
    final cart = ref.read(cartProvider).value?.cart;
    final at = cart?.lines.indexWhere((line) => line.key == key) ?? -1;
    if (cart == null || at == -1) return;
    // Removing is its last change, from which the 24 hours count.
    final _Lost lost = (from: cart.changed(ref.read(clockProvider)()), at: at);
    if (!await _change(() => _carts.removeKey(key)) || !mounted) return;
    _keepLost(lost);
  }

  void _keepLost(_Lost lost) {
    _forget?.cancel();
    setState(() => _lost = lost);
    _forget = Timer(_undoTime, () => setState(() => _lost = null));
  }

  Future<void> _undo() async {
    final lost = _lost;
    if (lost == null) return;
    _forget?.cancel();
    setState(() => _lost = null);
    if (await _change(() => _carts.giveBack(lost.from, lost.at))) return;
    // The phone could not keep it: it can be asked for again.
    if (mounted) _keepLost(lost);
  }

  // The code.

  Future<void> _openCodes() async {
    if (ref.read(customerAuth.session).value is! SignedIn) {
      // This screen waits under the sign-in.
      await context.push(signInFrom('/checkout'));
      return;
    }
    final code = await askCode(context);
    if (code != null && mounted) await _applyCode(code);
  }

  /// One code per order (CU §10.4): another one takes the place of the applied
  /// one once the customer agrees.
  Future<void> _applyCode(String code) async {
    final current = ref.read(cartProvider).value?.cart?.code;
    if (current != null) {
      if (!replacesCode(current, code)) return;
      final swap = await askCodeSwap(context, current: current, code: code);
      if (!swap || !mounted) return;
    }
    await _change(() => _carts.setCode(code));
  }

  // The money.

  /// The amount in the customer's hand belongs to one total in one currency: it
  /// is let go for good once either is another.
  void _keepHave() {
    final state = ref.read(placeOrderProvider);
    if (state is PlaceSending || state is PlaceLost) return;
    final have = ref.read(checkoutFormProvider).have;
    final asked = ref.read(quoteProvider);
    final quote = asked.isLoading || asked.hasError ? null : asked.value?.quote;
    if (have == null || quote == null) return;
    final row = payRow(payRows(quote), ref.read(payInProvider).value);
    if (stillHave(have, row) != null) return;
    ref
        .read(checkoutFormProvider.notifier)
        .update((form) => form.copyWith(have: () => null));
  }

  // What the button and the card do.

  Future<void> _act(
    CheckoutAct act,
    CheckoutReason? reason,
    CartQuote? asked,
  ) async {
    final orders = ref.read(placeOrderProvider.notifier);
    switch (act) {
      case CheckoutAct.confirm:
        await _confirm(asked);
      case CheckoutAct.again:
        await orders.again();
      case CheckoutAct.sendUnsaved:
        ref
            .read(checkoutFormProvider.notifier)
            .update((form) => form.copyWith(save: false));
        await _confirm(asked);
      case CheckoutAct.retry:
        ref.invalidate(quoteProvider);
      case CheckoutAct.adjustPin:
        if (ref.read(deliveryPointProvider) case PointChecked(:final point)) {
          await _adjustPin(point);
        }
      case CheckoutAct.locate:
        _retry(ref.read(deliveryPointProvider));
      case CheckoutAct.place:
        _panel.currentState?.open();
      case CheckoutAct.accept:
        await _change(
          () => _carts.acceptPrice(reason!.lineKey!, reason.price!),
        );
      case CheckoutAct.remove:
        await _remove(reason!.lineKey!);
      case CheckoutAct.cart:
        backToCart(GoRouter.of(context));
      case CheckoutAct.menu:
        final id = ref.read(cartProvider).value?.cart?.restaurantId;
        if (id != null) await context.push('/restaurants/$id');
      case CheckoutAct.dropCode:
        await _change(() => _carts.setCode(null));
      case CheckoutAct.browse:
        context.go('/');
      case CheckoutAct.details:
        await _completeDetails();
      case CheckoutAct.terms:
        // CU Appendix C «Terms pending»: asked again once they are closed.
        await context.push('/terms');
        if (mounted) ref.invalidate(quoteProvider);
      case CheckoutAct.orders:
        // An order that has no answer may be there since the list was read.
        if (ref.exists(myOrdersProvider)) {
          unawaited(ref.read(myOrdersProvider.notifier).readAgain());
        }
        context.go('/orders');
      case CheckoutAct.office:
        await _openOffice(asked);
      case CheckoutAct.support:
        if (_supportUri(ref.read(customerAuth.contact).value) case final uri?) {
          await ref.read(customerAuth.launch)(uri);
        }
      case CheckoutAct.update:
        if (updateUrl() case final url?) {
          await ref.read(customerAuth.launch)(url);
        }
      case CheckoutAct.address:
        if (ref.read(placeOrderProvider) case PlaceRefused(:final field?)) {
          _refuse({field});
        }
      case CheckoutAct.review:
        _toCard();
    }
  }

  static Uri? _supportUri(SupportContact? contact) =>
      switch ((contact?.whatsapp, contact?.phone)) {
        (final whatsapp?, _) => Uri.https('wa.me', '/${whatsapp.substring(1)}'),
        (_, final phone?) => Uri(scheme: 'tel', path: phone),
        _ => null,
      };

  Future<void> _openOffice(CartQuote? asked) async {
    final l10n = AppLocalizations.of(context);
    final fail = _failOn();
    final dues = asked?.quote.problems
        .where((each) => each.code == ProblemCode.duesUnpaid)
        .firstOrNull;
    final Office? office;
    try {
      office = (await ref.read(accountStateProvider.future))?.office;
    } on Object {
      return fail(l10n.statusError);
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (_) => OfficeSheet(
        office: office,
        owed: dues == null ? null : codeLacks(l10n, dues),
      ),
    );
  }

  void _toProfile() => context.go(
    Uri(
      path: '/complete-profile',
      queryParameters: {'from': '/checkout'},
    ).toString(),
  );

  /// «أكمل بياناتك» (CU §5.3), then back here with a new quote. The router
  /// opens it only for a profile it knows is missing, so the profile is read
  /// again first: this problem shows when that read had failed.
  Future<void> _completeDetails() async {
    final l10n = AppLocalizations.of(context);
    final fail = _failOn();
    final bool completed;
    try {
      completed =
          (await ref.refresh(profileProvider.future))?.completed ?? false;
    } on Object {
      return fail(l10n.statusError);
    }
    if (!mounted) return;
    completed ? ref.invalidate(quoteProvider) : _toProfile();
  }

  Future<void> _confirm(CartQuote? asked) async {
    final point = ref.read(deliveryPointProvider);
    if (_busy || asked == null || point is! PointChecked) return;
    _busy = true;
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      await _askAndSend(asked.quote, asked.cart, point);
    } finally {
      _busy = false;
    }
  }

  Future<void> _askAndSend(Quote quote, Cart cart, PointChecked point) async {
    // What this phone can tell alone comes first (CU §7.4, §10.7).
    if (isLoose(point)) return _adjustPin(point.point);
    final problems = _check();
    if (problems.isNotEmpty) return _refuse(problems);
    // What was written for another place is never sent unseen.
    if (point.addressId == null && !_formShown) return _showForm();
    final session = ref.read(customerAuth.session).value;
    // CU §10.7 item 2: a guest signs in here and comes back, to confirm what
    // the account's own quote says. This screen waits under the sign-in.
    if (session is! SignedIn) {
      // Never waited for: the sign-in goes back by its own route, and this
      // would not end, with the button dead.
      unawaited(context.push(signInFrom('/checkout')));
      return;
    }
    // «أكمل بياناتك» comes before the first order (CU §5.3): the server
    // refuses one without it.
    final l10n = AppLocalizations.of(context);
    final fail = _failOn();
    final bool completed;
    try {
      completed = (await ref.read(profileProvider.future))?.completed ?? false;
    } on Object {
      ref.invalidate(profileProvider);
      return fail(l10n.statusError);
    }
    if (!mounted) return;
    if (!completed) return _toProfile();
    final far = await farPin(ref.read(positionSourceProvider), point.point);
    if (!mounted) return;
    if (far != null) {
      final said = await askFarPin(
        context,
        pin: point.point,
        phone: far.phone,
        metres: far.metres,
      );
      if (said == FarPin.change) _panel.currentState?.open();
      if (said != FarPin.send || !mounted) return;
    }
    // CU §10.7 item 4 (Q11): the first order asks for notifications; the
    // order goes whatever the answer.
    final ask = ref.read(notificationAskProvider);
    try {
      if (await ask.due()) {
        if (!mounted) return;
        final allow = await askBell(context, restaurant: cart.restaurantName);
        await ask.answer(allow: allow);
      }
    } on Object {
      // The phone could not ask, or keep the answer.
    }
    if (!mounted) return;
    // The page could be changed until here: what goes is what was confirmed,
    // or else the customer confirms what it shows now.
    if (!_isStill(quote, cart, point)) return fail(l10n.customerQuoteChanged);
    final late = _check();
    if (late.isNotEmpty) return _refuse(late);
    final form = ref.read(checkoutFormProvider);
    final pay = paySent(
      payRows(quote),
      ref.read(payInProvider).value,
      form.have,
    );
    await ref
        .read(placeOrderProvider.notifier)
        .place(
          PlaceCommand(
            cart: cart,
            quote: quote,
            point: point,
            form: form,
            note: _note,
            payIn: pay.payIn,
            payWith: pay.payWith,
          ),
        );
  }

  bool _isStill(Quote quote, Cart cart, PointChecked point) {
    final cartNow = ref.read(cartProvider).value?.cart;
    final pointNow = ref.read(deliveryPointProvider);
    return cartNow != null &&
        sameOrder(cartNow, cart) &&
        cartNow.code == cart.code &&
        pointNow is PointChecked &&
        pointNow.point == point.point &&
        pointNow.addressId == point.addressId &&
        ref.read(quoteProvider).value?.quote.version == quote.version;
  }

  void _placeChanged(PlaceState? was, PlaceState now) {
    if (was case PlaceSending(:final sent?)) _sent = sent;
    if (now case PlaceSending(:final sent?)) _sent = sent;
    // Its listener in the app may have settled it before this one hears.
    if (was is PlacePlaced || now is PlacePlaced) {
      setState(() => _placed = true);
    }
    // Marked at once, so the card's words have a field to speak of.
    if (now case PlaceRefused(:final field?)) setState(() => _wrong = {field});
    // What came of the sending is said at the top.
    if (now is PlaceLost || now is PlaceRefused) _toCard();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    ref
      ..listen(checkoutFormProvider, (_, _) => _mend())
      ..listen(quoteProvider, (_, _) => _keepHave())
      ..listen(payInProvider, (_, _) => _keepHave())
      ..listen(placeOrderProvider, _placeChanged);
    final carts = ref.watch(cartProvider);
    final state = ref.watch(placeOrderProvider);
    final sending = _placed ? PlaceSending(_sent) : state;
    final sent = switch (sending) {
      PlaceSending(:final sent) => sent,
      PlaceLost(:final sent) => sent,
      _ => null,
    };
    final cart = sent?.cart ?? carts.value?.cart;
    final read = ref.watch(quoteProvider);
    final error = read.isLoading ? null : read.error;
    final gone =
        sent == null &&
        error is DioException &&
        error.response?.statusCode == 404;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    return CartExpiry(
      child: Scaffold(
        backgroundColor: colors.canvas,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHead(
              // With no cart left it is the cart's own page.
              title: carts.hasValue && (cart == null || gone)
                  ? l10n.customerCart
                  : l10n.customerCheckoutTitle,
              left: _left,
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: carts.isLoading && !carts.hasValue
                    ? Center(child: FoxLoader(label: l10n.customerCartLoading))
                    : cart == null || gone
                    ? CartBare(
                        why: gone
                            ? BareCart.gone
                            : carts.value?.expired ?? false
                            ? BareCart.expired
                            : BareCart.empty,
                        onBrowse: () => context.go('/'),
                      )
                    : _body(cart, sent, sending, read, error),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _lowGap = 14.0;

  Widget _body(
    Cart cart,
    SentOrder? sent,
    PlaceState sending,
    AsyncValue<CartQuote?> read,
    Object? error,
  ) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(deliveryPointProvider);
    final point = sent?.point ?? now;
    final last = read.value;
    final asked = sent != null
        ? CartQuote(sent.cart, sent.quote, point: sent.point.point)
        : last != null && last.isOf(cart, point)
        ? last
        : null;
    final counting =
        sent == null &&
        error == null &&
        (read.isLoading ||
            point is PointLocating ||
            point is PointRestoring ||
            point is PointChecked && asked == null);
    final page = ref.watch(restaurantPageProvider(cart.restaurantId));
    final contact = ref.watch(customerAuth.contact).value;
    final tells = checkoutTells(
      l10n,
      cart: cart,
      asked: asked,
      error: error,
      place: point,
      sending: sending,
      stop: ref.watch(stopMessageProvider),
      now: ref.watch(clockProvider)(),
      support: _supportUri(contact) != null,
      updates: updateUrl() != null,
    );
    final locked = sending is PlaceSending || sending is PlaceLost;
    final quote = asked?.quote;
    bool has(ProblemCode code) =>
        quote?.problems.any((each) => each.code == code) ?? false;
    final shown = sent == null && error != null
        ? SumShown.items
        : point is PointChecked &&
                  point.coverage == PointCoverage.outsideZones ||
              has(ProblemCode.notCovered) ||
              has(ProblemCode.outsideZones)
        ? SumShown.nowhere
        : counting
        ? SumShown.counting
        : quote == null || unpricedCodes.any(has)
        ? SumShown.items
        : SumShown.whole;
    final payIn = sent == null
        ? ref.watch(payInProvider).value
        : sent.body.payIn;
    final form = ref.watch(checkoutFormProvider);
    final rows = quote == null ? const <PayRow>[] : payRows(quote);
    final signedIn = ref.watch(customerAuth.session).value is SignedIn;
    final addresses = ref.watch(savedAddressesProvider);
    final saved = addresses.value ?? const [];
    // While it is sent, or has no answer, a press leads to what says why.
    Widget locks(Widget child) => GestureDetector(
      behavior: locked ? HitTestBehavior.opaque : HitTestBehavior.deferToChild,
      excludeFromSemantics: true,
      onTap: locked ? _toCard : null,
      child: IgnorePointer(ignoring: locked, child: child),
    );
    // The cart's own, while its page is under this one.
    final under = ref.exists(cartQuoteProvider)
        ? ref.watch(cartQuoteProvider).value?.quote
        : null;
    final foot = CheckoutFoot(
      place: _footPlace,
      cart: under == null
          ? null
          : (
              pieces: cartSum(cart).count,
              total: l10n.formatMoney(under.money.total, under.currency),
              line: CartFoot.includes(
                l10n,
                code: cart.code,
                fee: BigInt.parse(under.money.deliveryFee),
                currency: under.currency,
              ),
            ),
      tells: tells,
      total: shown == SumShown.whole
          ? l10n.formatMoney(quote!.money.total, quote.currency)
          : null,
      counting: counting,
      guest: ref.watch(customerAuth.session).hasValue && !signedIn,
      paid:
          shown == SumShown.whole &&
          BigInt.parse(quote!.money.total) > BigInt.zero,
      goesTo: shown == SumShown.whole && point is PointChecked
          ? l10n.customerGoesTo(
              placeText(l10n, point, saved),
              estimateText(l10n, quote!.estimate.fromMin, quote.estimate.toMin),
            )
          : null,
      away: _away,
      onAct: (act, reason) => unawaited(_act(act, reason, asked)),
      onPlaceChosen: () => _addressSettled = true,
    );
    final gap = SizedBox(height: shortPhone(context) ? _lowGap : FoxSpace.xl);
    final unsaved = point is PointChecked && point.addressId == null;
    // Until the saved addresses are read the place may still be one of them:
    // the form would open only to close.
    final asks =
        unsaved &&
        (_addressSettled ||
            _formAsked ||
            _wrong.isNotEmpty ||
            addresses.hasValue ||
            // Kept while they are read again.
            addresses.hasError);
    if (asks) _formShown = true;
    _stopped = tells.reasons.isNotEmpty;
    final code = cart.code;
    Widget inset(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
      child: child,
    );
    Widget card(Widget child) => Padding(
      padding: const EdgeInsets.fromLTRB(
        FoxSpace.lg,
        0,
        FoxSpace.lg,
        FoxSpace.md,
      ),
      child: child,
    );
    // Read again from the start once an order that waited is there, and when
    // the account that wrote it leaves.
    final session = ref.watch(customerAuth.session).value;
    final kept = (
      sending is PlaceLost ? sending.sent.key : null,
      session is SignedIn ? session.accountId : null,
    );
    return Stack(
      key: _page,
      fit: StackFit.expand,
      children: [
        SingleChildScrollView(
          key: const Key('checkout-page'),
          controller: _scroll,
          padding: const EdgeInsets.only(top: FoxSpace.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Folds(
                child: _stopped
                    ? card(
                        KeyedSubtree(
                          key: _card,
                          child: CheckoutCard(
                            key: const Key('checkout-card'),
                            tells: tells,
                            shake: _cardShakes,
                            onAct: (act, reason) =>
                                unawaited(_act(act, reason, asked)),
                          ),
                        ),
                      )
                    : null,
              ),
              Folds(
                child: switch (_lost) {
                  final lost? when !locked => card(
                    RemovedCard(
                      key: const Key('checkout-undo'),
                      name: lost.from.lines[lost.at].name,
                      onUndo: _undo,
                    ),
                  ),
                  _ => null,
                },
              ),
              locks(
                inset(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      KeyedSubtree(
                        key: _address,
                        child: AddressCard(
                          panel: _panel,
                          onChosen: () => _addressSettled = true,
                          above: _formShown,
                          sent: sent,
                          arrives: !tells.reasons.any((each) => each.closed),
                        ),
                      ),
                      Folds(
                        onClosed: () => setState(() => _formShown = false),
                        child: asks
                            ? AddressForm(
                                key: ValueKey(('address', kept)),
                                wrong: _wrong,
                                places: _places,
                                shake: _fieldsShake,
                                onEdit: () => _addressSettled = true,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              gap,
              locks(
                KeyedSubtree(
                  key: _places[FormProblem.notePhone],
                  child: NotePart(
                    key: ValueKey(('note', kept)),
                    wrong: _wrong,
                    shake: _fieldsShake,
                    onLeft: _noteLeft,
                  ),
                ),
              ),
              gap,
              locks(
                inset(
                  Coupon(
                    signedIn: signedIn,
                    code: code,
                    quote: shown == SumShown.whole && asked!.cart.code == code
                        ? quote
                        : null,
                    problem: counting ? null : codeProblem(cart, asked),
                    onOpen: () => unawaited(_openCodes()),
                    onApply: (code) => unawaited(_applyCode(code)),
                    onRemove: () =>
                        unawaited(_change(() => _carts.setCode(null))),
                  ),
                ),
              ),
              gap,
              inset(
                CheckoutReceipt(
                  cart: cart,
                  sum: sumOf(
                    cart,
                    asked: asked,
                    page: page.isReloading ? null : page.value?.body,
                  ),
                  quote: quote,
                  troubles: troublesOf(cart, asked),
                  shown: shown,
                  oldFee: counting ? null : tells.oldFee,
                  pay:
                      shown == SumShown.counting ||
                          shown == SumShown.whole &&
                              !has(ProblemCode.ratesUnavailable)
                      ? locks(
                          PayPart(
                            rows: rows,
                            chosen: payIn,
                            have: form.have,
                            counting: counting,
                            onPay: (currency) => unawaited(
                              ref.read(payInProvider.notifier).choose(currency),
                            ),
                            onHave: (have) => ref
                                .read(checkoutFormProvider.notifier)
                                .update(
                                  (form) => form.copyWith(have: () => have),
                                ),
                          ),
                        )
                      : null,
                  onEdit: locked
                      ? null
                      : () => backToCart(GoRouter.of(context)),
                ),
              ),
              foot.room(context),
            ],
          ),
        ),
        // The keyboard has no room for it.
        if (MediaQuery.viewInsetsOf(context).bottom == 0)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: KeyedSubtree(key: _foot, child: foot),
          ),
      ],
    );
  }
}
