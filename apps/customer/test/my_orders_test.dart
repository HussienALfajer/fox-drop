import 'package:core_auth/testing.dart';
import 'package:customer/src/router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'support.dart';

// CU §12.3 (slice 2.28b): «طلباتي», active first, then past, in pages.
void main() {
  Future<TestApp> open(WidgetTester tester, List<FakeAnswer> pages) async {
    final app = TestApp(signedIn: true);
    app.completedProfile();
    app.server.on('/v1/customer/orders', pages);
    app.server.on('/v1/customer/orders/active', [
      const FakeAnswer(200, {'orders': <Object>[]}),
    ]);
    await app.pump(tester);
    await tester.tap(find.byKey(const Key('open-my-orders')));
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('lists the active orders first, then the past ones, by page', (
    tester,
  ) async {
    final app = await open(tester, [
      FakeAnswer(200, {
        'orders': [
          pastOrder(1, status: 'accepted', active: true),
          pastOrder(2),
          pastOrder(3, status: 'cancelled'),
        ],
        'next': 'cursor-1',
      }),
      // The active order ended since the first page: it comes again.
      FakeAnswer(200, {
        'orders': [
          pastOrder(1, status: 'delivered'),
          pastOrder(4, status: 'rejected'),
        ],
        'next': null,
      }),
    ]);
    expect(find.text('الطلبات الجارية'), findsOneWidget);
    expect(find.text('الطلبات السابقة'), findsOneWidget);
    final tiles = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((tile) => tile.key)
        .whereType<ValueKey<String>>()
        .map((key) => key.value)
        .toList();
    expect(tiles, [
      'my-order-${orderId(1)}',
      'my-order-${orderId(2)}',
      'my-order-${orderId(3)}',
    ]);
    expect(
      find.textContaining('#10401 · 07/11/2026 · المطعم يحضّر طلبك'),
      findsOneWidget,
    );
    expect(find.textContaining('أُلغي الطلب'), findsOneWidget);
    expect(find.text('140 ₺'), findsNWidgets(3));

    await tester.tap(find.byKey(const Key('orders-more')));
    await tester.pumpAndSettle();
    expect(
      app.server.to('/v1/customer/orders').last.uri.queryParameters['cursor'],
      'cursor-1',
    );
    expect(find.byKey(Key('my-order-${orderId(4)}')), findsOneWidget);
    expect(find.byKey(Key('my-order-${orderId(1)}')), findsOneWidget);
    expect(find.textContaining('لم يقبل المطعم الطلب'), findsOneWidget);
    expect(find.byKey(const Key('orders-more')), findsNothing);

    app.server.on('/v1/customer/orders/${orderId(2)}', [const FakeAnswer(500)]);
    await tester.tap(find.byKey(Key('my-order-${orderId(2)}')));
    await tester.pumpAndSettle();
    expect(
      app.container.read(routerProvider).state.uri.path,
      '/orders/${orderId(2)}',
    );
    await app.done(tester);
  });

  testWidgets('says so when there is no order yet', (tester) async {
    final app = await open(tester, [
      const FakeAnswer(200, {'orders': <Object>[], 'next': null}),
    ]);
    expect(find.text('لم تطلب شيئاً بعد'), findsOneWidget);
    await app.done(tester);
  });
}
