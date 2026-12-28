import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/fox/fox_head.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

String _ltr(String text) => '\u2066$text\u2069';

final _dock = find.byKey(const Key('cart-dock'));
final _goal = find.byKey(const Key('goal'));
final _fill = find.byKey(const Key('goal-fill'));
final _block = find.byKey(const Key('dock-block'));
final _button = find.byKey(const Key('open-cart'));
final _ember = find.byKey(const Key('ember'));

Finder _more(String id) => find.descendant(
  of: find.byKey(Key('add-$id')),
  matching: find.byKey(const Key('stepper-more')),
);

/// The words of [where], as they are read.
String _words(WidgetTester tester, Finder where) => tester
    .widgetList<RichText>(
      find.descendant(of: where, matching: find.byType(RichText)),
    )
    .map((text) => text.text.toPlainText())
    .join(' ');

FoxFace _face(WidgetTester tester) => tester
    .widget<FoxHead>(find.descendant(of: _dock, matching: find.byType(FoxHead)))
    .face;

double _filled(WidgetTester tester) =>
    tester.getSize(_fill).width /
    tester.getSize(find.byKey(const Key('goal-track'))).width;

/// How large the head is drawn, of what it is laid out at.
double _hop(WidgetTester tester) {
  final head = find.descendant(of: _dock, matching: find.byType(FoxHead));
  return tester.getRect(head).width / tester.getSize(head).width;
}

/// A minimum of 150 and a free delivery from 400; items at 40 and 130.
Map<String, Object?> _page({Map<String, Object?> more = const {}}) => shamPage(
  items: [
    menuItem(shawarmaId, 'حمص', 4000, photoKey: 'menu/items/one.png'),
    menuItem(fulId, 'كباب', 13000),
    for (var i = 0; i < 12; i++) menuItem(orderId(700 + i), 'صنف $i', 1000),
  ],
  more: {'minimumOrder': try_(15000), 'freeDeliveryFrom': try_(40000), ...more},
);

CartLine _worth(int value, {int quantity = 1}) => CartLine(
  itemId: orderId(990),
  name: 'صنف',
  optionIds: const [],
  optionNames: const [],
  quantity: quantity,
  note: null,
  unitPrice: '$value',
  currency: 'TRY',
);

Future<TestApp> _open(
  WidgetTester tester, {
  Map<String, Object?> more = const {},
  int? worth,
  String restaurantId = shamId,
  String restaurant = 'مطعم الشام',
  bool still = false,
}) => itemApp(
  tester,
  open: null,
  still: still,
  page: _page(more: more),
  cart: worth == null
      ? null
      : (app) => fillCart(
          app,
          restaurantId: restaurantId,
          restaurant: restaurant,
          lines: [_worth(worth)],
        ),
);

ScrollPosition _scroll(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const Key('restaurant-page')),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

Map<String, Object?> _state(String state) => {
  'state': {
    'state': state,
    'busyMode': false,
    'until': null,
    'opensAt': null,
    'message': null,
  },
};

