import 'package:customer/src/cart/cart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

/// The page of «مطعم الشام», closed, with the cart of [restaurant], scrolled
/// until its own message is away.
Future<TestApp> _closed(
  WidgetTester tester, {
  required String restaurantId,
  required String restaurant,
}) async {
  final app = await itemApp(
    tester,
    open: null,
    page: shamPage(
      items: [
        for (var i = 0; i < 12; i++) menuItem(orderId(700 + i), 'صنف $i', 1000),
      ],
      more: const {
        'state': {
          'state': 'closed',
          'busyMode': false,
          'until': null,
          'opensAt': null,
          'message': null,
        },
      },
    ),
    cart: (app) => fillCart(
      app,
      restaurantId: restaurantId,
      restaurant: restaurant,
      lines: [
        CartLine(
          itemId: orderId(990),
          name: 'صنف',
          optionIds: const [],
          optionNames: const [],
          quantity: 1,
          note: null,
          unitPrice: '8000',
          currency: 'TRY',
        ),
      ],
    ),
  );
  await tester.drag(
    find.byKey(const Key('restaurant-page')),
    const Offset(0, -600),
  );
  await tester.pumpAndSettle();
  return app;
}

final _block = find.byKey(const Key('dock-block'));

Finder _said(String text) =>
    find.descendant(of: _block, matching: find.text(text));

void main() {
  // CU §9.2, U41.
  testWidgets('over another restaurant\'s cart the reason names the page\'s', (
    tester,
  ) async {
    final app = await _closed(
      tester,
      restaurantId: nourId,
      restaurant: 'مطعم النور',
    );
    expect(_said('مطعم الشام: مغلق'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('over its own cart the reason stands alone', (tester) async {
    final app = await _closed(
      tester,
      restaurantId: shamId,
      restaurant: 'مطعم الشام',
    );
    expect(_said('مغلق'), findsOneWidget);
    await app.done(tester);
  });
}
