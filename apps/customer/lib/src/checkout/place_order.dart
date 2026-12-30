import 'dart:async';
import 'dart:convert';

import 'package:core_api/core_api.dart';
import 'package:core_auth/core_auth.dart';
import 'package:core_storage/core_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account/addresses.dart';
import '../api.dart';
import '../browsing/browse_cache.dart';
import '../cart/cart.dart';
import '../device.dart';
import '../location/delivery_point.dart';
import '../location/last_place.dart';
import '../location/position.dart';
import 'checkout.dart';
import 'quote.dart';

/// The far-pin check (CU §7.5): `customer.far_pin_warn_m`'s default. The
/// apps read no settings yet, so the default is fixed here.
const farPinWarnMetres = 1000.0;

/// The far-pin check waits this long for a fresh position (CU §7.5, fixed).
const farPinTimeLimit = Duration(seconds: 5);

/// The far-pin check (CU §7.5), on the device only: where the phone is, and
/// how many metres from [pin], when that is more than [farPinWarnMetres], or
/// else null. Without the permission, or without a position accurate to 100 m
/// within 5 seconds, there is no check.
Future<({GeoPoint phone, double metres})?> farPin(
  PositionSource source,
  GeoPoint pin,
) async {
  final result = await source.current(timeLimit: farPinTimeLimit, ask: false);
  final fix = result.fix;
  if (fix == null || fix.accuracyMetres > accurateMetres) return null;
  final metres = fix.point.metresTo(pin);
  return metres > farPinWarnMetres ? (phone: fix.point, metres: metres) : null;
}

/// An order as it was sent, kept on the phone from before it goes until its
/// answer comes (U22): sent again it is this very [body] with this very [key],
/// and the page shows what it was made of.
class SentOrder {
  const SentOrder({
    required this.key,
    required this.at,
    required this.body,
    required this.cart,
    required this.quote,
    required this.place,
    required this.form,
    this.ahead = Duration.zero,
  });

  final String key;

  /// Just before it was first sent, on the server's clock.
  final DateTime at;

  /// How far that clock was ahead of the phone's.
  final Duration ahead;
  final CustomerPlaceOrderDto body;
  final Cart cart;
  final Quote quote;
  final LastPlace place;
  final CheckoutForm form;

  /// Where it goes, as the page shows it.
  PointChecked get point => PointChecked(
    point: place.point,
    accuracyMetres: place.accuracyMetres,
    coverage: PointCoverage.served,
    zoneName: place.zoneName,
    addressId: place.addressId,
    addressName: place.addressName,
  );

  String encode() => jsonEncode({
    'key': key,
    'at': at.toUtc().toIso8601String(),
    'ahead': ahead.inMilliseconds,
    'body': standardSerializers.serializeWith(
      CustomerPlaceOrderDto.serializer,
      body,
    ),
    'cart': cart.toJson(),
    'quote': standardSerializers.serializeWith(Quote.serializer, quote),
    'place': place.encode(),
    'form': form.toJson(),
  });

  /// Null for a value this version cannot read. What the page shows of it may
  /// be from an older version of the app: [shown] stands in for a part that
  /// cannot be read, so the command itself can still go again.
  static SentOrder? decode(String value, {SentOrder? shown}) {
    T part<T>(T Function() read, T? instead) {
      try {
        return read();
      } on Object {
        if (instead == null) rethrow;
        return instead;
      }
    }

    try {
      final json = jsonDecode(value) as Map<String, Object?>;
      return SentOrder(
        key: json['key']! as String,
        at: DateTime.parse(json['at']! as String),
        ahead: Duration(milliseconds: json['ahead']! as int),
        body: standardSerializers.deserializeWith(
          CustomerPlaceOrderDto.serializer,
          json['body'],
        )!,
        // Never another one: it is the cart that is emptied once this is
        // placed. The app's own cart is kept the same way, so every version
        // reads it.
        cart: Cart.fromJson(json['cart']! as Map<String, dynamic>),
        quote: part(
          () => standardSerializers.deserializeWith(
            Quote.serializer,
            json['quote'],
          )!,
          shown?.quote,
        ),
        place: part(
          () => LastPlace.decode(json['place']! as String)!,
          shown?.place,
        ),
        form: part(
          () => CheckoutForm.fromJson(json['form']! as Map<String, Object?>),
          shown?.form,
        ),
      );
    } on Object {
      return null;
    }
  }
}

