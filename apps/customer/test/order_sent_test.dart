// A sent order (D.22d, CU §10.7 item 10, §11.1): the receipt goes up out of
// checkout's button into the fox's hand, at the head of the order's own screen,
// which has that head for as long as the restaurant has not answered.
import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:customer/src/checkout/checkout_screen.dart';
import 'package:customer/src/fox/order_fox.dart';
import 'package:customer/src/location/position.dart';
import 'package:customer/src/orders/order_screen.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

final _lines = [cartLine(quantity: 3)];
const _orderPath = '/v1/customer/orders/$runningId';
const _sent = 'أرسلنا طلبك إلى مطعم الشام';

Finder _key(String key) => find.byKey(Key(key));
final _head = _key('order-sent');
final _paper = _key('paper-flight');
final _foot = _key('checkout-foot');
final _screen = find.byType(OrderScreen);

String _path(TestApp app) => app.container.read(routerProvider).state.uri.path;

Map<String, Object?> _accepted() => orderJson(
  status: 'accepted',
  version: 2,
  promisedAt: '2026-11-07T12:45:00.000Z',
);

/// Checkout, opened from the cart, which was opened from the restaurant or from
/// the home.
Future<TestApp> _checkout(
  WidgetTester tester, {
  bool still = false,
  bool fromHome = false,
  FakeAnswer? order,
}) async {
  final app = await itemApp(
    tester,
    open: null,
    still: still,
    signedIn: true,
    overrides: [positionSourceProvider.overrideWithValue(FakePositionSource())],
    before: (app) {
      app.addresses([savedAddress(homeAddressId)]);
      app.server
        ..on(quotePath, [FakeAnswer(200, quoteFor(_lines))])
        ..on(ordersPath, [
          FakeAnswer(200, {'order': orderJson()}),
        ])
        ..on(_orderPath, [
          order ?? FakeAnswer(200, {'order': orderJson()}),
        ])
        ..on('/v1/customer/orders/active', [
          const FakeAnswer(200, {'orders': <Object>[]}),
        ]);
    },
    cart: (app) => fillCart(app, lines: _lines),
  );
  if (fromHome) {
    app.container.read(routerProvider).pop();
    await tester.pumpAndSettle();
  }
  await tester.tap(_key('open-cart').hitTestable());
  await tester.pumpAndSettle();
  await tester.tap(cartNext);
  await tester.pumpAndSettle();
  return app;
}

/// Frames until the order's screen is there.
Future<void> _untilSent(WidgetTester tester) async {
  for (var i = 0; i < 60 && _screen.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 1));
  }
  expect(_screen, findsOneWidget);
}

/// The fox's loop never rests.
Future<void> _rest(WidgetTester tester, [int ms = 2000]) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Rect _frame(WidgetTester tester) => tester
    .widget<ClipRRect>(
      find.ancestor(of: _screen, matching: find.byType(ClipRRect)).first,
    )
    .clipper!
    .getClip(homePhone)
    .outerRect;

