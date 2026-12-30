// Sending the order (CU §10.7, U22): one order at most. A lost answer is asked
// for again with the very command that was sent and its key, whatever became of
// the quote, the cart or the app since; only its answer settles it.
import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:customer/src/auth.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/checkout/checkout.dart';
import 'package:customer/src/checkout/place_order.dart';
import 'package:customer/src/device.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'support.dart';

const _lost = 'لم يصلنا رد، وربما وصل طلبك';
const _none = FakeAnswer.none();
final _placed = FakeAnswer(201, {'order': orderJson()});
final _lines = [cartLine(quantity: 3)];

/// Checkout with the home's saved address, so nothing is left to write.
Future<TestApp> _open(
  WidgetTester tester, {
  required List<FakeAnswer> orders,
  List<FakeAnswer>? quotes,
  List<CartLine>? lines,
  MemoryDeviceStore? device,
  DateTime Function()? clock,
  bool saved = true,
  void Function(TestApp app)? before,
}) => checkoutApp(
  tester,
  lines: lines ?? _lines,
  device: device,
  addresses: [if (saved) savedAddress(homeAddressId)],
  overrides: [if (clock != null) clockProvider.overrideWithValue(clock)],
  before: (app) {
    app.server
      ..on(ordersPath, orders)
      ..on(quotePath, quotes ?? [FakeAnswer(200, quoteFor(_lines))])
      ..on('/v1/customer/orders/$runningId', [
        FakeAnswer(200, {'order': orderJson()}),
      ])
      ..on('GET /v1/customer/orders', [
        const FakeAnswer(200, {'orders': <Object>[], 'next': null}),
      ]);
    before?.call(app);
  },
);

List<Object?> _keys(TestApp app) => [
  for (final send in app.server.to(ordersPath)) send.headers['Idempotency-Key'],
];
List<Object?> _bodies(TestApp app) => [
  for (var at = 0; at < app.server.to(ordersPath).length; at++)
    app.bodyOf(ordersPath, index: at),
];

/// Every send so far is one command.
void _expectSame(TestApp app, int times) {
  expect(_keys(app), hasLength(times));
  expect(_keys(app).toSet(), hasLength(1));
  for (final body in _bodies(app)) {
    expect(body, _bodies(app).first);
  }
}

PlaceState _state(TestApp app) => app.container.read(placeOrderProvider);
Cart? _cart(TestApp app) => app.container.read(cartProvider).value?.cart;
Iterable<String> _kept(TestApp app) =>
    app.device.values.keys.where((key) => key.startsWith('checkout.sent.'));

