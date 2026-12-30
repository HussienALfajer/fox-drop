// Checkout's movements (D.22d, `MOVES` of the drawing of 2026-12-30): the page
// opens out of the cart's button, which stays in its place, and its parts open
// and close from where they were instead of jumping.
import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/cart/cart_screen.dart';
import 'package:customer/src/checkout/checkout_screen.dart';
import 'package:customer/src/home/rolling_digits.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

/// 195, and 215 with the delivery; 176 with the code.
final _lines = [cartLine(quantity: 3)];
final _codes = [codeJson('FOX20', percentBp: 2000, saves: 3900)];

Map<String, Object?> _quote({
  String? code,
  int discount = 0,
  List<Map<String, Object?>> problems = const [],
  (String, int)? suggested,
  Map<String, int> equivalents = const {},
}) => quoteFor(
  _lines,
  code: code,
  discount: discount,
  problems: problems,
  codes: _codes,
  suggested: suggested,
  equivalents: equivalents,
);

Finder _key(String key) => find.byKey(Key(key));
final _cartFoot = _key('cart-foot');
final _foot = _key('checkout-foot');
final _screen = find.byType(CheckoutScreen);
final _back = _key('page-back');

String _path(TestApp app) => app.container.read(routerProvider).state.uri.path;
void _pop(TestApp app) => app.container.read(routerProvider).pop();

void _answers(TestApp app, Map<String, Object?> quote) =>
    app.server.on(quotePath, [FakeAnswer(200, quote)]);

/// The cart, opened from its restaurant's bar.
Future<TestApp> _cart(
  WidgetTester tester, {
  bool still = false,
  bool saved = true,
  Map<String, Object?>? quote,
}) async {
  final app = await itemApp(
    tester,
    open: null,
    still: still,
    signedIn: true,
    before: (app) {
      app
        ..addresses([if (saved) savedAddress(homeAddressId)])
        ..readyNotes(readyNotes);
      _answers(app, quote ?? _quote());
    },
    cart: (app) => fillCart(app, lines: _lines),
  );
  await tester.tap(_key('open-cart'));
  await tester.pumpAndSettle();
  return app;
}

/// Checkout, opened from the cart.
Future<TestApp> _opened(
  WidgetTester tester, {
  bool still = false,
  bool saved = true,
  Map<String, Object?>? quote,
}) async {
  final app = await _cart(tester, still: still, saved: saved, quote: quote);
  await tester.tap(cartNext);
  await tester.pumpAndSettle();
  return app;
}

