import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/browsing/browsing.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/item/item_screen.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

/// Without a choice, with a free one, with a required one, and off.
const _hummus = shawarmaId;
const _kebab = fulId;
final _tawook = orderId(501);
const _off = falafelId;

Map<String, Object?> _menu({Map<String, Object?> more = const {}}) => shamPage(
  items: [
    menuItem(_hummus, 'حمص', 4000),
    menuItem(
      _kebab,
      'كباب',
      18000,
      photoKey: 'menu/items/one.png',
      groups: [
        menuGroup(extrasGroupId, 'إضافات', 0, 2, [
          menuOption(cheeseId, 'جبنة', 500),
        ]),
      ],
    ),
    menuItem(
      _tawook,
      'شيش طاووق',
      15000,
      groups: [
        menuGroup(sizeGroupId, 'الحجم', 1, 1, [
          menuOption(normalId, 'عادي', 0),
          menuOption(largeId, 'كبير', 1000),
        ]),
      ],
    ),
    menuItem(_off, 'فلافل', 3000, available: false, reason: 'tomorrow'),
  ],
  more: more,
);

Finder _counter(String id) => find.byKey(Key('add-$id'));
Finder _side(String id, String side) =>
    find.descendant(of: _counter(id), matching: find.byKey(Key(side)));
Finder _more(String id) => _side(id, 'stepper-more');
Finder _less(String id) => _side(id, 'stepper-less');

/// The «+» of [id], clear of what floats over the page.
Future<void> _bring(WidgetTester tester, String id) =>
    bringIn(tester, itemRow(id, anywhere: true));

/// How many the row says are in the cart, or null when it says none.
String? _shown(WidgetTester tester, String id) {
  final numbers = tester
      .widgetList<Text>(
        find.descendant(of: _counter(id), matching: find.byType(Text)),
      )
      .map((text) => text.data!)
      .toList();
  return numbers.isEmpty ? null : numbers.single;
}

bool _on(WidgetTester tester, Finder button) =>
    tester.widget<FoxPress>(button).onPressed != null;

FoxGlyph _glyph(WidgetTester tester, Finder button) => tester
    .widget<FoxIcon>(
      find.descendant(of: button, matching: find.byType(FoxIcon)),
    )
    .glyph;

Cart? _cart(TestApp app) => app.container.read(cartProvider).value?.cart;

CartLine _line(
  String id, {
  int quantity = 1,
  String? note,
  List<String> options = const [],
}) => CartLine(
  itemId: id,
  name: 'صنف',
  optionIds: options,
  optionNames: options,
  quantity: quantity,
  note: note,
  unitPrice: '4000',
  currency: 'TRY',
);

Future<TestApp> _open(
  WidgetTester tester, {
  Map<String, Object?>? page,
  List<CartLine>? lines,
  bool still = false,
  MemoryDeviceStore? device,
}) => itemApp(
  tester,
  open: null,
  page: page ?? _menu(),
  still: still,
  device: device,
  cart: lines == null ? null : (app) => fillCart(app, lines: lines),
);

/// A phone that cannot keep the cart.
class _FullStore extends MemoryDeviceStore {
  bool full = false;

  @override
  Future<void> write(String key, String value) =>
      full && key == 'cart' ? Future.error('full') : super.write(key, value);
}

