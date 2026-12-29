// The cart's screen (CU §10.1, §10.2): what its one button does in each state,
// deciding on a line that waits, removing and giving back, quick presses and the
// 24 hours.
import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/device.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'support.dart';

final _shawarma = cartLine(
  unitPrice: 18000,
  options: const {largeId: 'كبير', cheeseId: 'جبنة'},
);
final _ful = cartLine(item: fulId, name: 'فول', unitPrice: 4500);
final _falafel = cartLine(item: falafelId, name: 'فلافل', unitPrice: 3000);

/// A menu whose items can all be ordered.
Map<String, Object?> _menu({
  bool large = true,
  String state = 'open',
  Map<String, Object?> more = const {},
}) => shamPage(
  state: state,
  more: more,
  items: [
    menuItem(
      shawarmaId,
      'شاورما دجاج',
      17000,
      photoKey: 'menu/items/one.png',
      groups: [
        menuGroup(sizeGroupId, 'الحجم', 1, 1, [
          menuOption(normalId, 'عادي', 0),
          menuOption(largeId, 'كبير', 1000, available: large),
        ]),
        menuGroup(extrasGroupId, 'إضافات', 0, 2, [
          menuOption(cheeseId, 'جبنة', 0),
        ]),
      ],
    ),
    menuItem(fulId, 'فول', 4500, photoKey: 'menu/items/two.png'),
    menuItem(falafelId, 'فلافل', 3000),
  ],
);

Finder _key(String key) => find.byKey(Key(key));

Cart? _cart(TestApp app) => app.container.read(cartProvider).value?.cart;
List<String> _names(TestApp app) => [
  for (final line in _cart(app)?.lines ?? const <CartLine>[]) line.name,
];
String _path(TestApp app) =>
    placeOnTop(app.container.read(routerProvider)) ?? '';

int _quotes(TestApp app) => app.server.to(quotePath).length;

/// What the button says to a screen reader.
String _next(WidgetTester tester) => tester
    .widget<FoxPress>(cartNext)
    .label
    .replaceAll(RegExp('[\u2066\u2069]'), '');

Future<void> _press(WidgetTester tester, Finder what) async {
  await bringIn(tester, what);
  await tester.tap(what);
  await tester.pumpAndSettle();
}

FakeAnswer _answer(
  List<CartLine> lines, {
  Map<int, int?> prices = const {},
  List<Map<String, Object?>> problems = const [],
  String state = 'open',
  int fee = 2000,
}) => FakeAnswer(
  200,
  quoteFor(lines, prices: prices, problems: problems, state: state, fee: fee),
);

class _FullStore extends MemoryDeviceStore {
  bool full = false;

  @override
  Future<void> write(String key, String value) async {
    if (full && key == 'cart') throw StateError('no room');
    await super.write(key, value);
  }

  @override
  Future<void> delete(String key) async {
    if (full && key == 'cart') throw StateError('no room');
    await super.delete(key);
  }
}

