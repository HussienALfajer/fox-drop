// What the review of D.22c found around the sending (CU §10.7, U22): the answer
// that comes after its account left, what changes between the press and the
// sending, a kept order of another version, and whose clock counts its day.
import 'dart:async';
import 'dart:convert';

import 'package:core_auth/testing.dart';
import 'package:core_push/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/auth.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/checkout/checkout.dart';
import 'package:customer/src/checkout/place_order.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

const _none = FakeAnswer.none();
final _placed = FakeAnswer(201, {'order': orderJson()});
final _lines = [cartLine(quantity: 3)];

Future<TestApp> _open(
  WidgetTester tester, {
  required List<FakeAnswer> orders,
  MemoryDeviceStore? device,
  FakePositionSource? position,
  FakeNotificationPermission? permission,
  bool saved = true,
}) => checkoutApp(
  tester,
  lines: _lines,
  device: device,
  position: position,
  permission: permission,
  addresses: [if (saved) savedAddress(homeAddressId)],
  before: (app) => app.server
    ..on(ordersPath, orders)
    ..on('/v1/customer/orders/$runningId', [
      FakeAnswer(200, {'order': orderJson()}),
    ])
    ..on('GET /v1/customer/orders', [
      const FakeAnswer(200, {'orders': <Object>[], 'next': null}),
    ]),
);

Cart? _cart(TestApp app) => app.container.read(cartProvider).value?.cart;
Iterable<String> _kept(TestApp app) =>
    app.device.values.keys.where((key) => key.startsWith('checkout.sent.'));
Object? _key(TestApp app, int at) =>
    app.server.to(ordersPath)[at].headers['Idempotency-Key'];