// CU §9.1, §9.4 (U40): «+» on a row adds at once, or opens the item's page.
void main() {
  group('an item without a required choice', () {
    testWidgets('goes in at once, and «+» becomes the counter where it is', (
      tester,
    ) async {
      final app = await _open(tester);
      await _bring(tester, _hummus);
      expect(_shown(tester, _hummus), isNull);
      expect(_less(_hummus), findsNothing);
      final place = tester.getRect(_more(_hummus));

      await tester.tap(_more(_hummus));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 40));
        expect(tester.getRect(_more(_hummus)), place);
      }
      await tester.pumpAndSettle();
      expect(find.byType(ItemScreen), findsNothing);
      expect(_shown(tester, _hummus), '1');
      expect(_glyph(tester, _less(_hummus)), FoxGlyph.trash);
      final line = _cart(app)!.lines.single;
      expect(
        (line.itemId, line.name, line.quantity, line.unitPrice),
        (_hummus, 'حمص', 1, '4000'),
      );
      expect(line.optionIds, isEmpty);
      expect(line.note, isNull);
      expect(_cart(app)!.restaurantName, 'مطعم الشام');

      await tester.tap(_more(_hummus));
      await tester.pumpAndSettle();
      expect(_shown(tester, _hummus), '2');
      expect(_glyph(tester, _less(_hummus)), FoxGlyph.minus);
      await app.done(tester);
    });

    testWidgets('also when it has a choice that is not required', (
      tester,
    ) async {
      final app = await _open(tester);
      await _bring(tester, _kebab);
      await tester.tap(_more(_kebab));
      await tester.pumpAndSettle();
      expect(_shown(tester, _kebab), '1');
      expect(_cart(app)!.lines.single.unitPrice, '18000');
      await app.done(tester);
    });

    testWidgets('quick presses are all counted, by «+» and by «−»', (
      tester,
    ) async {
      final app = await _open(tester);
      await _bring(tester, _hummus);
      for (var i = 0; i < 5; i++) {
        await tester.tap(_more(_hummus));
      }
      expect(_cart(app)!.lines.single.quantity, 5);
      await tester.pumpAndSettle();
      expect(_shown(tester, _hummus), '5');
      for (var i = 0; i < 3; i++) {
        await tester.tap(_less(_hummus));
      }
      expect(_cart(app)!.lines.single.quantity, 2);
      await tester.pumpAndSettle();
      expect(_shown(tester, _hummus), '2');
      await app.done(tester);
    });

    testWidgets('at 20 «+» is off, and «−» is not', (tester) async {
      final app = await _open(tester, lines: [_line(_hummus, quantity: 19)]);
      await _bring(tester, _hummus);
      await tester.tap(_more(_hummus));
      await tester.pumpAndSettle();
      expect(_shown(tester, _hummus), '20');
      expect(_on(tester, _more(_hummus)), isFalse);
      expect(_on(tester, _less(_hummus)), isTrue);
      await app.done(tester);
    });

    testWidgets('the last one off empties the cart, and the bar leaves', (
      tester,
    ) async {
      final app = await _open(tester, lines: [_line(_hummus)]);
      expect(find.byKey(const Key('open-cart')), findsOneWidget);
      await _bring(tester, _hummus);
      await tester.tap(_less(_hummus));
      await tester.pumpAndSettle();
      expect(_cart(app), isNull);
      expect(app.device.values['cart'], isNull);
      expect(find.byKey(const Key('open-cart')), findsNothing);
      expect(_shown(tester, _hummus), isNull);
      expect(_less(_hummus), findsNothing);
      await app.done(tester);
    });

    testWidgets('what the phone cannot keep is not shown as added', (
      tester,
    ) async {
      final store = _FullStore();
      final app = await _open(tester, device: store);
      await _bring(tester, _hummus);
      store.full = true;
      await tester.tap(_more(_hummus));
      await settle(tester);
      expect(_cart(app), isNull);
      expect(_shown(tester, _hummus), isNull);
      expect(find.text('تعذّر الحفظ، حاول مجدداً'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('a screen reader hears it added, and each side by its name', (
      tester,
    ) async {
      final heard = <String>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (message) async {
          final data = (message! as Map)['data'] as Map;
          if (data['message'] case final String words) heard.add(words);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, null),
      );
      final app = await _open(tester);
      await _bring(tester, _hummus);
      expect(find.bySemanticsLabel('أضف حمص'), findsOneWidget);
      await tester.tap(_more(_hummus));
      await tester.pumpAndSettle();
      expect(heard, ['أُضيف حمص إلى السلة']);
      expect(find.bySemanticsLabel('احذف حمص'), findsOneWidget);
      expect(find.bySemanticsLabel('زد حمص'), findsOneWidget);
      expect(find.bySemanticsLabel('الكمية 1'), findsOneWidget);
      await tester.tap(_more(_hummus));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('أنقص حمص'), findsOneWidget);
      await app.done(tester);
    });
  });

  group('«+» opens the item\'s page', () {
    testWidgets('for a required choice', (tester) async {
      final app = await _open(tester);
      await _bring(tester, _tawook);
      await tester.tap(_more(_tawook));
      await tester.pumpAndSettle();
      expect(find.byType(ItemScreen), findsOneWidget);
      expect(_cart(app), isNull);
      await app.done(tester);
    });

    for (final (name, lines, count) in [
      (
        'with choices',
        [
          _line(_kebab, quantity: 2, options: [cheeseId]),
        ],
        '2',
      ),
      ('with a note', [_line(_kebab, note: 'بدون بصل')], '1'),
      (
        'in several lines',
        [_line(_kebab, quantity: 2), _line(_kebab, quantity: 3, note: 'أ')],
        '5',
      ),
    ]) {
      testWidgets('for one in the cart $name, and says how many', (
        tester,
      ) async {
        final app = await _open(tester, lines: lines);
        await _bring(tester, _kebab);
        expect(_shown(tester, _kebab), count);
        expect(_less(_kebab), findsNothing);
        expect(
          find.bySemanticsLabel('أضف كباب، في السلة $count'),
          findsOneWidget,
        );
        await tester.tap(_more(_kebab));
        await tester.pumpAndSettle();
        expect(find.byType(ItemScreen), findsOneWidget);
        expect(_cart(app)!.lines, hasLength(lines.length));
        await app.done(tester);
      });
    }
  });

  testWidgets(
    'the same item of another restaurant\'s cart counts for nothing',
    (tester) async {
      final app = await itemApp(
        tester,
        open: null,
        page: _menu(),
        cart: (app) => fillCart(
          app,
          restaurantId: nourId,
          restaurant: 'مطعم النور',
          lines: [_line(_hummus, quantity: 3)],
        ),
      );
      await _bring(tester, _hummus);
      expect(_shown(tester, _hummus), isNull);
      await app.done(tester);
    },
  );

  // CU-11.
  group('another restaurant\'s cart', () {
    Future<TestApp> other(WidgetTester tester) async {
      final app = await itemApp(
        tester,
        open: null,
        page: _menu(),
        cart: (app) => fillCart(
          app,
          restaurantId: nourId,
          restaurant: 'مطعم النور',
          lines: [cartLine(quantity: 3)],
        ),
      );
      await _bring(tester, _hummus);
      await tester.tap(_more(_hummus));
      await tester.pumpAndSettle();
      expect(find.text('سلتك فيها 3 أصناف من مطعم النور'), findsOneWidget);
      return app;
    }

    testWidgets('cancel keeps it', (tester) async {
      final app = await other(tester);
      await tester.tap(find.byKey(const Key('keep-cart')));
      await tester.pumpAndSettle();
      expect(_cart(app)!.restaurantId, nourId);
      expect(_cart(app)!.lines.single.quantity, 3);
      expect(_shown(tester, _hummus), isNull);
      await app.done(tester);
    });

    testWidgets('a new one holds the new item only', (tester) async {
      final app = await other(tester);
      await tester.tap(find.byKey(const Key('replace-cart')));
      await tester.pumpAndSettle();
      expect(_cart(app)!.restaurantId, shamId);
      expect(_cart(app)!.lines.single.itemId, _hummus);
      expect(_shown(tester, _hummus), '1');
      await app.done(tester);
    });
  });

  testWidgets('the row, the search and the cart agree', (tester) async {
    final app = await _open(tester);
    await _bring(tester, _hummus);
    await tester.tap(_more(_hummus));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('menu-search-open')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('menu-search')), 'حمص');
    await tester.pumpAndSettle();
    final inSearch = _counter(_hummus).hitTestable();
    expect(inSearch, findsOneWidget);
    Finder side(String side) =>
        find.descendant(of: inSearch, matching: find.byKey(Key(side)));
    expect(
      find.descendant(of: inSearch, matching: find.text('1')),
      findsOneWidget,
    );
    await tester.tap(side('stepper-more'));
    await tester.pumpAndSettle();
    expect(_cart(app)!.lines.single.quantity, 2);
    await tester.tap(find.byKey(const Key('menu-search-close')));
    await tester.pumpAndSettle();
    expect(_shown(tester, _hummus), '2');

    // And what the cart's own screen changes.
    unawaited(app.container.read(routerProvider).push('/cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cart-more-0')));
    await tester.pumpAndSettle();
    app.container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(_shown(tester, _hummus), '3');
    await app.done(tester);
  });

  // CU-9: in every state that takes no order, nothing is added from anywhere.
  group('nothing can be ordered', () {
    Map<String, Object?> state(String state) => {
      'state': {
        'state': state,
        'busyMode': false,
        'until': null,
        'opensAt': null,
        'message': null,
      },
    };
    final blocked = <(String, Map<String, Object?>, String)>[
      ('busy', state('busy'), 'المطعم مشغول حالياً، جرّب بعد قليل'),
      ('paused', state('paused'), 'المطعم متوقف مؤقتاً، يعود قريباً'),
      ('closed', state('closed'), 'مغلق'),
      ('on holiday', state('holiday'), 'مغلق'),
      (
        'not here',
        {'deliversHere': false},
        'هذا المطعم لا يوصل إلى هذا العنوان',
      ),
    ];
    for (final (name, more, reason) in blocked) {
      testWidgets('$name: «+» is off and says why, in the row, the search and '
          'the item\'s page', (tester) async {
        final app = await _open(
          tester,
          page: _menu(more: more),
          lines: [_line(_hummus, quantity: 2)],
        );
        for (final id in [_hummus, _kebab, _tawook]) {
          await _bring(tester, id);
          expect(_on(tester, _more(id)), isFalse);
          expect(_less(id), findsNothing);
          await tester.tapAt(tester.getCenter(_more(id)));
          await tester.pumpAndSettle();
          expect(find.byType(ItemScreen), findsNothing);
        }
        expect(find.bySemanticsLabel('أضف كباب. $reason'), findsOneWidget);
        await tester.tap(find.byKey(const Key('menu-search-open')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('menu-search')), 'حمص');
        await tester.pumpAndSettle();
        final more0 = find.descendant(
          of: _counter(_hummus).hitTestable(),
          matching: find.byKey(const Key('stepper-more')),
        );
        expect(_on(tester, more0), isFalse);
        await tester.tap(itemRow(_hummus).hitTestable());
        await tester.pumpAndSettle();
        expect(tester.widget<FoxButton>(itemAdd).onPressed, isNull);
        expect(_cart(app)!.lines.single.quantity, 2);
        await app.done(tester);
      });
    }

    testWidgets('an unavailable item has no «+»', (tester) async {
      final app = await _open(tester);
      await _bring(tester, _off);
      expect(_more(_off), findsNothing);
      await app.done(tester);
    });

    testWidgets('a restaurant that closes meanwhile turns every «+» off', (
      tester,
    ) async {
      final app = await _open(tester);
      await _bring(tester, _hummus);
      expect(_on(tester, _more(_hummus)), isTrue);
      app.server.on('/v1/customer/restaurants/$shamId', [
        FakeAnswer(200, _menu(more: state('closed'))),
      ]);
      app.container.invalidate(restaurantPageProvider(shamId));
      await tester.pumpAndSettle();
      expect(_on(tester, _more(_hummus)), isFalse);
      await app.done(tester);
    });
  });

  testWidgets('with reduced motion the counter is there at once', (
    tester,
  ) async {
    final app = await _open(tester, still: true);
    await _bring(tester, _hummus);
    await tester.tap(_more(_hummus));
    await tester.pump();
    await tester.pump();
    final open = tester.getRect(_counter(_hummus));
    await tester.pumpAndSettle();
    expect(tester.getRect(_counter(_hummus)), open);
    expect(_less(_hummus).hitTestable(), findsOneWidget);
    await app.done(tester);
  });
}
