import 'dart:async';

import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/browsing/restaurant_screen.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/item/item_screen.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'support.dart';

/// A phone whose writes wait for [gate], or fail while it is [full].
class _Phone extends MemoryDeviceStore {
  bool full = false;
  Completer<void>? gate;

  @override
  Future<void> write(String key, String value) async {
    await gate?.future;
    if (full) throw Exception('no room');
    await super.write(key, value);
  }
}

CartLine _line(int quantity, {String? note}) => CartLine(
  itemId: shawarmaId,
  name: 'حمص',
  optionIds: const [],
  optionNames: const [],
  quantity: quantity,
  note: note,
  unitPrice: '4000',
  currency: 'TRY',
);

List<CartLine> _lines(TestApp app) =>
    app.container.read(cartProvider).value?.cart?.lines ?? const [];

// D.19b: what the review of 2026-12-28 found.
void main() {
  final hummus = shamPage(items: [menuItem(shawarmaId, 'حمص', 4000)]);
  final note = find.byKey(const Key('item-note'));

  testWidgets('a note that equals another line for a moment keeps how many', (
    tester,
  ) async {
    final app = await itemApp(
      tester,
      open: null,
      page: hummus,
      cart: (app) => fillCart(
        app,
        lines: [
          _line(15),
          _line(10, note: 'بدون ثوم'),
        ],
      ),
    );
    unawaited(app.container.read(routerProvider).push('/cart'));
    await tester.pumpAndSettle();
    final edit = find.byKey(const Key('cart-edit-1'));
    await tester.ensureVisible(edit);
    await tester.pumpAndSettle();
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await tester.enterText(note, '');
    await tester.pumpAndSettle();
    expect(tester.widget<FoxStepper>(find.byType(FoxStepper)).value, 5);
    await tester.enterText(note, 'بدون زيت');
    await tester.pumpAndSettle();
    expect(tester.widget<FoxStepper>(find.byType(FoxStepper)).value, 10);
    await tester.tap(itemAdd);
    await tester.pumpAndSettle();
    expect(
      [for (final line in _lines(app)) (line.note, line.quantity)],
      [(null, 15), ('بدون زيت', 10)],
    );
  });

  testWidgets('the price under the name follows what is chosen', (
    tester,
  ) async {
    await itemApp(
      tester,
      page: shamPage(
        items: [
          menuItem(
            shawarmaId,
            'شيش',
            14000,
            fromPrice: try_(15000),
            groups: [
              menuGroup(sizeGroupId, 'الحجم', 1, 1, [
                menuOption(normalId, 'عادي', 1000),
                menuOption(largeId, 'كبير', 16000),
              ]),
              menuGroup(extrasGroupId, 'الخبز', 1, 1, [
                menuOption(cheeseId, 'صاج', 0),
                menuOption(garlicId, 'تنور', 0),
              ]),
            ],
          ),
        ],
      ),
    );
    String tl(int amount) => '\u2066$amount ₺\u2069';
    expect(find.text('من ${tl(150)}'), findsWidgets);
    await bringIn(tester, itemOption(largeId));
    await tester.tap(itemOption(largeId));
    await tester.pumpAndSettle();
    final words = find.descendant(
      of: find.byType(ItemScreen),
      matching: find.text('من ${tl(300)}'),
    );
    expect(words, findsOneWidget);
    expect(tester.widget<FoxButton>(itemAdd).label, contains('من ${tl(300)}'));
  });

  testWidgets('what the phone could not keep is said, and added once', (
    tester,
  ) async {
    final phone = _Phone();
    final app = await itemApp(tester, page: hummus, device: phone);
    phone.full = true;
    await tester.tap(itemAdd);
    await tester.pumpAndSettle();
    expect(find.byType(ItemScreen), findsOneWidget);
    expect(find.text('تعذّر الحفظ، حاول مجدداً'), findsOneWidget);
    expect(_lines(app), isEmpty);
    phone.full = false;
    await tester.tap(itemAdd);
    await tester.pumpAndSettle();
    expect(find.byType(ItemScreen), findsNothing);
    expect(_lines(app).single.quantity, 1);
  });

  testWidgets('a page that came over it meanwhile leaves its button working', (
    tester,
  ) async {
    final phone = _Phone();
    final app = await itemApp(tester, page: hummus, device: phone);
    phone.gate = Completer();
    await tester.tap(itemAdd);
    await tester.pump();
    final router = app.container.read(routerProvider);
    unawaited(router.push('/cart'));
    await tester.pump();
    phone.gate!.complete();
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(ItemScreen), findsOneWidget);
    await tester.tap(itemAdd);
    await tester.pumpAndSettle();
    expect(find.byType(ItemScreen), findsNothing);
    expect(_lines(app).single.quantity, 2);
  });

  testWidgets('the way back while it is being added closes one page', (
    tester,
  ) async {
    final phone = _Phone();
    final app = await itemApp(tester, page: hummus, device: phone);
    phone.gate = Completer();
    await tester.tap(itemAdd);
    await tester.pump();
    app.container.read(routerProvider).pop();
    await tester.pump();
    phone.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(RestaurantScreen), findsOneWidget);
    expect(_lines(app), hasLength(1));
  });
}