void main() {
  // The faults of the screen before this one (the study of 2026-12-29).
  group('what the old screen got wrong', () {
    testWidgets('«حذف» after a failed quote takes its own line', (
      tester,
    ) async {
      final lines = [_shawarma, _falafel, _ful];
      final app = await cartApp(
        tester,
        lines,
        page: _menu(),
        quotes: [
          _answer(
            lines,
            prices: {1: null},
            problems: [problem('item_not_found', line: 1)],
          ),
          const FakeAnswer.none(),
        ],
      );
      await app.container.read(cartProvider.notifier).remove(0);
      await asked(tester);
      expect(find.textContaining('فلافل لم يعد متوفراً'), findsOneWidget);
      await _press(tester, _key('cart-fix-0'));
      expect(_names(app), ['فول']);
      await app.done(tester);
    });

    testWidgets('«متابعة» is off with the restaurant closed', (tester) async {
      final lines = [_shawarma];
      final app = await cartApp(
        tester,
        lines,
        quotes: [
          _answer(
            lines,
            state: 'closed',
            problems: [problem('restaurant_closed')],
          ),
        ],
      );
      expect(cartNextOn(tester), isFalse);
      await app.done(tester);
    });

    testWidgets('every item gone leads to deciding, not on', (tester) async {
      final lines = [_falafel];
      final app = await cartApp(
        tester,
        lines,
        quotes: [
          _answer(
            lines,
            prices: {0: null},
            problems: [problem('item_unavailable', line: 0)],
          ),
        ],
      );
      expect(_next(tester), 'راجع الصنف');
      await tester.tap(cartNext);
      await tester.pumpAndSettle();
      expect(_path(app), '/cart');
      expect(_key('cart-receipt'), findsNothing);
      await app.done(tester);
    });

    testWidgets('the total is there, with the delivery', (tester) async {
      final app = await cartApp(tester, [_shawarma, _ful], page: _menu());
      expect(find.text('المجموع'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('المجموع.*245 ₺', dotAll: true)),
        findsWidgets,
      );
      expect(_next(tester), 'متابعة، العدد 2، المجموع 245 ₺');
      await app.done(tester);
    });

    testWidgets('a choice that is gone is not the item', (tester) async {
      final lines = [_shawarma];
      final app = await cartApp(
        tester,
        lines,
        page: _menu(large: false),
        quotes: [
          _answer(
            lines,
            prices: {0: null},
            problems: [
              problem('option_unavailable', line: 0, options: [largeId]),
            ],
          ),
        ],
      );
      expect(find.text('«كبير» لم يعد متوفراً'), findsOneWidget);
      expect(find.text('شاورما دجاج لم يعد متوفراً'), findsNothing);
      await app.done(tester);
    });

    testWidgets('a restaurant customers no longer see has its page', (
      tester,
    ) async {
      final app = await cartApp(
        tester,
        [_shawarma],
        quotes: [
          const FakeAnswer(404, {'error': 'unknown_restaurant'}),
        ],
      );
      expect(find.text('المطعم غير متاح حالياً'), findsOneWidget);
      expect(cartNext, findsNothing);
      await tester.tap(find.text('تصفّح المطاعم'));
      await tester.pumpAndSettle();
      expect(_path(app), '/');
      await app.done(tester);
    });

    testWidgets('a free delivery asks for nothing toward it', (tester) async {
      final lines = [_shawarma];
      final app = await cartApp(
        tester,
        lines,
        quotes: [_answer(lines, fee: 0)],
      );
      expect(find.textContaining('توصيل مجاني'), findsNothing);
      expect(find.text('مجاني'), findsOneWidget);
      await app.done(tester);
    });
  });

  group('where the button leads', () {
    testWidgets('on to checkout, and back to the cart', (tester) async {
      final app = await cartApp(tester, [_shawarma]);
      await tester.tap(cartNext);
      await tester.pumpAndSettle();
      expect(_path(app), '/checkout');
      app.container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(cartNext, findsOneWidget);
      await app.done(tester);
    });

    for (final over in [true, false]) {
      testWidgets('«أضف أصنافاً» to the menu, from ${over ? 'it' : 'home'}', (
        tester,
      ) async {
        final app = await cartApp(
          tester,
          [_falafel],
          page: _menu(),
          over: over,
        );
        expect(_next(tester), 'أضف أصنافاً');
        await tester.tap(cartNext);
        await tester.pumpAndSettle();
        final router = app.container.read(routerProvider);
        expect(_path(app), '/restaurants/$shamId');
        // Not a second page of it over the cart.
        expect(placeUnder(router), over ? '/' : '/cart');
        await app.done(tester);
      });
    }

    for (final (code, text) in [
      ('not_covered', 'تغيير العنوان'),
      (null, 'تحديد المكان'),
    ]) {
      testWidgets('«$text» opens the place’s panel', (tester) async {
        final lines = [_shawarma];
        final app = await cartApp(
          tester,
          lines,
          place: code != null,
          quotes: [
            _answer(lines, problems: [if (code != null) problem(code)]),
          ],
        );
        expect(_next(tester), text);
        await tester.tap(cartNext);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('place-map')), findsOneWidget);
        await app.done(tester);
      });
    }

    testWidgets('«مطاعم أخرى» to the home', (tester) async {
      final lines = [_shawarma];
      final app = await cartApp(
        tester,
        lines,
        over: true,
        quotes: [
          _answer(lines, problems: [problem('delivery_unpriced')]),
        ],
      );
      await tester.tap(cartNext);
      await tester.pumpAndSettle();
      expect(_path(app), '/');
      await app.done(tester);
    });

    testWidgets('«إعادة المحاولة» asks again', (tester) async {
      final lines = [_shawarma];
      final app = await cartApp(
        tester,
        lines,
        quotes: [const FakeAnswer.none(), _answer(lines)],
      );
      expect(_next(tester), 'إعادة المحاولة');
      expect(find.text('لم تُحسب بعد'), findsOneWidget);
      await tester.tap(cartNext);
      await tester.pump();
      await asked(tester);
      expect(_next(tester), startsWith('متابعة'));
      await app.done(tester);
    });

    testWidgets('«تعديل السلة» to the counters', (tester) async {
      final lines = [
        for (final note in ['أ', 'ب', 'ج', 'د', 'هـ', 'و'])
          cartLine(unitPrice: 60000, note: note),
      ];
      final app = await cartApp(tester, lines, page: _menu());
      await tester.drag(_key('cart-page'), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(_next(tester), 'تعديل السلة');
      await tester.tap(cartNext);
      await tester.pumpAndSettle();
      expect(cartStep(0, 'more').hitTestable(), findsOneWidget);
      await app.done(tester);
    });
  });

  group('deciding', () {
    testWidgets('one line after another, until «متابعة»', (tester) async {
      final lines = [_ful, _falafel, _shawarma];
      final app = await cartApp(
        tester,
        lines,
        page: _menu(large: false),
        quotes: [
          _answer(
            lines,
            prices: {0: 5000, 1: null, 2: null},
            problems: [
              problem('price_changed', line: 0),
              problem('item_unavailable', line: 1),
              problem('option_unavailable', line: 2, options: [largeId]),
            ],
          ),
        ],
      );
      expect(_next(tester), 'راجع 3 أصناف');
      await _press(tester, _key('cart-fix-0'));
      expect(_cart(app)!.lines.first.unitPrice, '5000');
      expect(_next(tester), 'راجع صنفين');
      // What the server says of the two lines that are left: it is asked before
      // the one that is removed has closed.
      final left = [_ful.copyWith(unitPrice: '5000'), _shawarma];
      app.server.on(quotePath, [
        _answer(
          left,
          prices: {1: null},
          problems: [
            problem('option_unavailable', line: 1, options: [largeId]),
          ],
        ),
      ]);
      await _press(tester, _key('cart-fix-1'));
      expect(_names(app), ['فول', 'شاورما دجاج']);
      expect(_next(tester), 'راجع الصنف');

      // The group that lost its choice asks for another, in sight.
      await _press(tester, _key('cart-fix-1'));
      expect(find.byKey(const Key('item-page')), findsOneWidget);
      expect(itemOption(normalId).hitTestable(), findsOneWidget);
      await tester.tap(itemOption(normalId));
      await tester.pumpAndSettle();
      app.server.on(quotePath, [
        _answer([_ful.copyWith(unitPrice: '5000'), cartLine(unitPrice: 17000)]),
      ]);
      await tester.tap(itemAdd);
      await asked(tester);
      expect(_next(tester), startsWith('متابعة'));
      expect(cartNextOn(tester), isTrue);
      await app.done(tester);
    });

    testWidgets('left without choosing, the line still waits', (tester) async {
      final lines = [_shawarma];
      final app = await cartApp(
        tester,
        lines,
        page: _menu(large: false),
        quotes: [
          _answer(
            lines,
            prices: {0: null},
            problems: [
              problem('option_unavailable', line: 0, options: [largeId]),
            ],
          ),
        ],
      );
      await _press(tester, _key('cart-fix-0'));
      app.container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(_next(tester), 'راجع الصنف');
      expect(find.text('«كبير» لم يعد متوفراً'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('a problem that came while the item was open shows after it', (
      tester,
    ) async {
      final lines = [_ful, _falafel];
      final app = await cartApp(tester, lines, page: _menu());
      await _press(tester, _key('cart-edit-0'));
      app.server.on(quotePath, [
        _answer(
          [_ful.copyWith(quantity: 2), _falafel],
          prices: {1: null},
          problems: [problem('item_unavailable', line: 1)],
        ),
      ]);
      await tester.tap(itemMore);
      await tester.pump();
      await tester.tap(itemAdd);
      await asked(tester);
      expect(find.text('فلافل لم يعد متوفراً'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('«راجع» brings the first of them in sight', (tester) async {
      final lines = [
        for (final note in ['أ', 'ب', 'ج', 'د', 'هـ', 'و'])
          cartLine(unitPrice: 5000, note: note),
        _falafel,
      ];
      final app = await cartApp(
        tester,
        lines,
        page: _menu(),
        quotes: [
          _answer(
            lines,
            prices: {6: null},
            problems: [problem('item_unavailable', line: 6)],
          ),
        ],
      );
      expect(_key('cart-fix-6').hitTestable(), findsNothing);
      await tester.tap(cartNext);
      await tester.pumpAndSettle();
      expect(_key('cart-fix-6').hitTestable(), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('choices that no longer fit open the item', (tester) async {
      final lines = [_shawarma];
      final app = await cartApp(
        tester,
        lines,
        page: _menu(),
        quotes: [
          _answer(
            lines,
            prices: {0: null},
            problems: [problem('options_invalid', line: 0)],
          ),
        ],
      );
      expect(find.text('تغيّرت خيارات شاورما دجاج'), findsOneWidget);
      await _press(tester, _key('cart-fix-0'));
      expect(find.byKey(const Key('item-page')), findsOneWidget);
      await app.done(tester);
    });
  });

  group('removing and «تراجع»', () {
    testWidgets('in the middle, back in its place', (tester) async {
      final app = await cartApp(tester, [
        _shawarma,
        _ful,
        _falafel,
      ], page: _menu());
      await _press(tester, cartStep(1, 'less'));
      expect(_names(app), ['شاورما دجاج', 'فلافل']);
      expect(find.text('حذفت فول'), findsOneWidget);
      await _press(tester, _key('cart-undo'));
      expect(_names(app), ['شاورما دجاج', 'فول', 'فلافل']);
      expect(_key('cart-undo'), findsNothing);
      await asked(tester);
      await app.done(tester);
    });

    testWidgets('it is gone after 6 seconds', (tester) async {
      final app = await cartApp(tester, [_shawarma, _ful], page: _menu());
      await _press(tester, cartStep(1, 'less'));
      await tester.pump(const Duration(milliseconds: 4500));
      expect(_key('cart-undo'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();
      expect(_key('cart-undo'), findsNothing);
      expect(_names(app), ['شاورما دجاج']);
      await app.done(tester);
    });

    testWidgets('of two in a row, the last one', (tester) async {
      final app = await cartApp(tester, [
        _shawarma,
        _ful,
        _falafel,
      ], page: _menu());
      await _press(tester, cartStep(0, 'less'));
      await tester.pump(const Duration(seconds: 3));
      await _press(tester, cartStep(0, 'less'));
      // The first one's time ends; the second's goes on.
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('حذفت فول'), findsOneWidget);
      await _press(tester, _key('cart-undo'));
      expect(_names(app), ['فول', 'فلافل']);
      await asked(tester);
      await app.done(tester);
    });

    testWidgets('the last line comes back with the code, whenever', (
      tester,
    ) async {
      final app = await cartApp(tester, [_shawarma], code: 'FOX20');
      await _press(tester, cartStep(0, 'less'));
      expect(find.text('سلتك فارغة'), findsOneWidget);
      expect(app.device.values['cart'], isNull);
      await tester.pump(const Duration(minutes: 5));
      await tester.tap(find.text('تراجع عن الحذف'));
      await tester.pumpAndSettle();
      expect(_names(app), ['شاورما دجاج']);
      expect(_cart(app)!.code, 'FOX20');
      expect(_cart(app)!.restaurantName, 'مطعم الشام');
      await app.done(tester);
    });

    testWidgets('the same item added again meanwhile is joined', (
      tester,
    ) async {
      final app = await cartApp(tester, [
        _shawarma,
        _ful.copyWith(quantity: 2),
      ], page: _menu());
      await _press(tester, _key('cart-remove-1'));
      final carts = app.container.read(cartProvider.notifier);
      await carts.add(shamId, 'مطعم الشام', _ful);
      await tester.pumpAndSettle();
      await _press(tester, _key('cart-undo'));
      expect(
        [for (final line in _cart(app)!.lines) (line.name, line.quantity)],
        [('شاورما دجاج', 1), ('فول', 3)],
      );
      await asked(tester);
      await app.done(tester);
    });

    testWidgets('a phone that cannot keep it says so', (tester) async {
      final store = _FullStore();
      final app = await cartApp(
        tester,
        [_shawarma, _ful],
        page: _menu(),
        device: store,
      );
      store.full = true;
      await _press(tester, cartStep(1, 'less'));
      expect(_names(app), ['شاورما دجاج', 'فول']);
      expect(_key('cart-undo'), findsNothing);
      expect(find.textContaining('تعذّر الحفظ'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      await app.done(tester);
    });

    testWidgets('a screen reader hears what was removed', (tester) async {
      final said = <String>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (message) async {
          final data = (message! as Map)['data'] as Map?;
          if (data?['message'] case final String text) said.add(text);
          return null;
        },
      );
      final app = await cartApp(tester, [_shawarma, _ful], page: _menu());
      await _press(tester, cartStep(1, 'less'));
      expect(said, contains('حذفت فول. يمكنك التراجع.'));
      await asked(tester);
      await app.done(tester);
    });
  });

  group('quick presses', () {
    testWidgets('all count, at once, and one quote is asked', (tester) async {
      final app = await cartApp(tester, [_ful], page: _menu());
      final before = _quotes(app);
      app.server.on(quotePath, [
        _answer([_ful.copyWith(quantity: 5)]),
      ]);
      for (var i = 0; i < 4; i++) {
        await tester.tap(cartStep(0, 'more'));
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(_cart(app)!.lines.single.quantity, 5);
      // 5 × 45 + 20, before any answer.
      expect(_next(tester), 'متابعة، العدد 5، المجموع 245 ₺');
      expect(_quotes(app), before);
      await asked(tester);
      expect(_quotes(app), before + 1);
      expect(_next(tester), 'متابعة، العدد 5، المجموع 245 ₺');
      await app.done(tester);
    });

    testWidgets('a late answer to an old cart is never shown', (tester) async {
      final app = await cartApp(
        tester,
        [_ful],
        page: _menu(),
        rests: false,
        before: (app) => app.server.gate = null,
      );
      final first = app.server.gate = Completer<void>();
      await tester.tap(cartStep(0, 'more'));
      await tester.pump(const Duration(milliseconds: 400));
      app.server.gate = null;
      app.server.on(quotePath, [
        _answer([_ful.copyWith(quantity: 9)]),
      ]);
      for (var i = 0; i < 7; i++) {
        await tester.tap(cartStep(0, 'more'));
        await tester.pump(const Duration(milliseconds: 20));
      }
      first.complete();
      await tester.pump();
      expect(_next(tester), contains('العدد 9'));
      await asked(tester);
      expect(_next(tester), contains('العدد 9'));
      await app.done(tester);
    });

    testWidgets('a code or the currency asks nothing', (tester) async {
      final app = await cartApp(tester, [_shawarma]);
      final before = _quotes(app);
      await app.container.read(cartProvider.notifier).setCode('FOX20');
      await asked(tester);
      expect(_quotes(app), before);
      expect(app.bodyOf(quotePath)['code'], isNull);
      expect(find.text('المجموع قبل الخصم'), findsOneWidget);
      await app.done(tester);
    });
  });

  group('24 hours', () {
    var now = DateTime.utc(2026, 11, 7, 9);
    final clock = [clockProvider.overrideWithValue(() => now)];
    setUp(() => now = DateTime.utc(2026, 11, 7, 9));

    testWidgets('pass while the cart is open', (tester) async {
      final app = await cartApp(tester, [_shawarma], overrides: clock);
      now = now.add(const Duration(hours: 24, minutes: 1));
      await tester.pump(const Duration(hours: 24, minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('انتهت صلاحية سلتك'), findsOneWidget);
      await tester.tap(find.text('تصفّح المطاعم'));
      await tester.pumpAndSettle();
      expect(_path(app), '/');
      await app.done(tester);
    });

    testWidgets('pass in the background', (tester) async {
      final app = await cartApp(tester, [_shawarma], overrides: clock);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(hours: 25));
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('انتهت صلاحية سلتك'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('pass over a line that was removed', (tester) async {
      final app = await cartApp(tester, [_shawarma], overrides: clock);
      await _press(tester, cartStep(0, 'less'));
      now = now.add(const Duration(hours: 25));
      await tester.tap(find.text('تراجع عن الحذف'));
      await tester.pumpAndSettle();
      expect(find.text('انتهت صلاحية سلتك'), findsOneWidget);
      expect(find.text('تراجع عن الحذف'), findsNothing);
      expect(_cart(app), isNull);
      await app.done(tester);
    });
  });

  // CU-9: nothing is added while the order is stopped.
  group('while the order is stopped', () {
    for (final (name, problems, state, stop) in [
      ('closed', [problem('restaurant_closed')], 'closed', false),
      ('busy', [problem('restaurant_closed')], 'busy', false),
      ('paused', [problem('restaurant_closed')], 'paused', false),
      ('holiday', [problem('restaurant_closed')], 'holiday', false),
      ('not here', [problem('not_covered')], 'open', false),
      ('platform', [problem('platform_closed')], 'open', false),
      ('emergency', [problem('emergency_stop')], 'open', true),
      ('unpriced', [problem('captain_pay_unset')], 'open', false),
      ('pressure', [problem('no_captain_nearby')], 'open', false),
    ]) {
      testWidgets('$name: only less, and the item for reading', (tester) async {
        final lines = [_ful.copyWith(quantity: 5), _shawarma];
        final app = await cartApp(
          tester,
          lines,
          page: _menu(),
          quotes: [_answer(lines, state: state, problems: problems)],
          before: (app) {
            if (stop) app.emergencyStop(active: true);
          },
        );
        expect(tester.widget<FoxPress>(cartStep(0, 'more')).onPressed, isNull);
        expect(_key('cart-edit-0'), findsNothing);
        expect(_key('cart-add-more'), findsNothing);
        await _press(tester, cartStep(0, 'less'));
        expect(_cart(app)!.lines.first.quantity, 4);
        await asked(tester);

        await _press(tester, _key('cart-open-0'));
        expect(find.byKey(const Key('item-page')), findsOneWidget);
        expect(tester.widget<FoxButton>(itemAdd).onPressed, isNull);
        await app.done(tester);
      });
    }

    testWidgets('the stop’s own words stand over the cart', (tester) async {
      final lines = [_shawarma];
      final app = await cartApp(
        tester,
        lines,
        quotes: [
          _answer(lines, problems: [problem('emergency_stop')]),
        ],
        before: (app) => app.emergencyStop(active: true),
      );
      expect(_key('emergency-stop'), findsOneWidget);
      expect(find.text('لا يمكن استقبال الطلبات الآن'), findsOneWidget);
      await app.done(tester);
    });
  });

  testWidgets('a line says all of itself, and «تعديل» whose it is', (
    tester,
  ) async {
    final noted = cartLine(
      unitPrice: 18000,
      quantity: 2,
      note: 'بدون ثوم',
      options: const {largeId: 'كبير'},
    );
    final app = await cartApp(tester, [noted], page: _menu());
    final label = tester
        .widget<FoxPress>(_key('cart-open-0'))
        .label
        .replaceAll(RegExp('[\u2066\u2069]'), '');
    expect(label, 'شاورما دجاج، كبير، ملاحظة: بدون ثوم، 180 ₺ للواحد، 360 ₺');
    expect(
      tester.widget<FoxPress>(_key('cart-edit-0')).label,
      'تعديل شاورما دجاج',
    );
    expect(
      tester.widget<FoxPress>(_key('cart-remove-0')).label,
      'احذف شاورما دجاج',
    );
    expect(find.bySemanticsLabel('الكمية 2'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('at 20 no more can be asked for', (tester) async {
    final app = await cartApp(tester, [
      _ful.copyWith(quantity: 20),
    ], page: _menu());
    expect(find.text('الحد 20 للصنف الواحد'), findsOneWidget);
    expect(tester.widget<FoxPress>(cartStep(0, 'more')).onPressed, isNull);
    await app.done(tester);
  });
}
