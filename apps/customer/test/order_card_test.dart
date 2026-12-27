import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/auth.dart';
import 'package:customer/src/fox/order_fox.dart';
import 'package:customer/src/home/order_card.dart';
import 'package:customer/src/orders/order_live.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

const _promised = '2026-11-07T12:45:00.000Z';
const _captain = {
  'firstName': 'سامر',
  'vehicle': 'motorbike',
  'atRestaurant': false,
  'canCall': false,
};
const _card = Key('order-card-$runningId');
const _otherCard = Key('order-card-$otherRunningId');

Finder _in(Key card, String text) =>
    find.descendant(of: find.byKey(card), matching: find.textContaining(text));

String _label(WidgetTester tester, Key card) =>
    tester.widget<FoxPress>(find.byKey(card)).label;

OrderStage _fox(WidgetTester tester) => tester
    .widget<OrderFox>(
      find.descendant(of: find.byKey(_card), matching: find.byType(OrderFox)),
    )
    .stage;

/// The order's channel says that it changed.
void _event(TestApp app, {String id = runningId, required int version}) =>
    app.transport.send(
      'order:$id',
      RealtimePublication({
        'type': 'order.updated',
        'orderId': id,
        'version': version,
      }),
    );

int _listeners(TestApp app, [String id = runningId]) =>
    app.transport.channels['order:$id']?.length ?? 0;

int _reads(TestApp app) =>
    app.server.to('/v1/customer/orders/$runningId').length;

Future<void> _goAway(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pump();
}

Future<void> _comeBack(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await settle(tester);
}