/// The server knows a key for 24 hours (CU §10.7). A minute less, so that what
/// is sent in the last one still finds it.
const sentLifetime = Duration(hours: 23, minutes: 59);

sealed class PlaceState {
  const PlaceState();
}

class PlaceIdle extends PlaceState {
  const PlaceIdle();
}

/// «جارٍ إرسال طلبك…»: nothing can be changed or pressed. [sent] is null while
/// the address is still being saved.
class PlaceSending extends PlaceState {
  const PlaceSending([this.sent]);

  final SentOrder? sent;
}

/// No answer came: it may be placed. Only an answer to it ends this, or its day.
class PlaceLost extends PlaceState {
  const PlaceLost(this.sent);

  final SentOrder sent;
}

enum PlaceRefusal {
  /// Something is not as it was confirmed (Q10): the customer confirms again.
  changed,

  /// «احفظ هذا العنوان» failed: the order was not sent.
  save,

  /// A field of the address is refused.
  field,

  /// The place is outside every zone now.
  outside,

  /// The saved address was deleted.
  addressGone,

  /// Anything else.
  other,
}

/// The order was not placed.
class PlaceRefused extends PlaceState {
  const PlaceRefused(this.why, {required this.sent, this.field, this.now});

  final PlaceRefusal why;
  final SentOrder sent;

  /// Of [PlaceRefusal.field].
  final FormProblem? field;

  /// The quote that came with a [PlaceRefusal.changed].
  final Quote? now;
}

class PlacePlaced extends PlaceState {
  const PlacePlaced(this.orderId, {this.sent});

  final SentOrder? sent;

  /// Null when the answer does not name it: «طلباتي» has it.
  final String? orderId;
}

/// What «تأكيد الطلب» sends (CU §10.7 item 5).
class PlaceCommand {
  const PlaceCommand({
    required this.cart,
    required this.quote,
    required this.point,
    required this.form,
    required this.note,
    required this.payIn,
    required this.payWith,
  });

  final Cart cart;
  final Quote quote;

  /// A saved address, or else [form]'s unsaved one is at it.
  final PointChecked point;
  final CheckoutForm form;

  /// The whole of it ([orderNote]).
  final String note;
  final String? payIn;
  final String? payWith;
}

/// Places the order (CU §10.7): one at most. It lives while the app runs, so
/// leaving checkout never cancels a command in flight, and one without an
/// answer is there again when the app is opened.
class PlaceOrderController extends Notifier<PlaceState> {
  /// Which account's work goes on: what belongs to an earlier one says nothing
  /// of this one.
  int _turn = 0;
  String? _account;
  Timer? _day;

  @override
  PlaceState build() {
    final turn = ++_turn;
    _account = browsingAccount(ref);
    ref
      ..onDispose(() => _day?.cancel())
      ..listen(checkoutFormProvider, (was, now) {
        // The refused address is written anew.
        if (state case PlaceRefused(
          why: PlaceRefusal.field || PlaceRefusal.save,
          :final sent,
        ) when !now.sameAddress(sent.form)) {
          state = const PlaceIdle();
        }
      });
    if (_account case final account?) unawaited(_restore(account, turn));
    return const PlaceIdle();
  }

  DeviceStore get _store => ref.read(deviceStoreProvider);
  CustomerApi get _api => ref.read(coreApiProvider).getCustomerApi();
  CartController get _carts => ref.read(cartProvider.notifier);
  static String _keyOf(String account) => 'checkout.sent.$account';