void main() {
  // CU §10.2, U41.
  group('what is left', () {
    for (final (name, worth, face, words) in [
      (
        'below the minimum',
        8000,
        FoxFace.smile,
        'أضف ${_ltr('70 ₺')} لتصل إلى الحد الأدنى',
      ),
      (
        'toward the free delivery',
        26500,
        FoxFace.happy,
        'أضف ${_ltr('135 ₺')} لتحصل على توصيل مجاني',
      ),
      (
        'near it',
        36000,
        FoxFace.wink,
        'أضف ${_ltr('40 ₺')} لتحصل على توصيل مجاني',
      ),
      ('reached', 55500, FoxFace.celebrate, 'توصيلك مجاني'),
    ]) {
      testWidgets(name, (tester) async {
        final app = await _open(tester, worth: worth);
        expect(_words(tester, _goal), contains(words));
        expect(_face(tester), face);
        expect(_button.hitTestable(), findsOneWidget);
        await app.done(tester);
      });
    }

    testWidgets('the bar fills by the share of it', (tester) async {
      final app = await _open(tester, worth: 7500);
      expect(_filled(tester), closeTo(0.5, 0.01));
      await fillCart(app, lines: [_worth(12000)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        _filled(tester),
        allOf(greaterThan(0.5), lessThan(0.8)),
        reason: 'on its way',
      );
      await tester.pumpAndSettle();
      expect(_filled(tester), closeTo(0.8, 0.01));
      await app.done(tester);
    });

    testWidgets('nothing once the minimum is reached without a threshold', (
      tester,
    ) async {
      final app = await _open(
        tester,
        worth: 20000,
        more: {'freeDeliveryFrom': null},
      );
      expect(_goal, findsNothing);
      expect(_button.hitTestable(), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('a new face comes with a hop, and never for an amount alone', (
      tester,
    ) async {
      final app = await _open(tester, worth: 26500);
      Future<double> least(int worth) async {
        await fillCart(app, lines: [_worth(worth)]);
        var least = 1.0;
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          final hop = _hop(tester);
          if (hop < least) least = hop;
        }
        await tester.pumpAndSettle();
        return least;
      }

      expect(await least(28000), closeTo(1, 0.001));
      expect(_face(tester), FoxFace.happy);
      expect(await least(45000), lessThan(0.95));
      expect(_face(tester), FoxFace.celebrate);
      await app.done(tester);
    });
  });

  testWidgets('another restaurant\'s cart says whose it is, with no progress', (
    tester,
  ) async {
    final app = await _open(
      tester,
      worth: 8000,
      restaurantId: nourId,
      restaurant: 'مطعم النور',
    );
    expect(find.text('سلة مطعم النور'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^سلة مطعم النور، العدد 1، القيمة ')),
      findsOneWidget,
    );
    expect(_goal, findsNothing);
    await app.done(tester);
  });

  // CU §9.2.
  group('no order can be taken', () {
    for (final (name, more, face, words) in [
      (
        'busy',
        _state('busy'),
        FoxFace.cooking,
        'المطعم مشغول حالياً، جرّب بعد قليل',
      ),
      (
        'paused',
        _state('paused'),
        FoxFace.sorry,
        'المطعم متوقف مؤقتاً، يعود قريباً',
      ),
      ('closed', _state('closed'), FoxFace.asleep, 'مغلق'),
      ('on holiday', _state('holiday'), FoxFace.asleep, 'مغلق'),
      (
        'not here',
        <String, Object?>{'deliversHere': false},
        FoxFace.sorry,
        'هذا المطعم لا يوصل إلى هذا العنوان',
      ),
    ]) {
      for (final worth in [null, 8000]) {
        testWidgets('$name, ${worth == null ? 'without' : 'with'} a cart: '
            'said here only while the page\'s message is away', (tester) async {
          final app = await _open(tester, more: more, worth: worth);
          final page = _scroll(tester);
          final said = find.byKey(const Key('restaurant-state'));
          final bar = tester.getRect(find.byKey(const Key('page-back'))).bottom;
          bool seen() =>
              said.evaluate().isNotEmpty && tester.getRect(said).bottom > bar;
          var away = 0;
          for (var at = 0.0; at < 600; at += 40) {
            page.jumpTo(at);
            await tester.pumpAndSettle();
            // Within the bar's own foot either may be said.
            final edge = said.evaluate().isEmpty
                ? -100.0
                : tester.getRect(said).bottom - bar;
            if (edge > 0 && edge < 16) continue;
            expect(
              _block.hitTestable(),
              seen() ? findsNothing : findsOneWidget,
              reason: 'at $at',
            );
            if (!seen()) away++;
          }
          expect(away, greaterThan(0));
          expect(_words(tester, _block), contains(words));
          expect(_face(tester), face);
          expect(_goal, findsNothing);
          expect(_button, worth == null ? findsNothing : findsOneWidget);
          page.jumpTo(0);
          await tester.pumpAndSettle();
          expect(_block, findsNothing);
          expect(_button, worth == null ? findsNothing : findsOneWidget);
          await app.done(tester);
        });
      }
    }

    testWidgets('the search hides the message, so the bar says it', (
      tester,
    ) async {
      final app = await _open(tester, more: _state('busy'));
      expect(_block, findsNothing);
      await tester.tap(find.byKey(const Key('menu-search-open')));
      await tester.pumpAndSettle();
      expect(_block, findsOneWidget);
      await tester.tap(find.byKey(const Key('menu-search-close')));
      await tester.pumpAndSettle();
      expect(_block, findsNothing);
      await app.done(tester);
    });
  });

  testWidgets('what the bar covers can be scrolled into sight', (tester) async {
    for (final (more, worth) in [
      (const <String, Object?>{}, 8000),
      (_state('busy'), 8000),
      (_state('busy'), null),
    ]) {
      final app = await _open(tester, more: more, worth: worth);
      final page = _scroll(tester);
      // The bar may come with the scroll, and make room for itself.
      for (var i = 0; i < 2; i++) {
        page.jumpTo(page.maxScrollExtent);
        await tester.pumpAndSettle();
      }
      expect(
        tester.getRect(itemRow(orderId(711))).bottom,
        lessThanOrEqualTo(tester.getRect(_dock).top),
      );
      await app.done(tester);
    }
  });

  // The drawing's «أول صنف في السلة» and «إضافة فورية».
  group('the ember', () {
    testWidgets('goes from «+» into the number, which answers once', (
      tester,
    ) async {
      final app = await _open(tester);
      await bringIn(tester, itemRow(fulId, anywhere: true));
      final from = tester.getCenter(_more(fulId));
      await tester.tap(_more(fulId));
      await tester.pump();
      await tester.pump();
      expect(_ember, findsOneWidget);
      // At 0, 35, 70 and 100% of its way.
      expect((tester.getCenter(_ember) - from).distance, lessThan(12));
      final heights = [tester.getCenter(_ember).dy];
      await tester.pump(const Duration(milliseconds: 160));
      heights.add(tester.getCenter(_ember).dy);
      await tester.pump(const Duration(milliseconds: 160));
      heights.add(tester.getCenter(_ember).dy);
      expect(tester.takeException(), isNull);
      final number = find.byKey(const Key('cart-number'));
      await tester.pump(const Duration(milliseconds: 160));
      await tester.pump(const Duration(milliseconds: 16));
      expect(_ember, findsNothing);
      final still = tester.getSize(number).width;
      expect(tester.getRect(number).width, greaterThan(still * 1.02));
      await tester.pumpAndSettle();
      expect(tester.getRect(number).width, moreOrLessEquals(still));
      // It is under its way's end by now.
      expect(heights.last, lessThan(tester.getCenter(number).dy + 1));
      await app.done(tester);
    });

    testWidgets('one for each press', (tester) async {
      final app = await _open(tester);
      await bringIn(tester, itemRow(fulId, anywhere: true));
      await tester.tap(_more(fulId));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(_more(fulId));
      await tester.pump();
      await tester.pump();
      expect(_ember, findsNWidgets(2));
      await tester.pumpAndSettle();
      expect(_ember, findsNothing);
      await app.done(tester);
    });

    testWidgets('from «أضف» on the item\'s page', (tester) async {
      final app = await _open(tester);
      await bringIn(tester, itemRow(shawarmaId, anywhere: true));
      await tester.tap(itemRow(shawarmaId));
      await tester.pumpAndSettle();
      final from = tester.getCenter(itemAdd);
      await tester.tap(itemAdd);
      for (var i = 0; i < 4 && _ember.evaluate().isEmpty; i++) {
        await tester.pump();
      }
      expect(_ember, findsOneWidget);
      expect((tester.getCenter(_ember) - from).distance, lessThan(12));
      await tester.pumpAndSettle();
      expect(_ember, findsNothing);
      expect(_button.hitTestable(), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('goes with the page that is left while it flies', (
      tester,
    ) async {
      final app = await _open(tester);
      await bringIn(tester, itemRow(fulId, anywhere: true));
      await tester.tap(_more(fulId));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_ember, findsOneWidget);
      app.container.read(routerProvider).pop();
      await tester.pump();
      await tester.pump();
      expect(_ember, findsNothing);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await app.done(tester);
    });

    testWidgets('none with reduced motion', (tester) async {
      final app = await _open(tester, still: true);
      await bringIn(tester, itemRow(fulId, anywhere: true));
      await tester.tap(_more(fulId));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_ember, findsNothing);
      }
      expect(_button.hitTestable(), findsOneWidget);
      await app.done(tester);
    });
  });
}