// CU-16 on the home (CU §6.1, §11.1, §11.2, §8.4): the card of a running order.
void main() {
  for (final (status, title, step, stage, label, value) in const [
    (
      'placed',
      'بانتظار تأكيد المطعم',
      1,
      OrderStage.waiting,
      'يصل خلال',
      '30–40',
    ),
    (
      'accepted',
      'المطعم يحضّر طلبك',
      2,
      OrderStage.cooking,
      'يصل حوالي',
      '3:45',
    ),
    ('ready', 'طلبك جاهز', 2, OrderStage.ready, 'يصل حوالي', '3:45'),
    ('pickedUp', 'في الطريق إليك', 3, OrderStage.riding, 'يصل حوالي', '3:45'),
    ('arrived', 'الكابتن عند الباب', 4, OrderStage.atDoor, 'جهّز نقداً', '140'),
  ]) {
    testWidgets('«$title» has its step, its fox and its time', (tester) async {
      final app = await homeApp(
        tester,
        orders: [
          orderJson(
            status: status,
            promisedAt: status == 'placed' ? null : _promised,
            captain: const {'pickedUp', 'arrived'}.contains(status)
                ? _captain
                : null,
          ),
        ],
      );
      expect(_in(_card, title), findsOneWidget);
      expect(_in(_card, 'طلبك من مطعم الشام'), findsOneWidget);
      expect(_in(_card, label), findsOneWidget);
      expect(_in(_card, value), findsOneWidget);
      expect(_label(tester, _card), contains('المرحلة $step من 5'));
      expect(_fox(tester), stage);
      // What to pay stands once: at the door it is the large one.
      expect(
        _in(_card, 'المبلغ نقداً'),
        status == 'arrived' ? findsNothing : findsOneWidget,
      );
      await app.done(tester);
    });
  }

  testWidgets('an event moves it, and a poll does while the socket is down', (
    tester,
  ) async {
    final app = await homeApp(tester, orders: [orderJson()]);
    app.transport.send('order:$runningId', const RealtimeUp(recovered: true));
    answers(app, orderJson(status: 'accepted', version: 2));
    _event(app, version: 2);
    await settle(tester);
    expect(_in(_card, 'المطعم يحضّر طلبك'), findsOneWidget);

    app.transport.send('order:$runningId', const RealtimeDown());
    answers(app, orderJson(status: 'pickedUp', version: 3, captain: _captain));
    await tester.pump(const Duration(seconds: 31));
    await settle(tester);
    expect(_in(_card, 'في الطريق إليك'), findsOneWidget);
    expect(_fox(tester), OrderStage.riding);
    await app.done(tester);
  });

  testWidgets('an answer older than what is shown changes nothing', (
    tester,
  ) async {
    final app = await homeApp(
      tester,
      orders: [orderJson(status: 'accepted', version: 4)],
      before: (app) => answers(app, orderJson(status: 'pickedUp', version: 5)),
    );
    expect(_in(_card, 'في الطريق إليك'), findsOneWidget);
    // The list again, from before.
    app.container.invalidate(activeOrdersProvider);
    await settle(tester);
    expect(_in(_card, 'في الطريق إليك'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a new time, a new amount and the door change it in its place', (
    tester,
  ) async {
    final app = await homeApp(
      tester,
      orders: [orderJson(status: 'accepted', promisedAt: _promised)],
    );
    final place = tester.getRect(find.byKey(_card));
    final under = tester.getTopLeft(find.text('مطعم الشام').last);
    Future<void> becomes(Map<String, Object?> order) async {
      answers(app, order);
      _event(app, version: order['version']! as int);
      await settle(tester);
      expect(tester.getRect(find.byKey(_card)), place);
      expect(tester.getTopLeft(find.text('مطعم الشام').last), under);
    }

    await becomes(
      orderJson(
        status: 'accepted',
        version: 2,
        promisedAt: '2026-11-07T13:05:00.000Z',
      ),
    );
    expect(_in(_card, '4:05'), findsOneWidget);
    expect(_in(_card, '3:45'), findsNothing);

    // CU §11.6: operations set another amount to collect.
    Map<String, Object?> outcome(String amount) => {
      'at': '2026-11-07T12:40:00.000Z',
      'outcome': 'free',
      'status': 'delivered',
      'text': null,
      'awaitingCollection': true,
      'amountToCollect': {'amount': amount, 'currency': 'TRY'},
    };
    await becomes(
      orderJson(
        status: 'pickedUp',
        version: 3,
        captain: _captain,
        outcome: outcome('9000'),
      ),
    );
    expect(_in(_card, '90 ₺'), findsOneWidget);
    expect(_in(_card, '140'), findsNothing);

    await becomes(
      orderJson(
        status: 'arrived',
        version: 4,
        captain: _captain,
        outcome: outcome('0'),
      ),
    );
    expect(_in(_card, 'لن تدفع شيئاً'), findsOneWidget);
    expect(_in(_card, 'نقداً'), findsNothing);
    await app.done(tester);
  });

  testWidgets('a free re-delivery says so and asks for no money', (
    tester,
  ) async {
    final app = await homeApp(
      tester,
      orders: [
        orderJson(
          status: 'accepted',
          total: '0',
          redeliveryOf: {'orderId': orderId(1), 'number': '10400'},
        ),
      ],
    );
    expect(_in(_card, '10400'), findsOneWidget);
    expect(_in(_card, 'المبلغ نقداً'), findsNothing);
    expect(_label(tester, _card), isNot(contains('المبلغ')));
    await app.done(tester);
  });

  for (final (name, status) in const [
    ('delivered', 'delivered'),
    ('rejected', 'rejected'),
    ('cancelled', 'cancelled'),
    ('failed', 'failed'),
  ]) {
    testWidgets('$name takes the card away', (tester) async {
      final app = await homeApp(tester, orders: [orderJson(status: 'placed')]);
      expect(find.byKey(_card), findsOneWidget);
      app.server.on('/v1/customer/orders/active', []);
      answers(app, orderJson(status: status, version: 2));
      _event(app, version: 2);
      await settle(tester);
      expect(find.byKey(_card), findsNothing);
      expect(find.byKey(const Key('active-order')), findsNothing);
      expect(_listeners(app), 0);
      await app.done(tester);
    });
  }

  testWidgets('two stand side by side, the newest first, until one ends', (
    tester,
  ) async {
    final app = await homeApp(
      tester,
      orders: [
        orderJson(),
        orderJson(
          id: otherRunningId,
          restaurantId: nourId,
          restaurant: 'مطعم النور',
          placedAt: '2026-11-07T12:10:00.000Z',
          status: 'accepted',
        ),
      ],
    );
    final newest = tester.getRect(find.byKey(_otherCard));
    expect(newest.right, 390 - 16);
    expect(tester.getRect(find.byKey(_card)).right, lessThan(newest.left));
    answers(
      app,
      orderJson(id: otherRunningId, status: 'delivered', version: 2),
    );
    _event(app, id: otherRunningId, version: 2);
    await settle(tester);
    expect(find.byKey(_otherCard), findsNothing);
    expect(tester.getSize(find.byKey(_card)).width, 390 - 2 * 16);
    await app.done(tester);
  });

  testWidgets('it opens the order, and is read again on the way back', (
    tester,
  ) async {
    final app = await homeApp(tester, orders: [orderJson()]);
    await tester.tap(find.byKey(_card));
    await settle(tester);
    expect(
      app.container.read(routerProvider).state.uri.path,
      '/orders/$runningId',
    );
    // The order's own screen follows it now; the home does not.
    expect(find.byKey(const Key('order-status')), findsOneWidget);

    runs(app, []);
    app.container.read(routerProvider).pop();
    await settle(tester);
    expect(find.byKey(_card), findsNothing);
    expect(_listeners(app), 0);
    await app.done(tester);
  });

  testWidgets('one placed after the app began under another screen is there', (
    tester,
  ) async {
    // As a tapped notification opens it.
    final app = await homeApp(
      tester,
      before: (app) => WidgetsBinding.instance.addPostFrameCallback(
        (_) => app.container.read(routerProvider).go('/restaurants/$shamId'),
      ),
    );
    expect(find.byKey(const Key('home-page')).hitTestable(), findsNothing);
    runs(app, [orderJson()]);
    app.container.read(routerProvider).go('/orders/$runningId');
    await settle(tester);
    app.container.read(routerProvider).pop();
    await settle(tester);
    expect(find.byKey(_card), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('what its own screen learned holds on the way back', (
    tester,
  ) async {
    final app = await homeApp(tester, orders: [orderJson()]);
    await tester.tap(find.byKey(_card));
    await settle(tester);
    answers(app, orderJson(status: 'delivered', version: 2));
    _event(app, version: 2);
    await settle(tester);
    app.server.on('/v1/customer/orders/active', [const FakeAnswer.none()]);
    app.container.read(routerProvider).pop();
    await settle(tester);
    expect(find.byKey(_card), findsNothing);
    await app.done(tester);
  });

  testWidgets('signing out takes the orders away', (tester) async {
    final app = await homeApp(tester, orders: [orderJson()]);
    unawaited(app.container.read(customerAuth.session.notifier).signOut());
    await settle(tester);
    expect(find.byKey(_card), findsNothing);
    expect(app.container.read(runningOrdersProvider), isEmpty);
    expect(_listeners(app), 0);
    await app.done(tester);
  });

  group('it lets go (CU §4.3)', () {
    testWidgets('under another screen and on another tab', (tester) async {
      final app = await homeApp(tester, orders: [orderJson()]);
      expect(_listeners(app), 1);

      app.container.read(routerProvider).push<void>('/cart');
      await settle(tester);
      expect(_listeners(app), 0);
      var reads = _reads(app);
      await tester.pump(const Duration(minutes: 2));
      expect(_reads(app), reads);
      answers(app, orderJson(status: 'accepted', version: 2));
      app.container.read(routerProvider).pop();
      await settle(tester);
      expect(_listeners(app), 1);
      expect(_in(_card, 'المطعم يحضّر طلبك'), findsOneWidget);

      await tester.tap(find.byKey(const Key('open-account')));
      await settle(tester);
      expect(_listeners(app), 0);
      reads = _reads(app);
      await tester.pump(const Duration(minutes: 2));
      expect(_reads(app), reads);
      await tester.tap(find.byKey(const Key('open-home')));
      await settle(tester);
      expect(_listeners(app), 1);
      await app.done(tester);
    });

    testWidgets('in the background', (tester) async {
      final app = await homeApp(tester, orders: [orderJson()]);
      await _goAway(tester);
      expect(_listeners(app), 0);
      final reads = _reads(app);
      final lists = app.server.to('/v1/customer/orders/active').length;
      await tester.pump(const Duration(minutes: 2));
      expect(_reads(app), reads);

      runs(app, [
        orderJson(status: 'accepted', version: 2),
        orderJson(id: otherRunningId, placedAt: '2026-11-07T12:10:00.000Z'),
      ]);
      await _comeBack(tester);
      expect(app.server.to('/v1/customer/orders/active').length, lists + 1);
      expect(_listeners(app), 1);
      expect(_listeners(app, otherRunningId), 1);
      expect(find.byKey(_otherCard), findsOneWidget);
      await app.done(tester);
    });
  });

  testWidgets(
    'an order placed under the scrolled page moves nothing in sight',
    (tester) async {
      final app = await homeApp(tester);
      await scrollHome(tester, 500);
      final seen = find.text('مطعم 6');
      final place = tester.getTopLeft(seen);
      runs(app, [orderJson()]);
      app.container.invalidate(activeOrdersProvider);
      await tester.pump();
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.getTopLeft(seen), place);
      }
      await settle(tester);
      expect(find.byKey(const Key('active-order')), findsOneWidget);
      // Its card is there, over what is in sight.
      await scrollHome(tester, -1200);
      expect(find.byKey(_card), findsOneWidget);
      await app.done(tester);
    },
  );

  testWidgets('with reduced motion nothing moves', (tester) async {
    final app = await homeApp(
      tester,
      still: true,
      orders: [orderJson(status: 'pickedUp', captain: _captain)],
    );
    expect(tester.hasRunningAnimations, isFalse);
    await app.done(tester);
  });

  testWidgets('a guest has none, and nothing is asked', (tester) async {
    final app = await homeApp(tester, signedIn: false, orders: [orderJson()]);
    expect(find.byType(OrderCard), findsNothing);
    expect(app.server.to('/v1/customer/orders/active'), isEmpty);
    await app.done(tester);
  });
}