  /// How long ago [sent] went, on the server's clock, since the phone's may be
  /// set back. Until the server's first answer after the app was opened, that
  /// clock is as far ahead as it was then.
  Duration _ageOf(SentOrder sent) {
    final known = ref.read(serverClockProvider).offset;
    final ahead = known == Duration.zero ? sent.ahead : known;
    return ref.read(clockProvider)().add(ahead).difference(sent.at).abs();
  }

  bool _isOver(SentOrder sent) => _ageOf(sent) >= sentLifetime;

  /// The order [account] has no answer about, if there is one ([shown]:
  /// [SentOrder.decode]).
  Future<SentOrder?> _read(String account, {SentOrder? shown}) async {
    final value = await _store.read(_keyOf(account));
    return value == null ? null : SentOrder.decode(value, shown: shown);
  }

  Future<void> _forget(String account) async {
    try {
      await _store.delete(_keyOf(account));
    } on Object {
      // Asked about again, the server answers with the same order.
    }
  }

  Future<void> _restore(String account, int turn) async {
    final SentOrder? sent;
    try {
      sent = await _read(account);
    } on Object {
      // [place] reads it again before anything is sent.
      return;
    }
    if (sent == null || turn != _turn || state is! PlaceIdle) return;
    ref.read(checkoutFormProvider.notifier).update((_) => sent!.form);
    _lose(sent);
    look();
  }

  void _lose(SentOrder sent) {
    state = PlaceLost(sent);
    _day?.cancel();
    final left = sentLifetime - _ageOf(sent);
    _day = Timer(left.isNegative ? Duration.zero : left, look);
  }

  /// Lets go of an order without an answer once its day is over: the server
  /// has forgotten its key, so it is never sent again.
  void look() {
    if (state case PlaceLost(:final sent) when _isOver(sent)) {
      unawaited(_letGo(sent));
    }
  }

  Future<void> _letGo(SentOrder sent) async {
    _day?.cancel();
    state = const PlaceSending();
    final turn = _turn;
    try {
      await _carts.expireWith(sent.cart);
    } on Object {
      // The phone could not keep it: the cart expires by itself.
    }
    if (turn != _turn) return;
    await _forget(_account!);
    if (turn == _turn) state = const PlaceIdle();
  }

  Future<void> place(PlaceCommand command) async {
    final account = _account;
    if (account == null || state is! PlaceIdle && state is! PlaceRefused) {
      return;
    }
    final turn = _turn;
    state = const PlaceSending();
    // What a refusal before the sending is about.
    var sent = _order(command, command.point);
    try {
      final kept = await _read(account, shown: sent);
      if (turn != _turn) return;
      if (kept != null) {
        _lose(kept);
        return look();
      }
      final cart = await _carts.current();
      if (turn != _turn) return;
      if (cart == null) {
        state = const PlaceIdle();
        return;
      }
    } on Object {
      if (turn == _turn) state = PlaceRefused(PlaceRefusal.other, sent: sent);
      return;
    }
    if (command.point.addressId == null && command.form.save) {
      final name = nameOfForm(command.form);
      final String id;
      try {
        id = await ref
            .read(addressBookProvider)
            .create(newAddressDto(command.point.point, command.form));
      } on Object {
        if (turn == _turn) state = PlaceRefused(PlaceRefusal.save, sent: sent);
        return;
      }
      if (turn != _turn) return;
      ref.invalidate(savedAddressesProvider);
      ref
          .read(deliveryPointProvider.notifier)
          .adoptAddress(id, command.point.point, name: name);
      sent = _order(command, command.point.withAddress(id, name));
    }
    try {
      // Before it goes: an app that is closed meanwhile still knows it.
      await _store.write(_keyOf(account), sent.encode());
    } on Object {
      await _forget(account);
      if (turn == _turn) state = PlaceRefused(PlaceRefusal.other, sent: sent);
      return;
    }
    // Signed out meanwhile: it never goes.
    if (turn != _turn) return _forget(account);
    state = PlaceSending(sent);
    await _send(account, sent, turn, first: true);
  }