/// The first frame after a press.
Future<void> _first(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

/// What [read] gives at 0, 35 and 70% of a movement of [ms], and at its end.
Future<List<T>> _stops<T>(
  WidgetTester tester,
  int ms,
  T Function() read,
) async {
  await _first(tester);
  final stops = [read()];
  for (var i = 0; i < 2; i++) {
    // Frame by frame: an answer that comes in between starts it.
    for (var past = 0; past < ms * 0.35; past += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    stops.add(read());
  }
  await tester.pumpAndSettle();
  return stops..add(read());
}

/// How much of the screen the page's frame takes now.
Rect _frame(WidgetTester tester) => tester
    .widget<ClipRRect>(
      find.ancestor(of: _screen, matching: find.byType(ClipRRect)).first,
    )
    .clipper!
    .getClip(homePhone)
    .outerRect;

double _top(WidgetTester tester, String key) => tester.getRect(_key(key)).top;

ScrollPosition _scroll(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: _key('checkout-page'),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

/// The amount a [RollingDigits] goes to, wherever it is in [where].
List<String> _amounts(WidgetTester tester, Finder where) => [
  for (final digits in tester.widgetList<RollingDigits>(
    find.descendant(of: where, matching: find.byType(RollingDigits)),
  ))
    digits.text,
];

/// The digits that are seen in [where]: more than its amount while they roll.
String _read(WidgetTester tester, Finder where) => tester
    .widgetList<Text>(find.descendant(of: where, matching: find.byType(Text)))
    .map((text) => text.data)
    .join();

/// Each step is between the one before it and the end, and none is skipped.
void _goes(List<double> stops) {
  final up = stops.last > stops.first;
  for (var i = 1; i < 3; i++) {
    expect(
      stops[i],
      up ? greaterThan(stops[i - 1]) : lessThan(stops[i - 1]),
      reason: '$stops',
    );
  }
  expect(stops[1], up ? lessThan(stops[3]) : greaterThan(stops[3]));
}

Future<void> _show(WidgetTester tester, String key) async {
  await tester.ensureVisible(_key(key));
  await tester.pumpAndSettle();
}

void main() {
  group('opening from the cart’s button', () {
    testWidgets('its frame grows out of the foot, and the button stands', (
      tester,
    ) async {
      final app = await _cart(tester);
      final foot = tester.getRect(_cartFoot);
      final button = tester.getRect(cartNext);
      await tester.tap(cartNext);
      final buttons = <Rect>[];
      final frames = await _stops(tester, 520, () {
        buttons.add(tester.getRect(checkoutNext));
        return _frame(tester);
      });
      expect(_path(app), '/checkout');
      expect(frames[0].top, closeTo(foot.top, 4));
      expect(frames[0].left, closeTo(foot.left, 2));
      expect(frames[0].bottom, closeTo(foot.bottom, 2));
      for (var i = 1; i < 3; i++) {
        expect(frames[i].top, lessThan(frames[i - 1].top));
        expect(frames[i].top, greaterThan(0));
      }
      expect(frames[3], Offset.zero & homePhone);
      for (final each in buttons) {
        // Sums of doubles, not a movement.
        expect(each, rectMoreOrLessEquals(button, epsilon: 0.01));
      }
      await app.done(tester);
    });

    testWidgets('its word changes, and the total stays though it is asked '
        'for again', (tester) async {
      final app = await _cart(tester);
      await tester.tap(cartNext);
      await _first(tester);
      expect(_read(tester, checkoutNext), contains('متابعة'));
      for (var i = 0; i < 30; i++) {
        expect(_amounts(tester, checkoutNext), ['215 ₺'], reason: 'frame $i');
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(_read(tester, checkoutNext), 'تأكيد الطلب215 ₺');
      await app.done(tester);
    });

    testWidgets('«تعديل السلة» and «رجوع» go back into it', (tester) async {
      final app = await _opened(tester);
      final foot = tester.getRect(_foot);
      for (final edit in [false, true]) {
        if (edit) {
          await tester.tap(cartNext);
          await tester.pumpAndSettle();
          await _show(tester, 'receipt-items');
          await tester.tap(_key('receipt-items'));
          await tester.pumpAndSettle();
          await _show(tester, 'receipt-edit');
        }
        await tester.tap(edit ? _key('receipt-edit') : _back);
        await _first(tester);
        final tops = <double>[];
        for (var i = 0; i < 3; i++) {
          tops.add(_frame(tester).top);
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(tops[1], greaterThan(tops[0]));
        expect(tops[2], greaterThan(tops[1]));
        expect(tops[2], lessThan(foot.bottom));
        await tester.pumpAndSettle();
        expect(_path(app), '/cart');
        expect(_screen, findsNothing);
        expect(_read(tester, cartNext), contains('متابعة'));
      }
      await app.done(tester);
    });

    testWidgets('going back begins midway through the opening', (tester) async {
      final app = await _cart(tester);
      await tester.tap(cartNext);
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 140));
      final midway = _frame(tester).top;
      expect(midway, greaterThan(0));
      _pop(app);
      await _first(tester);
      expect(_frame(tester).top, closeTo(midway, 24));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_frame(tester).top, greaterThan(midway));
      await tester.pumpAndSettle();
      expect(_screen, findsNothing);
      expect(_cartFoot.hitTestable(), findsOneWidget);
      // It opens again as before.
      await tester.tap(cartNext);
      await tester.pumpAndSettle();
      expect(_path(app), '/checkout');
      await app.done(tester);
    });

    testWidgets('the cart that emptied meanwhile has no button to go back '
        'into', (tester) async {
      final app = await _opened(tester);
      await app.container.read(cartProvider.notifier).clear();
      await tester.pumpAndSettle();
      _pop(app);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();
      expect(_screen, findsNothing);
      expect(find.byType(CartScreen), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('without the button it is there at once', (tester) async {
      final app = await _cart(tester);
      returnTo(app.container.read(routerProvider), '/checkout');
      await _first(tester);
      expect(tester.getRect(_key('checkout-page')).width, homePhone.width);
      expect(
        find.ancestor(of: _screen, matching: find.byType(ClipRRect)),
        findsNothing,
      );
      expect(_read(tester, checkoutNext), isNot(contains('متابعة')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await app.done(tester);
    });
  });

  group('its parts', () {
    testWidgets('a hidden field opens, and what is under it goes down', (
      tester,
    ) async {
      final app = await _opened(tester, saved: false);
      await _show(tester, 'add-recipient');
      final before = _top(tester, 'address-save');
      await tester.tap(_key('add-recipient'));
      final stops = await _stops(
        tester,
        420,
        () => _top(tester, 'address-save'),
      );
      expect(stops[0], closeTo(before, 8));
      _goes(stops);
      // And closes the same way.
      await _show(tester, 'remove-recipient');
      await tester.tap(_key('remove-recipient'));
      _goes(await _stops(tester, 420, () => _top(tester, 'address-save')));
      expect(_key('address-recipient'), findsNothing);
      await app.done(tester);
    });

    testWidgets('a second one while the first still opens', (tester) async {
      final app = await _opened(tester, saved: false);
      await _show(tester, 'add-floor');
      await tester.tap(_key('add-floor'));
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 100));
      final midway = _top(tester, 'address-save');
      await tester.tap(_key('address-save'));
      await _first(tester);
      expect(_top(tester, 'address-save'), closeTo(midway, 12));
      await tester.pumpAndSettle();
      expect(_key('address-floor'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await app.done(tester);
    });

    testWidgets('the form opens with a place that is not saved', (
      tester,
    ) async {
      final app = await _opened(tester, saved: false);
      final whole = _top(tester, 'write-note');
      expect(whole, greaterThan(tester.getRect(_key('address-card')).bottom));
      expect(_key('address-street'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('the note opens while the keyboard rises, and is in sight', (
      tester,
    ) async {
      final app = await _opened(tester);
      final before = _top(tester, 'coupon');
      await tester.tap(_key('write-note'));
      await _first(tester);
      expect(_top(tester, 'coupon'), closeTo(before, 8));
      for (var up = 0.0; up <= 300; up += 30) {
        tester.view.viewInsets = FakeViewPadding(bottom: up);
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();
      final note = tester.getRect(_key('order-note'));
      expect(note.top, greaterThan(0));
      // Its first lines, where the first letters come.
      expect(note.top + 2 * FoxSize.icon, lessThan(homePhone.height - 300));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await app.done(tester);
    });

    testWidgets('what the order is made of opens and closes', (tester) async {
      final app = await _opened(tester);
      await _show(tester, 'receipt-items');
      double height() => tester.getSize(_key('checkout-receipt')).height;
      final closed = height();
      await tester.tap(_key('receipt-items'));
      _goes(await _stops(tester, 420, height));
      await tester.tap(_key('receipt-items'));
      _goes(await _stops(tester, 420, height));
      expect(height(), closed);
      expect(_key('receipt-edit'), findsNothing);
      await app.done(tester);
    });

    testWidgets('the sums open with a currency', (tester) async {
      final app = await _opened(
        tester,
        quote: _quote(equivalents: const {'USD': 1000}),
      );
      await _show(tester, 'pay-in-none');
      double height() => tester.getSize(_key('checkout-receipt')).height;
      await tester.tap(_key('pay-in-USD'));
      _goes(await _stops(tester, 420, height));
      expect(_key('pay-have-exact'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('the card opens with what stops the order, and closes', (
      tester,
    ) async {
      final app = await _opened(tester);
      double top() => _top(tester, 'address-card');
      _answers(app, _quote(problems: [problem('restaurant_closed')]));
      await app.container.read(cartProvider.notifier).setCode('X');
      final card = await _stops(tester, 420, top);
      _goes(card);
      expect(_key('checkout-card'), findsOneWidget);
      _answers(app, _quote());
      await app.container.read(cartProvider.notifier).setCode(null);
      final closed = await _stops(tester, 420, top);
      _goes(closed);
      expect(closed.last, card.first);
      expect(_key('checkout-card'), findsNothing);
      await app.done(tester);
    });

    testWidgets('a code opens its line, and the amounts roll to the new ones', (
      tester,
    ) async {
      final app = await _opened(
        tester,
        quote: _quote(
          suggested: ('FOX20', 3900),
          equivalents: const {'USD': 1000},
        ),
      );
      final rows = _key('pay-in-TRY');
      final receipt = _key('checkout-receipt');
      expect(_amounts(tester, rows), ['215 ₺']);
      _answers(
        app,
        _quote(code: 'FOX20', discount: 3900, equivalents: const {'USD': 810}),
      );
      await _show(tester, 'coupon');
      final high = tester.getSize(receipt).height;
      await tester.tap(_key('coupon-act'));
      // Only the old amount or the new one is ever where they go.
      var rolled = false;
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        for (final where in [checkoutNext, rows, _key('checkout-total')]) {
          for (final amount in _amounts(tester, where)) {
            expect(amount, anyOf('215 ₺', '176 ₺'));
          }
        }
        final seen = _read(tester, checkoutNext);
        if (_amounts(tester, checkoutNext).contains('176 ₺') &&
            seen.contains('5')) {
          rolled = true;
        }
      }
      await tester.pumpAndSettle();
      expect(rolled, isTrue);
      expect(_read(tester, checkoutNext), 'تأكيد الطلب176 ₺');
      expect(_amounts(tester, rows), ['176 ₺']);
      expect(tester.getSize(receipt).height, greaterThan(high));
      await app.done(tester);
    });
  });

  group('what is missing', () {
    /// How far each of [keys] is from where it stands, over the next second.
    Future<Map<String, double>> shakes(
      WidgetTester tester,
      List<String> keys,
    ) async {
      final rest = {
        for (final key in keys) key: tester.getRect(_key(key)).left,
      };
      final far = {for (final key in keys) key: 0.0};
      for (var i = 0; i < 110; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        for (final key in keys) {
          final off = (tester.getRect(_key(key)).left - rest[key]!).abs();
          if (off > far[key]!) far[key] = off;
        }
      }
      await tester.pumpAndSettle();
      for (final key in keys) {
        expect(tester.getRect(_key(key)).left, rest[key]);
      }
      return far;
    }

    testWidgets(
      'the page glides to the first field, and the wrong ones shake',
      (tester) async {
        final app = await _opened(tester, saved: false);
        _scroll(tester).jumpTo(_scroll(tester).maxScrollExtent);
        await tester.pumpAndSettle();
        final from = _scroll(tester).pixels;
        await tester.tap(checkoutNext);
        await _first(tester);
        final pages = <double>[from];
        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(milliseconds: 90));
          pages.add(_scroll(tester).pixels);
        }
        for (var i = 1; i < pages.length; i++) {
          expect(pages[i], lessThan(pages[i - 1]));
        }
        final far = await shakes(tester, [
          'address-street',
          'address-landmark',
        ]);
        expect(far.values, everyElement(inInclusiveRange(2, 6)));
        final field = tester.getRect(_key('address-street'));
        expect(field.top, greaterThan(tester.getRect(_back).bottom));
        expect(field.bottom, lessThan(tester.getRect(_foot).top));
        // Once: what is mended meanwhile does not shake again.
        await tester.enterText(_key('address-street'), 'شارع القلعة');
        expect(
          (await shakes(tester, ['address-landmark'])).values,
          everyElement(0),
        );
        await app.done(tester);
      },
    );

    testWidgets('«راجعها» glides to the card, whose lines shake', (
      tester,
    ) async {
      final app = await _opened(
        tester,
        quote: _quote(
          problems: [problem('terms_pending'), problem('details_missing')],
        ),
      );
      _scroll(tester).jumpTo(_scroll(tester).maxScrollExtent);
      await tester.pumpAndSettle();
      expect(_read(tester, checkoutNext), contains('راجعها'));
      await tester.tap(checkoutNext);
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 90));
      expect(_scroll(tester).pixels, greaterThan(0));
      final far = await shakes(tester, ['checkout-reason-0']);
      expect(far.values.single, inInclusiveRange(2, 5));
      expect(_scroll(tester).pixels, 0);
      await app.done(tester);
    });
  });

  testWidgets('with reduced motion everything is at its end at once', (
    tester,
  ) async {
    final app = await _cart(tester, still: true, saved: false);
    unawaited(app.container.read(routerProvider).push('/checkout'));
    await tester.pumpAndSettle();
    _pop(app);
    await tester.pumpAndSettle();
    await tester.tap(cartNext);
    await _first(tester);
    expect(tester.getRect(_key('checkout-page')).width, homePhone.width);
    expect(
      find.ancestor(of: _screen, matching: find.byType(ClipRRect)),
      findsNothing,
    );
    expect(_read(tester, checkoutNext), isNot(contains('متابعة')));
    await tester.pumpAndSettle();
    await _show(tester, 'add-floor');
    await tester.tap(_key('add-floor'));
    await _first(tester);
    final open = _top(tester, 'address-save');
    await tester.pumpAndSettle();
    expect(_top(tester, 'address-save'), open);
    await tester.tap(checkoutNext);
    await _first(tester);
    await _first(tester);
    final (page, left) = (
      _scroll(tester).pixels,
      tester.getRect(_key('address-street')).left,
    );
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(_scroll(tester).pixels, page);
      expect(tester.getRect(_key('address-street')).left, left);
    }
    expect(find.byType(FoxNote), findsWidgets);
    await app.done(tester);
  });
}