void main() {
  testWidgets('it is kept on the phone before it goes, and let go after', (
    tester,
  ) async {
    final app = await _open(tester, orders: [_placed]);
    app.server.gate = Completer();
    await tester.tap(checkoutNext);
    await settle(tester);
    expect(_kept(app), hasLength(1));
    app.server.gate!.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(_kept(app), isEmpty);
    expect(_cart(app), isNull);
    expect(app.container.read(checkoutFormProvider).street, isEmpty);
    expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a phone that cannot keep it does not send it', (tester) async {
    final app = await _open(tester, orders: [_placed], device: _FullPhone());
    await confirmOrder(tester);
    expect(_keys(app), isEmpty);
    expect(find.text('لم يُرسل الطلب'), findsOneWidget);
    expect(_cart(app), isNotNull);
    await app.done(tester);
  });

  testWidgets('pressed twice it goes once', (tester) async {
    final app = await _open(tester, orders: [_none]);
    app.server.gate = Completer();
    await tester.tap(checkoutNext);
    await tester.tap(checkoutNext);
    await settle(tester);
    await tester.tap(checkoutNext, warnIfMissed: false);
    app.server.gate!.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(_keys(app), hasLength(1));
    await app.done(tester);
  });

  group('no answer: the same command with its key', () {
    testWidgets('after a new quote', (tester) async {
      final app = await _open(
        tester,
        orders: [_none, _placed],
        quotes: [
          // The cart's and checkout's, and both again at the saved address.
          for (var at = 0; at < 4; at++) FakeAnswer(200, quoteFor(_lines)),
          FakeAnswer(200, quoteFor(_lines, version: 'v2', fee: 3500)),
        ],
      );
      await confirmOrder(tester);
      expect(find.text(_lost), findsOneWidget);
      await app.container.read(cartProvider.notifier).setCode('NEW');
      await tester.pumpAndSettle();
      await confirmOrder(tester);
      _expectSame(app, 2);
      expect((_bodies(app).last! as Map)['quoteVersion'], 'v1');
      expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('after leaving, and coming back', (tester) async {
      final app = await _open(tester, orders: [_none, _none, _placed]);
      await confirmOrder(tester);
      final router = app.container.read(routerProvider);
      router.pop();
      await tester.pumpAndSettle();
      unawaited(router.push('/checkout'));
      await tester.pumpAndSettle();
      expect(find.text(_lost), findsOneWidget);
      await confirmOrder(tester);
      expect(find.text(_lost), findsOneWidget);
      await confirmOrder(tester);
      _expectSame(app, 3);
      expect(_cart(app), isNull);
      await app.done(tester);
    });

    testWidgets('after the app was closed and opened', (tester) async {
      final device = MemoryDeviceStore();
      final first = await _open(
        tester,
        orders: [_none],
        device: device,
        saved: false,
        lines: _lines,
      );
      await fillAddress(tester);
      await confirmOrder(tester);
      final (key, body) = (_keys(first).single, _bodies(first).single);
      await first.done(tester);

      final app = await _open(
        tester,
        orders: [_placed],
        device: device,
        lines: const [],
        saved: false,
        quotes: [FakeAnswer(200, quoteFor(_lines, version: 'v9'))],
      );
      expect(find.text(_lost), findsOneWidget);
      // What was written for it is there again.
      expect(find.text('شارع القلعة، بناء 4'), findsOneWidget);
      await confirmOrder(tester);
      expect(_keys(app), [key]);
      expect(_bodies(app), [body]);
      expect(_kept(app), isEmpty);
      expect(_cart(app), isNull);
      await app.done(tester);
    });

    testWidgets('after the cart changed, which then stays', (tester) async {
      final app = await _open(tester, orders: [_none, _placed]);
      await confirmOrder(tester);
      await app.container
          .read(cartProvider.notifier)
          .add(shamId, 'مطعم الشام', cartLine(item: fulId, name: 'فول'));
      await tester.pumpAndSettle();
      await confirmOrder(tester);
      _expectSame(app, 2);
      expect(_cart(app)!.lines, hasLength(2));
      expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('after the cart was emptied', (tester) async {
      final app = await _open(tester, orders: [_none, _placed]);
      await confirmOrder(tester);
      await app.container.read(cartProvider.notifier).clear();
      await tester.pumpAndSettle();
      expect(find.text(_lost), findsOneWidget);
      await confirmOrder(tester);
      _expectSame(app, 2);
      await app.done(tester);
    });

    testWidgets('after the sign-in was renewed', (tester) async {
      final app = await _open(
        tester,
        orders: [_none, const FakeAnswer(401), _placed],
        before: (app) => app.server.on('/v1/customer/auth/refresh', [
          FakeAnswer(
            200,
            tokens('1', DateTime.now().add(const Duration(hours: 1))),
          ),
        ]),
      );
      await confirmOrder(tester);
      await confirmOrder(tester);
      _expectSame(app, 3);
      expect(_cart(app), isNull);
      await app.done(tester);
    });

    testWidgets('and not by another account on the phone', (tester) async {
      final device = MemoryDeviceStore();
      final first = await _open(tester, orders: [_none], device: device);
      await confirmOrder(tester);
      unawaited(first.container.read(customerAuth.session.notifier).signOut());
      await tester.pumpAndSettle();
      expect(_state(first), isNot(isA<PlaceLost>()));
      // It is still that account's.
      expect(_kept(first), hasLength(1));
      await first.done(tester);
    });
  });

  group('what does not settle it', () {
    for (final (name, answer) in [
      ('a full server', const FakeAnswer(503, {'error': 'maintenance'})),
      ('an error of the server', const FakeAnswer(500)),
      ('too many requests', const FakeAnswer(429, {'error': 'rate_limited'})),
      ('a wall on the way', const FakeAnswer(403, {'error': 'forbidden'})),
      ('a page that is not the API', const FakeAnswer(404, 'none')),
      ('a page that says it is well', const FakeAnswer(200, 'sign in here')),
      ('no answer again', _none),
    ]) {
      testWidgets(name, (tester) async {
        final app = await _open(tester, orders: [_none, answer, _placed]);
        await confirmOrder(tester);
        await confirmOrder(tester);
        expect(find.text(_lost), findsOneWidget);
        expect(_kept(app), hasLength(1));
        await confirmOrder(tester);
        _expectSame(app, 3);
        await app.done(tester);
      });
    }

    testWidgets('an error of the server the first time', (tester) async {
      final app = await _open(tester, orders: [const FakeAnswer(500), _placed]);
      await confirmOrder(tester);
      expect(find.text(_lost), findsOneWidget);
      await confirmOrder(tester);
      _expectSame(app, 2);
      await app.done(tester);
    });

    testWidgets('«طلباتي» without the order', (tester) async {
      final app = await _open(tester, orders: [_none, _placed]);
      await confirmOrder(tester);
      await tester.tap(find.byKey(const Key('checkout-second')));
      await tester.pumpAndSettle();
      expect(app.container.read(routerProvider).state.uri.path, '/orders');
      expect(_state(app), isA<PlaceLost>());
      unawaited(app.container.read(routerProvider).push('/checkout'));
      await tester.pumpAndSettle();
      expect(find.text(_lost), findsOneWidget);
      await confirmOrder(tester);
      _expectSame(app, 2);
      await app.done(tester);
    });
  });

  group('what settles it', () {
    for (final (name, answer) in [
      (
        'a changed quote',
        FakeAnswer(409, {'error': 'quote_changed', 'quote': quoteFor(_lines)}),
      ),
      (
        'a refused field',
        const FakeAnswer(400, {'message': 'x', 'errors': <Object>[]}),
      ),
      (
        'an address that is gone',
        const FakeAnswer(404, {'error': 'unknown_address'}),
      ),
    ]) {
      testWidgets(name, (tester) async {
        final app = await _open(tester, orders: [_none, answer, _placed]);
        await confirmOrder(tester);
        await confirmOrder(tester);
        expect(find.text(_lost), findsNothing);
        expect(_kept(app), isEmpty);
        expect(_state(app), isA<PlaceRefused>());
        expect(_cart(app), isNotNull);
        await app.done(tester);
      });
    }

    testWidgets('a refused command is done with: the next has a new key', (
      tester,
    ) async {
      final app = await _open(
        tester,
        orders: [
          const FakeAnswer(409, {'error': 'quote_changed'}),
          _placed,
        ],
        quotes: [
          FakeAnswer(200, quoteFor(_lines)),
          FakeAnswer(200, quoteFor(_lines, version: 'v2', fee: 3500)),
        ],
      );
      await confirmOrder(tester);
      await confirmOrder(tester);
      expect(_keys(app).toSet(), hasLength(2));
      expect((_bodies(app).last! as Map)['quoteVersion'], 'v2');
      await app.done(tester);
    });

    testWidgets('its key was used: it is placed, and «طلباتي» shows it', (
      tester,
    ) async {
      final app = await _open(
        tester,
        orders: [
          _none,
          const FakeAnswer(422, {'error': 'idempotency_key_reused'}),
        ],
      );
      await confirmOrder(tester);
      await confirmOrder(tester);
      expect(_kept(app), isEmpty);
      expect(_cart(app), isNull);
      expect(app.container.read(routerProvider).state.uri.path, '/orders');
      await app.done(tester);
    });
  });

  group('after 24 hours', () {
    testWidgets('it is let go with its cart, never sent', (tester) async {
      var now = DateTime.now();
      final app = await _open(
        tester,
        orders: [_none, _placed],
        clock: () => now,
      );
      await confirmOrder(tester);
      now = now.add(const Duration(hours: 23));
      await confirmOrder(tester);
      expect(_keys(app), hasLength(2));
      await app.done(tester);
    });

    testWidgets('a press then sends nothing', (tester) async {
      var now = DateTime.now();
      final app = await _open(
        tester,
        orders: [_none, _placed],
        clock: () => now,
      );
      await confirmOrder(tester);
      now = now.add(const Duration(hours: 24));
      await confirmOrder(tester);
      expect(_keys(app), hasLength(1));
      expect(_kept(app), isEmpty);
      expect(_state(app), isA<PlaceIdle>());
      expect(find.text('انتهت صلاحية سلتك'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('no minute is left in which its cart could go again', (
      tester,
    ) async {
      var now = DateTime.now();
      final app = await _open(
        tester,
        orders: [_none, _placed],
        clock: () => now,
      );
      await confirmOrder(tester);
      now = now.add(const Duration(hours: 23, minutes: 59, seconds: 30));
      await confirmOrder(tester);
      expect(_keys(app), hasLength(1));
      expect(_cart(app), isNull);
      await app.done(tester);
    });

    testWidgets('a cart that was changed since stays', (tester) async {
      var now = DateTime.now();
      final app = await _open(
        tester,
        orders: [_none, _placed],
        clock: () => now,
      );
      await confirmOrder(tester);
      now = now.add(const Duration(hours: 20));
      await app.container
          .read(cartProvider.notifier)
          .add(shamId, 'مطعم الشام', cartLine(item: fulId, name: 'فول'));
      now = now.add(const Duration(hours: 4));
      await tester.pumpAndSettle();
      await confirmOrder(tester);
      expect(_keys(app), hasLength(1));
      expect(_state(app), isA<PlaceIdle>());
      expect(_cart(app)!.lines, hasLength(2));
      await app.done(tester);
    });

    testWidgets('the cart that expires while checkout is open says so', (
      tester,
    ) async {
      var now = DateTime.now();
      final app = await _open(tester, orders: [_placed], clock: () => now);
      now = now.add(const Duration(hours: 25));
      await confirmOrder(tester);
      expect(_keys(app), isEmpty);
      expect(find.text('انتهت صلاحية سلتك'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('the cart that expires while it is sent does not stop it', (
      tester,
    ) async {
      var now = DateTime.now();
      final app = await _open(tester, orders: [_placed], clock: () => now);
      app.server.gate = Completer();
      await tester.tap(checkoutNext);
      await settle(tester);
      now = now.add(const Duration(hours: 25));
      await app.container.read(cartProvider.notifier).current();
      await settle(tester);
      expect(find.text('انتهت صلاحية سلتك'), findsNothing);
      app.server.gate!.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
      await app.done(tester);
    });
  });

  testWidgets('the answer that comes after the page was left opens the order', (
    tester,
  ) async {
    final app = await _open(tester, orders: [_placed]);
    app.server.gate = Completer();
    await tester.tap(checkoutNext);
    await settle(tester);
    app.container.read(routerProvider).go('/');
    await settle(tester);
    app.server.gate!.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
    expect(_cart(app), isNull);
    await app.done(tester);
  });

  testWidgets('a price alone is taken into the cart, and confirmed', (
    tester,
  ) async {
    final dearer = [cartLine(quantity: 3, unitPrice: 7000)];
    final changed = quoteFor(
      _lines,
      prices: {0: 7000},
      problems: [problem('price_changed', line: 0)],
    );
    final app = await _open(
      tester,
      orders: [
        FakeAnswer(409, {'error': 'order_blocked', 'quote': changed}),
        _placed,
      ],
      quotes: [
        for (var at = 0; at < 4; at++) FakeAnswer(200, quoteFor(_lines)),
        FakeAnswer(200, quoteFor(dearer, version: 'v2')),
      ],
    );
    await confirmOrder(tester);
    expect(_cart(app)!.lines.single.unitPrice, '7000');
    expect(find.textContaining('تغيّر المجموع من'), findsOneWidget);
    await confirmOrder(tester);
    final body = _bodies(app).last! as Map;
    expect((body['lines'] as List).single['knownUnitPrice'], '7000');
    expect(body['quoteVersion'], 'v2');
    await app.done(tester);
  });

  testWidgets('a price beside another problem waits for its own «موافق»', (
    tester,
  ) async {
    final two = [
      cartLine(quantity: 3),
      cartLine(item: fulId, name: 'فول', unitPrice: 4000),
    ];
    final changed = quoteFor(
      two,
      prices: {0: 7000, 1: null},
      problems: [
        problem('price_changed', line: 0),
        problem('item_unavailable', line: 1),
      ],
    );
    final app = await _open(
      tester,
      lines: two,
      orders: [
        FakeAnswer(409, {'error': 'order_blocked', 'quote': changed}),
      ],
      quotes: [
        for (var at = 0; at < 4; at++) FakeAnswer(200, quoteFor(two)),
        FakeAnswer(200, changed),
      ],
    );
    await confirmOrder(tester);
    expect(_cart(app)!.lines.first.unitPrice, '6500');
    expect(find.text('أمران يحتاجان إلى قرارك'), findsOneWidget);
    expect(_keys(app), hasLength(1));
    await app.done(tester);
  });

  testWidgets('a refused field is marked, and led to', (tester) async {
    final app = await _open(
      tester,
      saved: false,
      orders: [
        const FakeAnswer(400, {
          'statusCode': 400,
          'message': 'Validation failed',
          'errors': [
            {
              'path': ['unsavedAddress', 'landmark'],
              'message': 'x',
            },
          ],
        }),
      ],
    );
    await fillAddress(tester);
    await confirmOrder(tester);
    expect(find.text('لم يُرسل الطلب، لأن العنوان ناقص'), findsOneWidget);
    await confirmOrder(tester);
    expect(_keys(app), hasLength(1));
    expect((_state(app) as PlaceRefused).field, FormProblem.landmark);
    // Written anew, it can go again.
    await tester.enterText(
      find.byKey(const Key('address-landmark')),
      'مقابل البريد',
    );
    await tester.pumpAndSettle();
    expect(find.text('لم يُرسل الطلب، لأن العنوان ناقص'), findsNothing);
    await app.done(tester);
  });

  testWidgets('an address that was not saved: again, or without saving', (
    tester,
  ) async {
    final app = await _open(
      tester,
      saved: false,
      orders: [_placed],
      before: (app) => app.server.on('POST /v1/customer/addresses', [_none]),
    );
    await fillAddress(tester);
    app.container
        .read(checkoutFormProvider.notifier)
        .update((form) => form.copyWith(save: true));
    await tester.pumpAndSettle();
    await confirmOrder(tester);
    expect(find.text('تعذّر حفظ العنوان، ولم يُرسل الطلب'), findsOneWidget);
    expect(_keys(app), isEmpty);
    await confirmOrder(tester);
    final saves = app.server.to('POST /v1/customer/addresses');
    expect(saves, hasLength(2));
    expect({
      for (final save in saves) save.headers['Idempotency-Key'],
    }, hasLength(1));
    await tester.tap(find.byKey(const Key('checkout-second')));
    await tester.pumpAndSettle();
    expect(app.server.to('POST /v1/customer/addresses'), hasLength(2));
    expect((_bodies(app).single! as Map)['unsavedAddress'], isNotNull);
    await app.done(tester);
  });

  testWidgets('what is paid with is sent, and with one currency too', (
    tester,
  ) async {
    final app = await _open(tester, orders: [_none]);
    // 215 ₺ are due.
    final chip = find.byKey(const Key('pay-have-25000'));
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    await confirmOrder(tester);
    final body = _bodies(app).single! as Map;
    expect((body['payIn'], body['payWith']), ('TRY', '25000'));
    await app.done(tester);
  });
}

/// A phone without room for what it is asked to keep of an order.
class _FullPhone extends MemoryDeviceStore {
  @override
  Future<void> write(String key, String value) async {
    if (key.startsWith('checkout.sent.')) throw StateError('full');
    await super.write(key, value);
  }
}
