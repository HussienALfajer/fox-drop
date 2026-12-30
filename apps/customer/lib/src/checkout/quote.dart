import 'dart:async';
import 'dart:convert';

import 'package:core_api/core_api.dart';
import 'package:core_maps/core_maps.dart' show GeoPoint;
import 'package:core_storage/core_storage.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../auth.dart';
import '../cart/cart.dart';
import '../device.dart';
import '../location/delivery_point.dart';

typedef Quote = CustomerQuoteDtoOutput;
typedef QuoteProblem = CustomerQuoteDtoOutputProblemsInner;
typedef QuoteCode = CustomerQuoteDtoOutputAvailableCodesInner;
typedef ProblemCode = CustomerQuoteDtoOutputProblemsInnerCodeEnum;

/// A quote and what it was asked for: its problems name the lines of that cart
/// by their places, and the cart or the place may have changed since.
class CartQuote {
  const CartQuote(this.cart, this.quote, {this.point});

  final Cart cart;
  final Quote quote;
  final GeoPoint? point;

  /// Whether it still says something of [now] at [place]: one about another
  /// restaurant or another place says nothing of this one.
  bool isOf(Cart now, DeliveryPointState place) =>
      cart.restaurantId == now.restaurantId &&
      place is PointChecked &&
      place.point == point;
}

/// The name of the first choice of [line] that [problem] is about, or null.
String? optionName(CartLine line, QuoteProblem problem) {
  for (final (at, id) in line.optionIds.indexed) {
    if (problem.optionIds.contains(id) && at < line.optionNames.length) {
      return line.optionNames[at];
    }
  }
  return null;
}

const _payInKey = 'checkout.pay_in';

/// «سأدفع بـ» (CU §10.5): a currency code, or null for «لم أحدد», the
/// default. The app remembers the last choice on the device.
class PayInController extends AsyncNotifier<String?> {
  DeviceStore get _store => ref.read(deviceStoreProvider);

  @override
  Future<String?> build() async {
    try {
      return await _store.read(_payInKey);
    } on Object {
      return null;
    }
  }

  Future<void> choose(String? currency) async {
    state = AsyncData(currency);
    try {
      if (currency == null) {
        await _store.delete(_payInKey);
      } else {
        await _store.write(_payInKey, currency);
      }
    } on Object {
      // Remembered for this run only.
    }
  }
}

final payInProvider = AsyncNotifierProvider<PayInController, String?>(
  PayInController.new,
);

/// The cart lines as the quote and the order command take them.
List<CustomerQuoteRequestDtoLinesInner> requestLines(Cart cart) => [
  for (final line in cart.lines)
    CustomerQuoteRequestDtoLinesInner(
      (b) => b
        ..itemId = line.itemId
        ..optionIds.replace(line.optionIds)
        ..quantity = line.quantity
        ..note = line.note
        ..knownUnitPrice = line.unitPrice,
    ),
];

/// Whether the next quote is the one asked on opening checkout: a
/// signed-in customer who opens checkout during an emergency stop counts
/// once per stop as an attempt (CU §4.7, AP §9.1.6). Marked by checkout as
/// it opens, taken by the next quote that sends a request. A plain holder, not state:
/// marking it rebuilds nothing.
class CheckoutOpening {
  bool _pending = false;

  /// The button's foot on the checkout that is there: the sent order's receipt
  /// leaves from it.
  GlobalKey? foot;

  void mark() => _pending = true;

  /// Checkout closed before any quote was sent: a later one is not it.
  void clear() => _pending = false;

  bool take() {
    final pending = _pending;
    _pending = false;
    return pending;
  }
}

final checkoutOpeningProvider = Provider<CheckoutOpening>(
  (ref) => CheckoutOpening(),
);

/// Checkout's quote of the cart at the delivery point (CU §10.6): asked again
/// whenever the cart or the point changes, on opening checkout, and after
/// sign-in, so a signed-in customer's quote checks their active orders
/// (CU §5.1). «سأدفع بـ» changes nothing in it. Null while the cart is empty or
/// no point is checked.
final quoteProvider = FutureProvider.autoDispose<CartQuote?>((ref) async {
  await ref.watch(customerAuth.session.future);
  final cart = (await ref.watch(cartProvider.future)).cart;
  final point = ref.watch(deliveryPointProvider);
  if (cart == null || point is! PointChecked) return null;
  // Taken right before the request, so a run that returns early or is
  // superseded during its waits leaves it to the next one.
  final openedCheckout = ref.read(checkoutOpeningProvider).take();
  return _ask(
    ref.watch(coreApiProvider),
    cart,
    point.point,
    code: cart.code,
    openedCheckout: openedCheckout,
  );
});

/// What a code would do to the order as it is (CU §10.4), before it goes into
/// the cart.
final codeCheckProvider = Provider<Future<Quote> Function(String code)>(
  (ref) => (code) async {
    final cart = ref.read(cartProvider).value?.cart;
    final point = ref.read(deliveryPointProvider);
    if (cart == null || point is! PointChecked) {
      throw StateError('nothing to try the code on');
    }
    final asked = await _ask(
      ref.read(coreApiProvider),
      cart,
      point.point,
      code: code,
    );
    return asked.quote;
  },
);

Future<CartQuote> _ask(
  CoreApi api,
  Cart cart,
  GeoPoint point, {
  String? code,
  bool openedCheckout = false,
}) async {
  final response = await api.getCustomerApi().customerQuoteQuote(
    customerQuoteRequestDto: CustomerQuoteRequestDto(
      (b) => b
        ..restaurantId = cart.restaurantId
        ..location.latitude = point.latitude
        ..location.longitude = point.longitude
        ..lines.replace(requestLines(cart))
        ..code = code
        ..appVersion = appVersion
        ..openedCheckout = openedCheckout,
    ),
  );
  return CartQuote(cart, response.data!, point: point);
}

/// Presses on «−» and «+» that come one after another are asked for once, this
/// long after the last of them.
const _quiet = Duration(milliseconds: 280);

/// What a quote says about the cart alone: its restaurant and its lines.
String? _content(CartState state) => switch (state.cart) {
  final cart? => jsonEncode([
    cart.restaurantId,
    for (final line in cart.lines) line.toJson(),
  ]),
  null => null,
};

/// The cart's own quote (CU §10.1): without the code, so that its total is the
/// one before the discount, and without «سأدفع بـ». It is asked again when the
/// lines or the place change, and never for a cart that has changed since. Null
/// while the cart is empty or no point is checked.
final cartQuoteProvider = FutureProvider.autoDispose<CartQuote?>((ref) async {
  await ref.watch(customerAuth.session.future);
  await ref.watch(cartProvider.selectAsync(_content));
  final point = ref.watch(
    deliveryPointProvider.select(
      (state) => switch (shownPlace(state)) {
        PointChecked(:final point) => point,
        _ => null,
      },
    ),
  );
  if (!ref.isFirstBuild) {
    // One that is left behind here asks for nothing.
    final quiet = Completer<void>();
    ref.onDispose(Timer(_quiet, quiet.complete).cancel);
    await quiet.future;
  }
  final cart = ref.read(cartProvider).value?.cart;
  return cart == null || point == null
      ? null
      : _ask(ref.watch(coreApiProvider), cart, point);
});