void main() {
  testWidgets('the receipt goes from the button into the fox’s hand', (
    tester,
  ) async {
    final app = await _checkout(tester);
    final foot = tester.getRect(_foot);
    await tester.tap(checkoutNext);
    await _untilSent(tester);
    expect(_path(app), '/orders/$runningId');
    expect(_frame(tester).top, closeTo(foot.top, 6));
    // Checkout is still seen round it.
    expect(find.byType(CheckoutScreen), findsOneWidget);
    final papers = <Offset>[];
    for (final ms in [0, 315, 315]) {
      await tester.pump(Duration(milliseconds: ms));
      papers.add(tester.getCenter(_paper));
    }
    expect(foot.inflate(30).contains(papers[0]), isTrue);
    expect(papers[1].dy, lessThan(papers[0].dy));
    expect(papers[2].dy, lessThan(papers[1].dy));
    await _rest(tester);
    expect(_paper, findsNothing);
    expect(find.byType(CheckoutScreen), findsNothing);
    final fox = tester.getRect(find.byType(OrderFox));
    expect(
      papers[2].dy,
      greaterThan(fox.top),
      reason: 'it lands in the hand of ${fox.toString()}',
    );
    expect(tester.widget<OrderFox>(find.byType(OrderFox)).carries, isTrue);
    expect(_head, findsOneWidget);
    expect(find.text(_sent), findsOneWidget);
    expect(find.textContaining('بانتظار تأكيد المطعم'), findsOneWidget);
    expect(find.textContaining('30–40'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('the head is there before the order is read', (tester) async {
    final app = await _checkout(tester);
    final gate = Completer<void>();
    await tester.tap(checkoutNext);
    for (var i = 0; i < 60 && _screen.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 1));
      if (app.server.to(ordersPath.split(' ').last).isNotEmpty) {
        app.server.gate = gate;
      }
    }
    await _rest(tester, 1200);
    expect(_head, findsOneWidget);
    expect(find.text(_sent), findsOneWidget);
    expect(_key('order-cancel'), findsNothing);
    gate.complete();
    app.server.gate = null;
    await _rest(tester, 500);
    expect(find.text(_sent), findsOneWidget);
    await tester.scrollUntilVisible(
      _key('order-cancel'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await app.done(tester);
  });

  testWidgets('one that cannot be read keeps the head, and asks again', (
    tester,
  ) async {
    final app = await _checkout(tester, order: const FakeAnswer(500));
    await tester.tap(checkoutNext);
    await _untilSent(tester);
    await _rest(tester);
    expect(find.text(_sent), findsOneWidget);
    app.server.on(_orderPath, [
      FakeAnswer(200, {'order': orderJson()}),
    ]);
    await tester.tap(find.text('إعادة المحاولة'));
    await _rest(tester, 500);
    expect(find.text('إعادة المحاولة'), findsNothing);
    expect(find.text('#10423'), findsOneWidget);
    await app.done(tester);
  });

  for (final fromHome in [false, true]) {
    testWidgets('one back from it goes to '
        '${fromHome ? 'the home' : 'the restaurant'}', (tester) async {
      final app = await _checkout(tester, fromHome: fromHome);
      await tester.tap(checkoutNext);
      await _untilSent(tester);
      await _rest(tester);
      await tester.tap(_key('page-back'));
      await _rest(tester);
      expect(_path(app), fromHome ? '/' : '/restaurants/$shamId');
      expect(find.byType(CheckoutScreen), findsNothing);
      await app.done(tester);
    });
  }

  testWidgets('a back while the receipt is on its way', (tester) async {
    final app = await _checkout(tester);
    await tester.tap(checkoutNext);
    await _untilSent(tester);
    await tester.pump(const Duration(milliseconds: 300));
    app.container.read(routerProvider).pop();
    await _rest(tester);
    expect(tester.takeException(), isNull);
    expect(_path(app), '/restaurants/$shamId');
    expect(_screen, findsNothing);
    expect(find.byType(CheckoutScreen), findsNothing);
    await app.done(tester);
  });

  testWidgets('the answer that comes while the page is left opens the order, '
      'without the flight', (tester) async {
    final app = await _checkout(tester);
    final gate = app.server.gate = Completer<void>();
    await tester.tap(checkoutNext);
    await tester.pump(const Duration(milliseconds: 100));
    // Checkout, then the cart: the restaurant is in front.
    for (var i = 0; i < 2; i++) {
      app.container.read(routerProvider).pop();
      await _rest(tester, 1000);
    }
    expect(_path(app), '/restaurants/$shamId');
    gate.complete();
    app.server.gate = null;
    await _untilSent(tester);
    expect(_paper, findsNothing);
    await _rest(tester);
    expect(_path(app), '/orders/$runningId');
    expect(_head, findsOneWidget);
    await app.done(tester);
  });

  testWidgets('left for the cart, one back is never to the cart', (
    tester,
  ) async {
    final app = await _checkout(tester);
    final gate = app.server.gate = Completer<void>();
    await tester.tap(checkoutNext);
    await tester.pump(const Duration(milliseconds: 100));
    app.container.read(routerProvider).pop();
    await _rest(tester, 1000);
    expect(_path(app), '/cart');
    gate.complete();
    app.server.gate = null;
    await _untilSent(tester);
    await _rest(tester);
    app.container.read(routerProvider).pop();
    await _rest(tester);
    expect(_path(app), '/restaurants/$shamId');
    await app.done(tester);
  });

  testWidgets('a restaurant that accepts while the receipt is on its way: it '
      'lands first', (tester) async {
    final app = await _checkout(
      tester,
      order: FakeAnswer(200, {'order': _accepted()}),
    );
    await tester.tap(checkoutNext);
    await _untilSent(tester);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(_head, findsOneWidget, reason: 'at ${i * 20} ms');
    }
    await _rest(tester);
    expect(_head, findsNothing);
    expect(find.text('المطعم يحضّر طلبك'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('with reduced motion it is there at once', (tester) async {
    final app = await _checkout(tester, still: true);
    await tester.tap(checkoutNext);
    await _untilSent(tester);
    expect(_paper, findsNothing);
    expect(
      find.ancestor(of: _screen, matching: find.byType(ClipRRect)),
      findsNothing,
    );
    expect(find.text(_sent), findsOneWidget);
    expect(tester.widget<OrderFox>(find.byType(OrderFox)).carries, isTrue);
    await tester.pumpAndSettle();
    await app.done(tester);
  });

  group('opened any other way', () {
    Future<TestApp> open(
      WidgetTester tester,
      List<FakeAnswer> answers, {
      bool pushed = false,
    }) async {
      final app = TestApp(signedIn: true);
      app.server
        ..on(_orderPath, answers)
        ..on('/v1/customer/orders/active', [
          const FakeAnswer(200, {'orders': <Object>[]}),
        ]);
      await app.pump(tester);
      final router = app.container.read(routerProvider);
      pushed
          ? unawaited(router.push('/orders/$runningId'))
          : router.go('/orders/$runningId');
      await _rest(tester, 300);
      return app;
    }

    for (final pushed in [true, false]) {
      testWidgets('${pushed ? 'from the app' : 'from a push'}: the head at '
          'once, with everything the screen does', (tester) async {
        final app = await open(tester, [
          FakeAnswer(200, {'order': orderJson()}),
        ], pushed: pushed);
        expect(_paper, findsNothing);
        expect(_head, findsOneWidget);
        expect(find.text(_sent), findsOneWidget);
        // Said once, by the head.
        expect(_key('order-status'), findsNothing);
        expect(_key('step-confirm'), findsNothing);
        expect(find.text('#10423'), findsOneWidget);
        for (final key in [
          'order-help',
          'order-address',
          'order-items-value',
          'order-delivery-fee',
          'order-pay-in',
          'order-cancel',
        ]) {
          await tester.scrollUntilVisible(
            _key(key),
            200,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await app.done(tester);
      });
    }

    testWidgets('the restaurant accepts: today’s head', (tester) async {
      final app = await open(tester, [
        FakeAnswer(200, {'order': orderJson()}),
        FakeAnswer(200, {'order': _accepted()}),
      ]);
      expect(_head, findsOneWidget);
      app.transport
        ..send('order:$runningId', const RealtimeUp(recovered: true))
        ..send(
          'order:$runningId',
          const RealtimePublication({'orderId': runningId, 'version': 2}),
        );
      await _rest(tester);
      expect(_head, findsNothing);
      expect(_key('order-status'), findsOneWidget);
      expect(_key('step-preparing'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('a free re-delivery says so under it', (tester) async {
      final app = await open(tester, [
        FakeAnswer(200, {
          'order': orderJson(
            redeliveryOf: {'orderId': otherRunningId, 'number': '10400'},
          ),
        }),
      ]);
      expect(_head, findsOneWidget);
      await tester.scrollUntilVisible(
        _key('redelivery-of'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await app.done(tester);
    });
  });
}
