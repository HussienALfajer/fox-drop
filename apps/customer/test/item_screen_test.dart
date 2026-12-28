import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/browsing/browsing.dart';
import 'package:customer/src/browsing/restaurant_screen.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/item/item_screen.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

String _id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';
String _tl(int amount) => '\u2066$amount ₺\u2069';

final _size = _id(1);
final _bread = _id(2);
final _extras = _id(3);

/// The drawing's «شيش طاووق»: a size, a long list of extras, then the bread.
Map<String, Object?> _tawook({
  int price = 14000,
  bool sizeOff = false,
  bool available = true,
}) => menuItem(
  shawarmaId,
  'شيش طاووق',
  price,
  description: 'صدر دجاج متبّل باللبن والثوم والليمون.',
  badge: 'most_ordered',
  available: available,
  fromPrice: try_(price + 1000),
  groups: [
    menuGroup(_size, 'الحجم', 1, 1, [
      menuOption(_id(11), 'وجبة لشخص', 1000),
      menuOption(_id(12), 'نصف كيلو', 16000, available: !sizeOff),
    ]),
    menuGroup(_extras, 'إضافات', 0, 3, [
      for (var i = 0; i < 12; i++) menuOption(_id(300 + i), 'إضافة $i', 1000),
    ]),
    menuGroup(_bread, 'الخبز', 1, 1, [
      menuOption(_id(21), 'خبز تنور', 0),
      menuOption(_id(22), 'خبز صاج', 0),
    ]),
  ],
);

Map<String, Object?> _hummus({
  bool available = true,
  String? reason,
  String? badge,
}) => menuItem(
  shawarmaId,
  'حمص بالطحينة',
  4000,
  available: available,
  reason: reason,
  badge: badge,
);

final _page = find.byType(ItemScreen);
final _restaurant = find.byType(RestaurantScreen);
final _note = find.byKey(const Key('item-note'));
Finder _group(String id) => find.byKey(Key('group-$id'));
Finder _in(Finder where, String text) =>
    find.descendant(of: where, matching: find.text(text));

Future<void> _pick(WidgetTester tester, String option) async {
  await bringIn(tester, itemOption(option));
  await tester.tap(itemOption(option));
  await tester.pumpAndSettle();
}

bool _chosen(WidgetTester tester, String option) =>
    tester.widget<FoxOption>(itemOption(option)).chosen;

String _button(WidgetTester tester) => tester.widget<FoxButton>(itemAdd).label;

bool _on(WidgetTester tester) =>
    tester.widget<FoxButton>(itemAdd).onPressed != null;

List<CartLine> _lines(TestApp app) =>
    app.container.read(cartProvider).value?.cart?.lines ?? const [];

CartLine _plain({int quantity = 1, String? note}) => CartLine(
  itemId: shawarmaId,
  name: 'حمص بالطحينة',
  optionIds: const [],
  optionNames: const [],
  quantity: quantity,
  note: note,
  unitPrice: '4000',
  currency: 'TRY',
);

/// How far [what] goes to a side in the next half a second.
Future<double> _shaken(WidgetTester tester, Finder what) async {
  final rest = tester.getTopLeft(what).dx;
  var most = 0.0;
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    final off = (tester.getTopLeft(what).dx - rest).abs();
    if (off > most) most = off;
  }
  return most;
}

/// The restaurant's page is read again with [page].
Future<void> _reads(
  WidgetTester tester,
  TestApp app,
  Map<String, Object?> page,
) async {
  app.server.on('/v1/customer/restaurants/$shamId', [FakeAnswer(200, page)]);
  app.container.invalidate(restaurantPageProvider(shamId));
  await tester.pumpAndSettle();
}