void main() {
  testWidgets('placed after its account signed out, the cart still empties', (
    tester,
  ) async {
    final app = await _open(tester, orders: [_placed]);
    // Only the order's answer waits, not the sign-out's.
    final answer = app.server.gate = Completer();
    await tester.tap(checkoutNext);
    await settle(tester);
    app.server.gate = null;
    app.container.read(routerProvider).go('/');
    await settle(tester);
    unawaited(app.container.read(customerAuth.session.notifier).signOut());
    await settle(tester);
    expect(app.container.read(placeOrderProvider), isA<PlaceIdle>());
    expect(_cart(app), isNotNull);
    answer.complete();
    await tester.pumpAndSettle();
    expect(app.server.to(ordersPath), hasLength(1));
    expect(_cart(app), isNull);
    expect(_kept(app), isEmpty);
    await app.done(tester);
  });

  testWidgets('a cart the phone cannot empty keeps the key', (tester) async {
    final device = _FullPhone();
    final app = await _open(tester, orders: [_placed], device: device);
    device.full = true;
    await confirmOrder(tester);
    expect(_kept(app), hasLength(1));
    await app.done(tester);
  });

  testWidgets('a cart changed between the press and the sending does not go', (
    tester,
  ) async {
    final position = FakePositionSource();
    final app = await _open(tester, orders: [_placed], position: position);
    position.gate = Completer();
    await tester.tap(checkoutNext);
    await settle(tester);
    await app.container
        .read(cartProvider.notifier)
        .add(shamId, 'مطعم الشام', cartLine(item: fulId, name: 'فول'));
    await settle(tester);
    position.gate!.complete();
    position.gate = null;
    await tester.pumpAndSettle();
    expect(app.server.to(ordersPath), isEmpty);
    expect(app.container.read(placeOrderProvider), isA<PlaceIdle>());
    expect(find.text('تغيّر شيء في طلبك'), findsOneWidget);
    // What is shown now can be confirmed.
    await confirmOrder(tester);
    expect(app.server.to(ordersPath), hasLength(1));
    await app.done(tester);
  });

  testWidgets('a kept order whose pictures are of another version goes again', (
    tester,
  ) async {
    final device = MemoryDeviceStore();
    final first = await _open(tester, orders: [_none], device: device);
    await confirmOrder(tester);
    final key = _key(first, 0);
    final kept = _kept(first).single;
    await first.done(tester);
    final json = jsonDecode(device.values[kept]!) as Map<String, Object?>;
    device.values[kept] = jsonEncode({...json, 'quote': 'of another version'});

    final app = await _open(tester, orders: [_placed], device: device);
    // The first press finds it, and asks.
    await confirmOrder(tester);
    expect(app.server.to(ordersPath), isEmpty);
    expect(app.container.read(placeOrderProvider), isA<PlaceLost>());
    await confirmOrder(tester);
    expect(_key(app, 0), key);
    expect(app.server.to(ordersPath), hasLength(1));
    await app.done(tester);
  });

  testWidgets('a refused field is marked at once, with what is asked of it', (
    tester,
  ) async {
    final app = await _open(
      tester,
      saved: false,
      orders: [
        const FakeAnswer(400, {
          'errors': [
            {
              'path': ['unsavedAddress', 'landmark'],
            },
          ],
        }),
      ],
    );
    await fillAddress(tester);
    await confirmOrder(tester);
    expect(find.text('اكتب علامة قريبة يعرفها الكابتن'), findsOneWidget);
    expect(find.textContaining('على الأكثر'), findsNothing);
    await app.done(tester);
  });

  testWidgets('what an account wrote leaves with it', (tester) async {
    final app = await _open(tester, orders: [_none], saved: false);
    await fillAddress(tester);
    expect(app.container.read(checkoutFormProvider).street, isNotEmpty);
    unawaited(app.container.read(customerAuth.session.notifier).signOut());
    await tester.pumpAndSettle();
    expect(app.container.read(checkoutFormProvider).street, isEmpty);
    // The page is still there, and shows none of it either.
    expect(find.byKey(const Key('address-street')), findsOneWidget);
    expect(find.text('شارع القلعة، بناء 4'), findsNothing);
    await app.done(tester);
  });

  testWidgets('a phone that cannot ask for notifications still sends', (
    tester,
  ) async {
    final app = await _open(
      tester,
      orders: [_placed],
      permission: _BrokenPermission(),
    );
    app.device.values.remove('notifications_asked');
    await confirmOrder(tester);
    expect(app.server.to(ordersPath), hasLength(1));
    await app.done(tester);
  });

  testWidgets('its day is counted on the server’s clock', (tester) async {
    final app = await _open(tester, orders: [_none, _placed]);
    await confirmOrder(tester);
    // As when the phone's clock was set back by a day since.
    app.container.read(serverClockProvider).offset = const Duration(hours: 24);
    await confirmOrder(tester);
    expect(app.server.to(ordersPath), hasLength(1));
    expect(_cart(app), isNull);
    await app.done(tester);
  });

  testWidgets('a phone whose clock is days wrong keeps its order', (
    tester,
  ) async {
    final device = MemoryDeviceStore();
    final first = await _open(tester, orders: [_none], device: device);
    first.container.read(serverClockProvider).offset = const Duration(days: 3);
    await confirmOrder(tester);
    final key = _key(first, 0);
    await first.done(tester);

    // Opened again, before the server's first answer says what time it is.
    final app = await _open(tester, orders: [_placed], device: device);
    expect(app.container.read(serverClockProvider).offset, Duration.zero);
    expect(app.container.read(placeOrderProvider), isA<PlaceLost>());
    await confirmOrder(tester);
    expect(_key(app, 0), key);
    await app.done(tester);
  });
}

class _FullPhone extends MemoryDeviceStore {
  bool full = false;

  @override
  Future<void> write(String key, String value) async {
    if (full && !key.startsWith('checkout.sent.')) throw StateError('full');
    await super.write(key, value);
  }

  @override
  Future<void> delete(String key) async {
    if (full && !key.startsWith('checkout.sent.')) throw StateError('full');
    await super.delete(key);
  }
}

class _BrokenPermission extends FakeNotificationPermission {
  @override
  Future<bool> granted() async => throw StateError('no plugin');
}
