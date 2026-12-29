import 'dart:convert';

import 'package:core_auth/testing.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  testWidgets('adds a line with its live price and keeps the cart', (
    tester,
  ) async {
    final app = await browsingApp(tester);
    await openSham(tester);
    await tester.tap(find.text('شاورما دجاج'));
    await tester.pumpAndSettle();
    await tester.tap(itemOption(largeId));
    await tester.tap(itemOption(cheeseId));
    await tester.tap(itemMore);
    await tester.pump();
    expect(find.text('أضف — \u2066130 ₺\u2069'), findsOneWidget);
    await tester.tap(itemAdd);
    await tester.pumpAndSettle();

    final stored = jsonDecode(app.device.values['cart']!) as Map;
    expect(stored['restaurantId'], shamId);
    expect(stored['lines'], [
      {
        'itemId': shawarmaId,
        'name': 'شاورما دجاج',
        'optionIds': [largeId, cheeseId],
        'optionNames': ['كبير', 'جبنة'],
        'quantity': 2,
        'note': null,
        'unitPrice': '6500',
        'currency': 'TRY',
      },
    ]);

    // The same choice again is the same line.
    await addShawarma(tester);
    await tester.tap(find.byKey(const Key('open-cart')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cart-line-0')), findsOneWidget);
    expect(find.byKey(const Key('cart-line-1')), findsNothing);
    expect(find.bySemanticsLabel('الكمية 4'), findsOneWidget);

    await tester.tap(cartStep(0, 'less'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('الكمية 3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cart-remove-0')));
    await tester.pumpAndSettle();
    expect(find.text('سلتك فارغة'), findsOneWidget);
    expect(app.device.values['cart'], isNull);
  });

  testWidgets('a cart holds one restaurant', (tester) async {
    final app = await browsingApp(
      tester,
      before: (app) => app.server.on('/v1/customer/restaurants/$nourId', [
        FakeAnswer(200, {...shamPage(), 'id': nourId, 'nameAr': 'مطعم النور'}),
      ]),
    );
    await openSham(tester);
    await addShawarma(tester);
    app.container.read(routerProvider).go('/restaurants/$nourId');
    await tester.pumpAndSettle();
    await addShawarma(tester);

    expect(find.text('سلتك فيها صنفان من مطعم الشام'), findsOneWidget);
    expect(
      find.text('هل تفرغها وتبدأ سلة جديدة من مطعم النور؟'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('replace-cart')));
    await tester.pumpAndSettle();
    final stored = jsonDecode(app.device.values['cart']!) as Map;
    expect(stored['restaurantId'], nourId);
  });

  testWidgets('the code stays with the cart until a new cart (CU §10.4)', (
    tester,
  ) async {
    final app = await browsingApp(tester);
    final carts = app.container.read(cartProvider.notifier);
    String? code() => app.container.read(cartProvider).value?.cart?.code;
    CartLine line(String note) => CartLine(
      itemId: shawarmaId,
      name: 'شاورما دجاج',
      optionIds: const [],
      optionNames: const [],
      quantity: 1,
      note: note,
      unitPrice: '6500',
      currency: 'TRY',
    );

    await carts.startNew(shamId, 'مطعم الشام', line('a'));
    await carts.setCode(' FOX٢٠ ');
    expect(code(), 'FOX20');
    await carts.add(shamId, 'مطعم الشام', line('b'));
    await carts.setQuantity(0, 3);
    await carts.acceptPrice(line('a').key, '7000');
    await carts.remove(1);
    expect(code(), 'FOX20');
    expect(jsonDecode(app.device.values['cart']!)['code'], 'FOX20');

    await carts.startNew(shamId, 'مطعم الشام', line('a'));
    expect(code(), isNull);
    await carts.setCode('FOX20');
    await carts.replaceWith(shamId, 'مطعم الشام', [line('a')]);
    expect(code(), isNull);
    await carts.setCode('FOX20');
    await carts.setCode('  ');
    expect(code(), isNull);
  });

  // CU §9.4 (U40): each press is one, whatever number the screen shows.
  testWidgets('changes that come together are all counted', (tester) async {
    final app = await browsingApp(tester);
    final carts = app.container.read(cartProvider.notifier);
    List<CartLine> lines() =>
        app.container.read(cartProvider).value?.cart?.lines ?? const [];
    final plain = cartLine();
    final noted = cartLine(note: 'بدون بصل');

    await Future.wait([
      for (var i = 0; i < 3; i++) carts.add(shamId, 'مطعم الشام', plain),
    ]);
    expect(lines().single.quantity, 3);
    await carts.add(shamId, 'مطعم الشام', noted);
    await Future.wait([carts.takeOne(plain.key), carts.takeOne(plain.key)]);
    expect([for (final line in lines()) line.quantity], [1, 1]);
    // By its key: the other line has another place now.
    await carts.takeOne(plain.key);
    expect(lines().single.note, 'بدون بصل');
    await carts.takeOne(plain.key);
    expect(lines().single.quantity, 1);
    await carts.takeOne(noted.key);
    expect(lines(), isEmpty);
    expect(app.device.values['cart'], isNull);
  });

  testWidgets('a cart older than 24 hours empties', (tester) async {
    final app = await browsingApp(
      tester,
      before: (app) => app.device.values['cart'] = jsonEncode({
        'restaurantId': shamId,
        'restaurantName': 'مطعم الشام',
        'lines': <Object>[],
        'changedAt': DateTime.now()
            .subtract(const Duration(hours: 25))
            .toUtc()
            .toIso8601String(),
      }),
    );
    app.container.read(routerProvider).go('/cart');
    await tester.pumpAndSettle();

    expect(find.text('انتهت صلاحية سلتك'), findsOneWidget);
    expect(app.device.values['cart'], isNull);
  });
}