void main() {
  group('the page (CU §9.4)', () {
    testWidgets('shows the item, each group with its rule, and the price', (
      tester,
    ) async {
      await itemApp(tester, page: shamPage(items: [_tawook()]));
      expect(_page, findsOneWidget);
      expect(find.text('الأكثر طلباً'), findsOneWidget);
      expect(find.text('شيش طاووق').hitTestable(), findsOneWidget);
      expect(find.text('من ${_tl(150)}'), findsOneWidget);
      expect(_in(_group(_size), 'اختر 1'), findsOneWidget);
      expect(_in(_group(_size), 'إجباري'), findsOneWidget);
      expect(_in(_group(_extras), 'اختر حتى 3'), findsOneWidget);
      expect(_in(_group(_extras), 'إجباري'), findsNothing);
      expect(
        tester.widget<FoxOption>(itemOption(_id(11))).price,
        isNull,
        reason: 'the cheapest is in «من» already',
      );
      expect(
        tester.widget<FoxOption>(itemOption(_id(12))).price,
        '\u2066+150 ₺\u2069',
      );
      expect(_button(tester), 'أضف — من ${_tl(150)}');
    });

    testWidgets('a required group says when it is done, and how many', (
      tester,
    ) async {
      await itemApp(tester, page: shamPage(items: [_tawook()]));
      await _pick(tester, _id(12));
      expect(_in(_group(_size), 'تم'), findsOneWidget);
      expect(_in(_group(_size), 'إجباري'), findsNothing);
      expect(_button(tester), 'أضف — من ${_tl(300)}');
      await _pick(tester, _id(300));
      await _pick(tester, _id(301));
      expect(_in(_group(_extras), 'اختر حتى 3، اخترت 2'), findsOneWidget);
      await _pick(tester, _id(21));
      expect(_button(tester), 'أضف — ${_tl(320)}');
      await tester.tap(itemMore);
      await tester.pump();
      expect(_button(tester), 'أضف — ${_tl(640)}');
    });

    testWidgets('a badge the app does not know is not shown', (tester) async {
      await itemApp(
        tester,
        page: shamPage(items: [_hummus(badge: 'chef_choice')]),
      );
      expect(find.byKey(const Key('item-badge')), findsNothing);
      expect(find.text('chef_choice'), findsNothing);
    });

    testWidgets('its bar says the name only once the name is behind it', (
      tester,
    ) async {
      await itemApp(tester, page: shamPage(items: [_tawook()]));
      final bar = find.byKey(const Key('item-top-name'));
      double shown() => tester.widget<Text>(bar).style!.color!.a;
      expect(shown(), 0);
      await tester.drag(
        find.byKey(const Key('item-page')),
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      expect(shown(), 1);
    });

    testWidgets('the maximum is answered in place, until the next choice', (
      tester,
    ) async {
      await itemApp(tester, page: shamPage(items: [_tawook()]));
      for (var i = 0; i < 4; i++) {
        await _pick(tester, _id(300 + i));
      }
      const full = 'اخترت 3، وهذا أقصى عدد. أزل واحداً لتختار غيره.';
      expect(_in(_group(_extras), full), findsOneWidget);
      expect(_chosen(tester, _id(303)), isFalse);
      await _pick(tester, _id(300));
      expect(find.text(full), findsNothing);
      expect(_in(_group(_extras), 'اختر حتى 3، اخترت 2'), findsOneWidget);
    });
  });

  group('a missing required choice (CU-10)', () {
    testWidgets('scrolls to the first, marks every one, adds nothing', (
      tester,
    ) async {
      final app = await itemApp(tester, page: shamPage(items: [_tawook()]));
      await _pick(tester, _id(22));
      await _pick(tester, _id(311));
      await tester.drag(
        find.byKey(const Key('item-page')),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      expect(_group(_size).hitTestable(), findsNothing);

      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_in(_group(_size), 'اختر 1 على الأقل'), findsOneWidget);
      final top = tester.getTopLeft(_group(_size)).dy;
      expect(top, inInclusiveRange(60, 120));
      expect(_lines(app), isEmpty);
      expect(_page, findsOneWidget);
    });

    testWidgets('all are marked, and a choice clears its own', (tester) async {
      await itemApp(tester, page: shamPage(items: [_tawook()]));
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_in(_group(_size), 'اختر 1 على الأقل'), findsOneWidget);
      expect(_in(_group(_bread), 'اختر 1 على الأقل'), findsOneWidget);
      expect(_in(_group(_extras), 'اختر حتى 3'), findsOneWidget);
      await _pick(tester, _id(11));
      expect(_in(_group(_size), 'اختر 1'), findsOneWidget);
      expect(_in(_group(_bread), 'اختر 1 على الأقل'), findsOneWidget);
    });

    testWidgets('says how many are left of several', (tester) async {
      final kinds = _id(4);
      await itemApp(
        tester,
        page: shamPage(
          items: [
            menuItem(
              shawarmaId,
              'مشكّل',
              32000,
              groups: [
                menuGroup(kinds, 'الأنواع', 2, 4, [
                  for (var i = 0; i < 5; i++) menuOption(_id(40 + i), 'ن$i', 0),
                ]),
              ],
            ),
          ],
        ),
      );
      expect(_in(_group(kinds), 'اختر من 2 إلى 4'), findsOneWidget);
      await _pick(tester, _id(40));
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_in(_group(kinds), 'اختر 2 على الأقل، بقي 1'), findsOneWidget);
    });

    testWidgets('they shake once at every press', (tester) async {
      await itemApp(tester, page: shamPage(items: [_tawook()]));
      for (var press = 0; press < 2; press++) {
        await tester.tap(itemAdd);
        await tester.pump();
        var most = 0.0;
        for (var i = 0; i < 5; i++) {
          final shaken = await _shaken(tester, _group(_size));
          if (shaken > most) most = shaken;
        }
        expect(most, greaterThan(2), reason: 'press $press');
        await tester.pumpAndSettle();
        expect(await _shaken(tester, _group(_size)), 0);
      }
    });

    testWidgets('with reduced motion nothing shakes', (tester) async {
      await itemApp(tester, page: shamPage(items: [_tawook()]), still: true);
      await tester.tap(itemAdd);
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        expect(await _shaken(tester, _group(_size)), 0);
      }
      expect(_in(_group(_size), 'اختر 1 على الأقل'), findsOneWidget);
    });
  });

  group('the note (Q25)', () {
    testWidgets('a phone number is refused, and nothing is added', (
      tester,
    ) async {
      final app = await itemApp(tester, page: shamPage(items: [_hummus()]));
      await tester.enterText(_note, 'اتصل 0944 123 456');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('لا تكتب أرقام هواتف في الملاحظة'),
        findsOneWidget,
      );
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_page, findsOneWidget);
      expect(_lines(app), isEmpty);

      await tester.enterText(_note, ' بدون بصل ');
      await tester.pumpAndSettle();
      expect(find.textContaining('لا تكتب أرقام هواتف'), findsNothing);
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_page, findsNothing);
      expect(_lines(app).single.note, 'بدون بصل');
    });

    testWidgets('a refused note far below is brought in sight', (tester) async {
      await itemApp(tester, page: shamPage(items: [_tawook()]));
      await _pick(tester, _id(11));
      await _pick(tester, _id(21));
      await bringIn(tester, _note);
      await tester.enterText(_note, '0944123456');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('item-page')),
        const Offset(0, 3000),
      );
      await tester.pumpAndSettle();
      expect(_note.hitTestable(), findsNothing);
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_note.hitTestable(), findsOneWidget);
    });

    testWidgets('it counts what is left of the last 30', (tester) async {
      await itemApp(tester, page: shamPage(items: [_hummus()]));
      Future<void> type(int length) async {
        await tester.enterText(_note, 'ب' * length);
        await tester.pumpAndSettle();
      }

      await type(69);
      expect(find.textContaining('بقي'), findsNothing);
      await type(70);
      expect(find.text('بقي 30 حرفاً'), findsOneWidget);
      await type(95);
      expect(find.text('بقيت 5 أحرف'), findsOneWidget);
      await type(99);
      expect(find.text('بقي حرف واحد'), findsOneWidget);
      await type(120);
      expect(find.text('وصلت إلى 100 حرف'), findsOneWidget);
    });
  });

  group('how many', () {
    testWidgets('15 in the cart leave 5', (tester) async {
      final app = await itemApp(
        tester,
        page: shamPage(items: [_hummus()]),
        cart: (app) => fillCart(app, lines: [_plain(quantity: 15)]),
      );
      for (var i = 0; i < 4; i++) {
        await tester.tap(itemMore);
        await tester.pump();
      }
      const why = 'في سلتك 15 منه، والحد 20 للصنف الواحد';
      expect(find.text(why), findsOneWidget);
      expect(tester.widget<FoxStepper>(find.byType(FoxStepper)).onMore, isNull);
      await tester.tap(itemMore);
      await tester.pumpAndSettle();
      expect(_button(tester), 'أضف — ${_tl(200)}');
      // Another note is another line, with room of its own.
      await tester.enterText(_note, 'بدون ثوم');
      await tester.pumpAndSettle();
      expect(find.text(why), findsNothing);
      await tester.enterText(_note, '');
      await tester.pumpAndSettle();
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_lines(app).single.quantity, 20);
    });

    testWidgets('a full line takes no more', (tester) async {
      await itemApp(
        tester,
        page: shamPage(items: [_hummus()]),
        cart: (app) => fillCart(app, lines: [_plain(quantity: 20)]),
      );
      expect(_on(tester), isFalse);
      expect(
        find.text('في سلتك 20 منه، والحد 20 للصنف الواحد'),
        findsOneWidget,
      );
    });

    testWidgets('20 are the most', (tester) async {
      await itemApp(tester, page: shamPage(items: [_hummus()]));
      for (var i = 0; i < 22; i++) {
        await tester.tap(itemMore);
        await tester.pump();
      }
      expect(find.text('الحد 20 للصنف الواحد'), findsOneWidget);
      expect(_button(tester), 'أضف — ${_tl(800)}');
    });
  });

  group('what cannot be ordered opens for reading', () {
    Future<void> reads(
      WidgetTester tester,
      Map<String, Object?> page,
      String why,
    ) async {
      await itemApp(tester, page: page);
      expect(_page, findsOneWidget);
      expect(_in(_page, why), findsOneWidget);
      expect(_on(tester), isFalse);
      expect(find.byType(FoxStepper), findsNothing);
      expect(_note, findsNothing);
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_page, findsOneWidget);
    }

    testWidgets(
      'an unavailable item, its reason before the restaurant\'s',
      (tester) => reads(
        tester,
        shamPage(
          state: 'busy',
          items: [_hummus(available: false, reason: 'tomorrow')],
        ),
        'يتوفر غداً',
      ),
    );

    testWidgets(
      'a busy restaurant',
      (tester) => reads(
        tester,
        shamPage(state: 'busy', items: [_hummus()]),
        'المطعم مشغول حالياً، جرّب بعد قليل',
      ),
    );

    testWidgets(
      'a paused one',
      (tester) => reads(
        tester,
        shamPage(state: 'paused', items: [_hummus()]),
        'المطعم متوقف مؤقتاً، يعود قريباً',
      ),
    );

    testWidgets(
      'a closed one',
      (tester) => reads(
        tester,
        shamPage(
          state: 'closed',
          opensAt: DateTime.utc(2026, 11, 8, 6).toIso8601String(),
          items: [_hummus()],
        ),
        'مغلق — يفتح الأحد 9:00 ص',
      ),
    );

    testWidgets(
      'one that does not deliver here',
      (tester) => reads(
        tester,
        shamPage(deliversHere: false, items: [_hummus()]),
        'هذا المطعم لا يوصل إلى هذا العنوان',
      ),
    );

    testWidgets('its options take no press', (tester) async {
      await itemApp(
        tester,
        page: shamPage(state: 'busy', items: [_tawook()]),
      );
      await _pick(tester, _id(11));
      expect(_chosen(tester, _id(11)), isFalse);
    });
  });

  group('a new read while it is open', () {
    testWidgets('an option that is off is released, and its group asks again', (
      tester,
    ) async {
      final app = await itemApp(tester, page: shamPage(items: [_tawook()]));
      await _pick(tester, _id(12));
      await _pick(tester, _id(21));
      await _reads(tester, app, shamPage(items: [_tawook(sizeOff: true)]));
      expect(_chosen(tester, _id(12)), isFalse);
      expect(_chosen(tester, _id(21)), isTrue);
      expect(_in(_group(_size), 'إجباري'), findsOneWidget);
      expect(_button(tester), 'أضف — من ${_tl(150)}');
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_in(_group(_size), 'اختر 1 على الأقل'), findsOneWidget);
      expect(_lines(app), isEmpty);
    });

    testWidgets('a new price is on the button', (tester) async {
      final app = await itemApp(tester, page: shamPage(items: [_tawook()]));
      await _pick(tester, _id(12));
      await _pick(tester, _id(21));
      expect(_button(tester), 'أضف — ${_tl(300)}');
      await _reads(tester, app, shamPage(items: [_tawook(price: 15000)]));
      expect(_button(tester), 'أضف — ${_tl(310)}');
    });

    testWidgets('an item that is gone stays, and cannot be ordered', (
      tester,
    ) async {
      final app = await itemApp(tester, page: shamPage(items: [_tawook()]));
      await _reads(
        tester,
        app,
        shamPage(items: [menuItem(falafelId, 'فلافل', 3000)]),
      );
      expect(_in(_page, 'شيش طاووق'), findsWidgets);
      expect(_in(_page, 'غير متوفر حالياً'), findsOneWidget);
      expect(_on(tester), isFalse);
    });
  });

  group('another restaurant\'s cart (CU §10.1)', () {
    Future<TestApp> other(WidgetTester tester) => itemApp(
      tester,
      page: shamPage(items: [_hummus()]),
      cart: (app) => fillCart(
        app,
        restaurantId: nourId,
        restaurant: 'مطعم النور',
        lines: [cartLine(quantity: 3)],
      ),
    );

    testWidgets('cancel changes nothing', (tester) async {
      final app = await other(tester);
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(find.text('سلتك فيها 3 أصناف من مطعم النور'), findsOneWidget);
      expect(
        find.text('هل تفرغها وتبدأ سلة جديدة من مطعم الشام؟'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('keep-cart')));
      await tester.pumpAndSettle();
      expect(_page, findsOneWidget);
      final cart = app.container.read(cartProvider).value!.cart!;
      expect(cart.restaurantId, nourId);
      expect(cart.lines.single.quantity, 3);
    });

    testWidgets('a new cart holds the new item alone', (tester) async {
      final app = await other(tester);
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('replace-cart')));
      await tester.pumpAndSettle();
      expect(_page, findsNothing);
      expect(_restaurant, findsOneWidget);
      final cart = app.container.read(cartProvider).value!.cart!;
      expect(cart.restaurantId, shamId);
      expect(cart.lines.single.name, 'حمص بالطحينة');
    });
  });

  group('«تعديل» from the cart (CU §10.1)', () {
    Future<TestApp> cart(
      WidgetTester tester,
      List<CartLine> lines, {
      Map<String, Object?>? page,
    }) async {
      final app = await itemApp(
        tester,
        open: null,
        page: page ?? shamPage(items: [_hummus()]),
        cart: (app) => fillCart(app, lines: lines),
      );
      unawaited(app.container.read(routerProvider).push('/cart'));
      await tester.pumpAndSettle();
      return app;
    }

    Future<void> edit(WidgetTester tester, int index) async {
      final button = find.byKey(Key('cart-edit-$index'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(_page, findsOneWidget);
    }

    testWidgets('it opens on the line and saves it in its place', (
      tester,
    ) async {
      final app = await cart(tester, [
        _plain(quantity: 2, note: 'بدون ثوم'),
        _plain(),
      ]);
      await edit(tester, 0);
      expect(_button(tester), 'حفظ — ${_tl(80)}');
      expect(find.text('بدون ثوم'), findsOneWidget);
      await tester.tap(itemMore);
      await tester.enterText(_note, 'بدون زيت');
      await tester.pumpAndSettle();
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_page, findsNothing);
      expect(
        [for (final line in _lines(app)) (line.note, line.quantity)],
        [('بدون زيت', 3), (null, 1)],
      );
    });

    testWidgets('a change that equals another line joins it', (tester) async {
      final app = await cart(tester, [
        _plain(quantity: 2, note: 'بدون ثوم'),
        _plain(quantity: 4),
      ]);
      await edit(tester, 0);
      await tester.enterText(_note, '');
      await tester.pumpAndSettle();
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_lines(app).single.quantity, 6);
    });

    testWidgets('it changes its own line when another left meanwhile', (
      tester,
    ) async {
      final app = await cart(tester, [
        _plain(note: 'أ'),
        _plain(note: 'ب'),
        _plain(note: 'ج'),
      ]);
      await edit(tester, 1);
      await app.container
          .read(cartProvider.notifier)
          .removeKey(_plain(note: 'أ').key);
      await tester.tap(itemMore);
      await tester.pumpAndSettle();
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(
        [for (final line in _lines(app)) (line.note, line.quantity)],
        [('ب', 2), ('ج', 1)],
      );
    });

    testWidgets('a line that left meanwhile is added again', (tester) async {
      final app = await cart(tester, [_plain(note: 'أ'), _plain(note: 'ب')]);
      await edit(tester, 1);
      await app.container
          .read(cartProvider.notifier)
          .removeKey(_plain(note: 'ب').key);
      await tester.pumpAndSettle();
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect([for (final line in _lines(app)) line.note], ['أ', 'ب']);
    });

    testWidgets('a line whose option is off opens with its group to choose', (
      tester,
    ) async {
      final app = await cart(tester, [
        CartLine(
          itemId: shawarmaId,
          name: 'شيش طاووق',
          optionIds: [_id(12), _id(21)],
          optionNames: const ['نصف كيلو', 'خبز تنور'],
          quantity: 2,
          note: null,
          unitPrice: '30000',
          currency: 'TRY',
        ),
      ], page: shamPage(items: [_tawook(sizeOff: true)]));
      await edit(tester, 0);
      expect(_button(tester), 'حفظ — من ${_tl(300)}');
      expect(_chosen(tester, _id(12)), isFalse);
      expect(_chosen(tester, _id(21)), isTrue);
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_in(_group(_size), 'اختر 1 على الأقل'), findsOneWidget);
      await _pick(tester, _id(11));
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
      expect(_lines(app).single.optionIds, [_id(11), _id(21)]);
      expect(_lines(app).single.quantity, 2);
    });
  });

  testWidgets('two quick presses on the button add it once', (tester) async {
    final app = await itemApp(tester, page: shamPage(items: [_hummus()]));
    await tester.tap(itemAdd);
    await tester.tap(itemAdd, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_lines(app).single.quantity, 1);
    expect(_restaurant, findsOneWidget);
  });

  testWidgets('opened by its address, a page that fails asks again', (
    tester,
  ) async {
    final app = await itemApp(tester, open: null);
    app.server.on('/v1/customer/restaurants/$nourId', [
      const FakeAnswer(500, {}),
      FakeAnswer(200, {
        ...shamPage(items: [_hummus()]),
        'id': nourId,
      }),
    ]);
    unawaited(
      app.container
          .read(routerProvider)
          .push('/restaurants/$nourId/items/$shawarmaId'),
    );
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تحميل الصنف'), findsOneWidget);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('حمص بالطحينة'), findsWidgets);
    expect(itemAdd, findsOneWidget);
  });

  testWidgets('an item that is not in the menu says so', (tester) async {
    final app = await itemApp(tester, open: null);
    unawaited(
      app.container
          .read(routerProvider)
          .push('/restaurants/$shamId/items/${_id(999)}'),
    );
    await tester.pumpAndSettle();
    expect(_in(_page, 'غير متوفر حالياً'), findsOneWidget);
    await tester.tap(find.text('عرض القائمة'));
    await tester.pumpAndSettle();
    expect(_page, findsNothing);
    expect(_restaurant, findsOneWidget);
  });
}