  /// «إعادة المحاولة» without an answer: the same command with the same key,
  /// whatever became of the cart and the quote since.
  Future<void> again() async {
    if (state case PlaceLost(:final sent)) {
      if (_isOver(sent)) return look();
      _day?.cancel();
      state = PlaceSending(sent);
      await _send(_account!, sent, _turn, first: false);
    }
  }

  Future<void> _send(
    String account,
    SentOrder sent,
    int turn, {
    required bool first,
  }) async {
    try {
      final response = await _api.customerOrdersPlace(
        idempotencyKey: sent.key,
        customerPlaceOrderDto: sent.body,
      );
      final id = response.data!.order.id;
      await _placed(account, sent, turn, id);
    } on DioException catch (error) {
      await _refused(account, sent, turn, error, first: first);
    } on Object {
      // An answer that is not the server's.
      if (turn == _turn) _lose(sent);
    }
  }

  Future<void> _placed(
    String account,
    SentOrder sent,
    int turn,
    String? id,
  ) async {
    // The cart goes first, whoever is signed in by now: the key is let go only
    // when nothing is left that could be sent as a second order.
    try {
      final cart = ref.read(cartProvider).value?.cart;
      // One that was changed since is another order.
      if (cart != null && sameOrder(cart, sent.cart)) await _carts.clear();
      await _forget(account);
    } on Object {
      // The phone could not empty it: a press asks about the same order.
    }
    if (turn != _turn) return;
    ref.read(checkoutFormProvider.notifier).reset();
    state = PlacePlaced(id, sent: sent);
  }

  Future<void> _refused(
    String account,
    SentOrder sent,
    int turn,
    DioException error, {
    required bool first,
  }) async {
    final status = error.response?.statusCode;
    final body = error.response?.data;
    final code = body is Map ? body['error'] : null;
    if (status == 422 && code == 'idempotency_key_reused') {
      // The key is this order's alone, so it was placed.
      return _placed(account, sent, turn, null);
    }
    if (!_settles(status, body, code, first: first)) {
      if (turn == _turn) _lose(sent);
      return;
    }
    await _forget(account);
    if (turn != _turn) return;
    ref
      ..invalidate(quoteProvider)
      ..invalidate(cartQuoteProvider);
    PlaceRefused refused(PlaceRefusal why, {FormProblem? field, Quote? now}) =>
        PlaceRefused(why, sent: sent, field: field, now: now);
    switch ((status, code)) {
      case (409, 'quote_changed'):
        state = refused(PlaceRefusal.changed, now: _quoteOf(body));
      case (409, 'order_blocked'):
        final now = _quoteOf(body);
        await _acceptPrices(sent, now);
        if (turn == _turn) state = refused(PlaceRefusal.changed, now: now);
      case (409, 'outside_zones'):
        state = refused(PlaceRefusal.outside);
      case (404, 'unknown_address'):
        ref.invalidate(savedAddressesProvider);
        state = refused(PlaceRefusal.addressGone);
      case (400, _):
        final field = _fieldOf(body);
        state = refused(
          field == null ? PlaceRefusal.other : PlaceRefusal.field,
          field: field,
        );
      default:
        state = refused(PlaceRefusal.other);
    }
  }

  /// Whether the answer proves that this command was not placed. The first
  /// time, any refusal does. Later, one that stops before the orders (a full
  /// server, a sign-in, a wall on the way) says nothing of the first time.
  static bool _settles(
    int? status,
    Object? body,
    Object? code, {
    required bool first,
  }) {
    if (status == null) return false;
    if (first) return status >= 400 && status < 500 && status != 408;
    return switch (status) {
      400 => body is Map,
      409 => code != null,
      404 => code == 'unknown_restaurant' || code == 'unknown_address',
      _ => false,
    };
  }

