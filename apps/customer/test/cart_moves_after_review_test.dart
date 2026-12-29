// What the review of D.20c asked of the cart's movements, beside
// cart_moves_test.dart.
import 'package:core_auth/testing.dart';
import 'package:customer/src/cart/cart_screen.dart';
import 'package:customer/src/device.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

Finder _key(String key) => find.byKey(Key(key));
final _screen = find.byType(CartScreen);

/// A frame with what was pressed, and [ms] of its movement.
Future<void> _into(WidgetTester tester, int ms) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pump(Duration(milliseconds: ms));
}

void main() {
  testWidgets('the cart expired meanwhile: the page fades', (tester) async {
    var now = DateTime.utc(2026, 11, 7, 9);
    final lines = [cartLine()];
    final app = await itemApp(
      tester,
      open: null,
      overrides: [clockProvider.overrideWithValue(() => now)],
      before: (app) =>
          app.server.on(quotePath, [FakeAnswer(200, quoteFor(lines))]),
      cart: (app) => fillCart(app, lines: lines),
    );
    await tester.tap(_key('open-cart'));
    await tester.pumpAndSettle();
    now = now.add(const Duration(hours: 24, minutes: 1));
    await tester.pump(const Duration(hours: 24, minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('انتهت صلاحية سلتك'), findsOneWidget);

    app.container.read(routerProvider).pop();
    await _into(tester, 80);
    final fade = tester.widget<FadeTransition>(
      find.ancestor(of: _screen, matching: find.byType(FadeTransition)).first,
    );
    expect(fade.opacity.value, lessThan(1));
    await tester.pumpAndSettle();
    expect(_screen, findsNothing);
    expect(_key('open-cart'), findsNothing);
    expect(tester.takeException(), isNull);
    await app.done(tester);
  });

  testWidgets(
    'from another restaurant, the button begins with its bar’s word',
    (tester) async {
      final lines = [cartLine()];
      final app = await itemApp(
        tester,
        open: null,
        before: (app) =>
            app.server.on(quotePath, [FakeAnswer(200, quoteFor(lines))]),
        cart: (app) => fillCart(
          app,
          restaurantId: nourId,
          restaurant: 'مطعم النور',
          lines: lines,
        ),
      );
      final word = find.descendant(
        of: cartNext,
        matching: find.text('سلة مطعم النور'),
      );
      await tester.tap(_key('open-cart'));
      await _into(tester, 1);
      expect(word, findsOneWidget);
      await tester.pumpAndSettle();
      expect(word, findsNothing);
      app.container.read(routerProvider).pop();
      await _into(tester, 40);
      expect(word, findsOneWidget);
      await tester.pumpAndSettle();
      await app.done(tester);
    },
  );

  testWidgets(
    'a finger that takes the page ends the glide, and nothing shakes',
    (tester) async {
      final lines = [
        for (final note in ['أ', 'ب', 'ج', 'د', 'هـ', 'و', 'ز', 'ح'])
          cartLine(unitPrice: 5000, note: note),
      ];
      final app = await cartApp(
        tester,
        lines,
        quotes: [
          FakeAnswer(
            200,
            quoteFor(
              lines,
              prices: {7: null},
              problems: [problem('item_unavailable', line: 7)],
            ),
          ),
        ],
      );
      final notice = _key('cart-notice-7');
      final across = tester.getCenter(notice).dx;
      await tester.tap(cartNext);
      await _into(tester, 60);
      await tester.drag(_key('cart-page'), const Offset(0, 200));
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.getCenter(notice).dx, across);
      }
      expect(notice.hitTestable(), findsNothing);
      await tester.pumpAndSettle();
      await app.done(tester);
    },
  );

  testWidgets('what folds does not cut the ring of what has the focus', (
    tester,
  ) async {
    final app = await cartApp(tester, [cartLine()]);
    ClipRect fold() => tester.widget<ClipRect>(
      find
          .ancestor(of: _key('cart-card'), matching: find.byType(ClipRect))
          .first,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(fold().clipBehavior, Clip.none);
    await app.done(tester);
  });
}
