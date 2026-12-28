import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/device.dart';
import 'package:customer/src/fox/order_fox.dart';
import 'package:customer/src/home/dock.dart';
import 'package:customer/src/home/order_card.dart';
import 'package:customer/src/home/rolling_digits.dart';
import 'package:customer/src/orders/order_live.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

const _bar = Key('active-order');
const _bars = Key('active-orders');
const _cart = Key('open-cart');
const _card = Key('order-card-$runningId');

String _label(WidgetTester tester, Key key) =>
    tester.widget<FoxPress>(find.byKey(key)).label;

/// Whether what has [key] is on the screen under a finger.
bool _reached(Key key) => find.byKey(key).hitTestable().evaluate().isNotEmpty;

/// The page shows the order once: its card, or the bar.
void _once(WidgetTester tester, {required bool card}) {
  expect(_reached(_card), card, reason: 'the card');
  expect(_reached(_bar), !card, reason: 'the bar');
}

final _second = orderJson(
  id: otherRunningId,
  restaurantId: nourId,
  restaurant: 'مطعم النور',
  placedAt: '2026-11-07T12:10:00.000Z',
  status: 'accepted',
  promisedAt: '2026-11-07T12:45:00.000Z',
);

// CU §6.1: the running order's thin bar and the cart, over the tabs.
void main() {
  group('the card and the bar', () {
    testWidgets('stand in for each other as the page scrolls', (tester) async {
      final app = await homeApp(tester, orders: [orderJson()]);
      _once(tester, card: true);
      await scrollHome(tester, 600);
      _once(tester, card: false);
      expect(find.text('بانتظار تأكيد المطعم').hitTestable(), findsOneWidget);
      await scrollHome(tester, -600);
      _once(tester, card: true);
      await app.done(tester);
    });

    testWidgets('never leave both or neither for long, wherever it stops', (
      tester,
    ) async {
      final app = await homeApp(tester, orders: [orderJson()]);
      for (var i = 0; i < 12; i++) {
        await scrollHome(tester, 40);
        final seen = app.container.read(orderCardsSeenProvider);
        expect(_reached(_bar), !seen);
        // The card is in sight, at least a part of it under the search.
        final search = tester.getRect(find.byKey(const Key('home-search')));
        final cards = find.byType(OrderCards);
        final bottom = cards.evaluate().isEmpty
            ? 0.0
            : tester.getRect(cards).bottom;
        if (seen) expect(bottom, greaterThan(search.top));
        if (!seen) expect(bottom, lessThan(search.bottom + 40));
      }
      await app.done(tester);
    });

    testWidgets('on the search it is the bar, and it opens the order', (
      tester,
    ) async {
      final app = await homeApp(tester, orders: [orderJson()]);
      await tester.tap(find.byKey(const Key('open-search')));
      await settle(tester);
      expect(_reached(_bar), isTrue);
      await tester.tap(find.byKey(_bar));
      await settle(tester);
      expect(
        app.container.read(routerProvider).state.uri.path,
        '/orders/$runningId',
      );
      app.container.read(routerProvider).pop();
      await settle(tester);
      await tester.tap(find.byKey(const Key('open-home')));
      await settle(tester);
      _once(tester, card: true);
      await tester.tap(find.byKey(const Key('open-account')));
      await settle(tester);
      expect(find.byKey(_bar), findsNothing);
      await app.done(tester);
    });

    testWidgets('a press beside the bar does not reach the page it hides', (
      tester,
    ) async {
      final app = await homeApp(tester, orders: [orderJson()]);
      final page = tester.renderObject(find.byKey(const Key('home-page')));
      bool reaches(Offset at) =>
          tester.hitTestOnBinding(at).path.any((hit) => hit.target == page);
      final line = tester.getRect(find.byType(HomeDock));
      final gap = line.bottomCenter - const Offset(0, 4);
      // Nothing stands there yet: it is the page's.
      expect(reaches(gap), isTrue);
      await scrollHome(tester, 600);
      expect(tester.getRect(find.byKey(_bar)).contains(gap), isFalse);
      expect(reaches(gap), isFalse);
      expect(reaches(line.topCenter - const Offset(0, 40)), isTrue);
      await app.done(tester);
    });

    testWidgets('while the home asks for a place it is the bar', (
      tester,
    ) async {
      final app = TestApp(signedIn: true);
      runs(app, [orderJson()]);
      await app.pump(tester, size: homePhone);
      expect(find.byKey(_card), findsNothing);
      expect(_reached(_bar), isTrue);
      await app.done(tester);
    });

    testWidgets('several are their number, which opens their list', (
      tester,
    ) async {
      final app = await homeApp(tester, orders: [orderJson(), _second]);
      expect(_reached(_bars), isFalse);
      await scrollHome(tester, 600);
      expect(_reached(_bars), isTrue);
      expect(find.text('طلباتك الجارية'), findsOneWidget);
      expect(_label(tester, _bars), contains('2'));
      await tester.tap(find.byKey(_bars));
      await settle(tester);
      expect(
        inOrder(tester, ['بانتظار تأكيد المطعم', 'المطعم يحضّر طلبك']),
        hasLength(2),
      );
      // Titled as the bar that opened it, and each says when it arrives.
      expect(find.text('الطلبات الجارية'), findsNothing);
      expect(find.textContaining('طلبك من مطعم النور · '), findsOneWidget);
      final first = tester.getTopLeft(
        find.byKey(const Key('active-order-$otherRunningId')),
      );
      final last = tester.getTopLeft(
        find.byKey(const Key('active-order-$runningId')),
      );
      expect(first.dy, lessThan(last.dy));

      await tester.tap(find.byKey(const Key('active-order-$runningId')));
      await settle(tester);
      expect(
        app.container.read(routerProvider).state.uri.path,
        '/orders/$runningId',
      );
      await app.done(tester);
    });

    testWidgets('the time stands after a Latin name, read from the right', (
      tester,
    ) async {
      final app = await homeApp(
        tester,
        // The test's letters are wide: room for the time.
        size: const Size(700, 844),
        orders: [
          orderJson(
            restaurant: 'KFC',
            status: 'accepted',
            promisedAt: '2026-11-07T12:45:00.000Z',
          ),
        ],
      );
      await scrollHome(tester, 600);
      final line = find.descendant(
        of: find.byKey(_bar),
        matching: find.textContaining('KFC · '),
      );
      final text = tester.widget<Text>(line).data!;
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: line, matching: find.byType(RichText)),
      );
      double left(String part) => paragraph
          .getBoxesForSelection(
            TextSelection(
              baseOffset: text.indexOf(part),
              extentOffset: text.indexOf(part) + part.length,
            ),
          )
          .first
          .left;
      expect(left('45'), lessThan(left('KFC')));
      await app.done(tester);
    });

    testWidgets('the list closes when the last one ends', (tester) async {
      final app = await homeApp(tester, orders: [orderJson(), _second]);
      await scrollHome(tester, 600);
      await tester.tap(find.byKey(_bars));
      await settle(tester);
      runs(app, []);
      app.container.invalidate(activeOrdersProvider);
      await settle(tester);
      expect(find.byKey(const Key('active-order-$runningId')), findsNothing);
      expect(find.byKey(const Key('home-page')).hitTestable(), findsOneWidget);
      await app.done(tester);
    });
  });

  testWidgets('one that ends as its list closes leaves the home there', (
    tester,
  ) async {
    final app = await homeApp(tester, orders: [orderJson(), _second]);
    await scrollHome(tester, 600);
    await tester.tap(find.byKey(_bars));
    await settle(tester);
    runs(app, []);
    await tester.tap(find.byKey(const Key('active-order-$runningId')));
    await tester.pump(const Duration(milliseconds: 40));
    app.container.invalidate(activeOrdersProvider);
    await settle(tester);
    expect(
      app.container.read(routerProvider).state.uri.path,
      '/orders/$runningId',
    );
    await app.done(tester);
  });

  group('the cart', () {
    testWidgets('is not there while it is empty', (tester) async {
      final app = await homeApp(tester);
      expect(find.byKey(_cart), findsNothing);
      await app.done(tester);
    });

    testWidgets('its numbers follow every change, and it opens it', (
      tester,
    ) async {
      final app = await homeApp(tester);
      await fillCart(
        app,
        lines: [
          cartLine(quantity: 2),
          cartLine(note: 'بلا بصل'),
        ],
      );
      await settle(tester);
      expect(_label(tester, _cart), 'السلة، العدد 3، القيمة 195 ₺');
      expect(
        find.descendant(
          of: find.byKey(_cart),
          matching: find.byWidgetPredicate(
            (widget) => widget is RollingDigits && widget.text == '195 ₺',
          ),
        ),
        findsOneWidget,
      );
      final carts = app.container.read(cartProvider.notifier);
      await carts.setQuantity(0, 1);
      await settle(tester);
      expect(_label(tester, _cart), 'السلة، العدد 2، القيمة 130 ₺');
      await tester.tap(find.byKey(_cart));
      await settle(tester);
      expect(app.container.read(routerProvider).state.uri.path, '/cart');
      app.container.read(routerProvider).pop();
      await carts.clear();
      await settle(tester);
      expect(find.byKey(_cart), findsNothing);
      await app.done(tester);
    });

    testWidgets('goes when its day is over, though nothing touches it', (
      tester,
    ) async {
      var now = DateTime(2026, 12, 27, 12);
      final app = await homeApp(
        tester,
        overrides: [clockProvider.overrideWithValue(() => now)],
      );
      await fillCart(app);
      await settle(tester);
      expect(find.byKey(_cart), findsOneWidget);
      now = now.add(const Duration(hours: 24, minutes: 1));
      await tester.pump(const Duration(hours: 24, minutes: 1));
      await settle(tester);
      expect(find.byKey(_cart), findsNothing);
      expect(app.device.values['cart'], isNull);
      await app.done(tester);
    });

    testWidgets('narrows beside the bar and is wide again without it', (
      tester,
    ) async {
      final app = await homeApp(tester, orders: [orderJson()]);
      await fillCart(app);
      await settle(tester);
      expect(tester.getSize(find.byKey(_cart)).width, 390 - 2 * 16);
      _once(tester, card: true);
      await scrollHome(tester, 600);
      final cart = tester.getRect(find.byKey(_cart));
      final bar = tester.getRect(find.byKey(_bar));
      expect(cart.width, lessThan((390 - 32) * 0.56));
      expect(cart.right, lessThanOrEqualTo(bar.left));
      expect(bar.right, 390 - 16);
      expect(cart.left, 16);
      expect(cart.height, bar.height);
      await app.done(tester);
    });

    testWidgets('takes the head from the bar before the restaurant and the '
        'time', (tester) async {
      final app = await homeApp(
        tester,
        orders: [
          orderJson(status: 'accepted', promisedAt: '2026-11-07T12:45:00.000Z'),
        ],
      );
      await fillCart(app);
      await settle(tester);
      await scrollHome(tester, 600);
      final inBar = find.descendant(
        of: find.byKey(_bar),
        matching: find.byType(Text),
      );
      final shapes = <String>{};
      for (var width = 360.0; width <= 900; width += 12) {
        tester.view.physicalSize =
            Size(width, 844) * tester.view.devicePixelRatio;
        await settle(tester);
        expect(tester.takeException(), isNull);
        final head = find.descendant(
          of: find.byKey(_bar),
          matching: find.byType(OrderHead),
        );
        final words = [
          for (final text in tester.widgetList<Text>(inBar)) text.data!,
        ].join('|');
        shapes.add(
          [
            if (head.evaluate().isNotEmpty) 'head',
            if (words.contains('مطعم الشام')) 'name',
            if (words.contains(' · ')) 'time',
          ].join('+'),
        );
      }
      // From the narrowest: never the head without the name.
      expect(shapes.first, '');
      expect(shapes, contains('name+time'));
      expect(shapes.last, 'head+name+time');
      expect(shapes, isNot(contains('head')));
      await app.done(tester);
    });

    testWidgets('its word stands between the number and the value', (
      tester,
    ) async {
      final app = await homeApp(tester);
      await fillCart(app);
      await settle(tester);
      final word = tester.getRect(
        find.descendant(of: find.byKey(_cart), matching: find.text('السلة')),
      );
      final digits = find.descendant(
        of: find.byKey(_cart),
        matching: find.byType(RollingDigits),
      );
      final number = tester.getRect(digits.first);
      final value = tester.getRect(digits.last);
      // The number's circle is 32 wide; the word is in the middle of the rest.
      final free = (number.center.dx - 16 + value.right) / 2;
      expect(word.center.dx, moreOrLessEquals(free, epsilon: 1));
      await app.done(tester);
    });

    for (final (textScale, orders) in [
      (1.0, [orderJson(status: 'arrived')]),
      (1.3, [orderJson(status: 'arrived')]),
      (1.3, [orderJson(), _second]),
      (1.0, <Map<String, Object?>>[]),
    ]) {
      testWidgets('a long amount fits at 360 wide with ${orders.length} orders '
          'at ${(textScale * 100).round()}%', (tester) async {
        final app = await homeApp(
          tester,
          size: const Size(360, 640),
          textScale: textScale,
          orders: orders,
        );
        await fillCart(
          app,
          lines: [cartLine(quantity: 50, unitPrice: 2499999)],
        );
        await settle(tester);
        await scrollHome(tester, 600);
        expect(tester.takeException(), isNull);
        final cart = tester.getRect(find.byKey(_cart));
        final digits = find.descendant(
          of: find.byKey(_cart),
          matching: find.byType(RollingDigits),
        );
        for (final each in digits.evaluate()) {
          final box = each.renderObject! as RenderBox;
          final at = box.localToGlobal(Offset.zero);
          final end = box.localToGlobal(box.size.bottomRight(Offset.zero));
          // The number of things sits on the bag's corner, a little out.
          expect(cart.inflate(FoxSpace.sm).contains(at), isTrue);
          expect(cart.inflate(FoxSpace.sm).contains(end), isTrue);
        }
        if (orders.isNotEmpty) {
          final bar = tester.getRect(
            find.byKey(orders.length > 1 ? _bars : _bar),
          );
          expect(cart.right, lessThanOrEqualTo(bar.left));
        }
        await app.done(tester);
      });
    }
  });

  testWidgets('rolling digits keep what is beside them in its place', (
    tester,
  ) async {
    const style = TextStyle(fontSize: 20);
    Future<void> show(String text) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(key: Key('before'), width: 10, height: 10),
              RollingDigits(text, style: style),
              const SizedBox(key: Key('after'), width: 10, height: 10),
            ],
          ),
        ),
      ),
    );
    List<Rect> sides() => [
      for (final key in ['before', 'after'])
        tester.getRect(find.byKey(Key(key))),
    ];
    await show('1,190 ₺');
    await tester.pumpAndSettle();
    final at = sides();
    await show('1,825 ₺');
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(sides(), at);
    }
    await tester.pumpAndSettle();
    expect(sides(), at);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('9'), findsNothing);
  });

  testWidgets('the update screen keeps the way to the order (CU §4.2)', (
    tester,
  ) async {
    final app = TestApp(signedIn: true)
      ..platform(updateNeed: 'required', updateMessage: 'حدّث التطبيق');
    runs(app, [orderJson(status: 'accepted', version: 2)]);
    await app.pump(tester);
    expect(find.text('طلبك من مطعم الشام: المطعم يحضّر طلبك'), findsOneWidget);
    await tester.tap(find.byKey(_bar));
    await settle(tester);
    expect(find.byKey(const Key('order-status')), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('without an answer for the orders the page has no gap for them', (
    tester,
  ) async {
    final app = await homeApp(
      tester,
      before: (app) => app.server.on('/v1/customer/orders/active', [
        const FakeAnswer.none(),
      ]),
    );
    expect(find.byType(OrderCards), findsNothing);
    expect(find.byKey(_bar), findsNothing);
    await app.done(tester);
  });
}