  static Quote? _quoteOf(Object? body) {
    try {
      return standardSerializers.deserializeWith(
        Quote.serializer,
        (body! as Map)['quote'],
      );
    } on Object {
      return null;
    }
  }

  /// When only prices changed, «تأكيد الطلب» is the consent to them (Q10).
  Future<void> _acceptPrices(SentOrder sent, Quote? now) async {
    if (now == null ||
        now.problems.any((each) => each.code != ProblemCode.priceChanged)) {
      return;
    }
    try {
      for (final problem in now.problems) {
        final at = problem.line;
        if (at == null || at >= sent.cart.lines.length) continue;
        final price = now.lines[at].unitPrice;
        if (price == null) continue;
        await _carts.acceptPrice(sent.cart.lines[at].key, price);
      }
    } on Object {
      // Each line asks for its own «موافق» then.
    }
  }

  /// The field of the address that a validation answer names, if it is one.
  static FormProblem? _fieldOf(Object? body) {
    final errors = body is Map ? body['errors'] : null;
    if (errors is! List) return null;
    for (final each in errors) {
      if (each case {'path': ['unsavedAddress', final String name, ...]}) {
        final field = switch (name) {
          'street' => FormProblem.street,
          'floor' => FormProblem.floor,
          'landmark' => FormProblem.landmark,
          'recipientName' => FormProblem.recipientName,
          'contactPhone' => FormProblem.contactPhone,
          'directions' => FormProblem.directions,
          _ => null,
        };
        if (field != null) return field;
      }
    }
    return null;
  }

  /// The order's screen was opened, or checkout was opened again after a
  /// refusal. An order without an answer stays.
  void done() {
    if (state is PlaceRefused || state is PlacePlaced) {
      state = const PlaceIdle();
    }
  }

  SentOrder _order(PlaceCommand command, PointChecked point) => SentOrder(
    key: uuidV4(),
    at: ref.read(clockProvider)().add(ref.read(serverClockProvider).offset),
    ahead: ref.read(serverClockProvider).offset,
    body: _body(command, point.addressId),
    cart: command.cart,
    quote: command.quote,
    place: LastPlace(
      point: point.point,
      accuracyMetres: point.accuracyMetres,
      zoneName: point.zoneName,
      addressId: point.addressId,
      addressName: point.addressName,
      accountId: _account,
    ),
    form: command.form,
  );

  CustomerPlaceOrderDto _body(PlaceCommand command, String? addressId) {
    final form = command.form;
    final at = command.point.point;
    return CustomerPlaceOrderDto(
      (b) => b
        ..restaurantId = command.cart.restaurantId
        ..lines.replace(requestLines(command.cart))
        ..payIn = command.payIn
        ..payWith = command.payWith
        ..code = command.cart.code
        ..appVersion = appVersion
        ..quoteVersion = command.quote.version
        ..addressId = addressId
        ..unsavedAddress = addressId != null
            ? null
            : (CustomerPlaceOrderDtoUnsavedAddressBuilder()
                ..location.latitude = at.latitude
                ..location.longitude = at.longitude
                ..street = _t(form.street)
                ..floor = _optional(form.floor)
                ..landmark = _t(form.landmark)
                ..contactPhone = form.contactE164
                ..recipientName = form.contactE164 == null
                    ? null
                    : _t(form.recipientName)
                ..directions = _optional(form.directions))
        ..note = _optional(command.note),
    );
  }
}

String _t(String value) => value.trim();

String? _optional(String value) => _t(value).isEmpty ? null : _t(value);

final placeOrderProvider = NotifierProvider<PlaceOrderController, PlaceState>(
  PlaceOrderController.new,
);
