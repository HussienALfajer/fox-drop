import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/home/again_rail.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

final _again = Key('again-${orderId(1)}');
final _inCart = Key('in-cart-${orderId(1)}');
const _rail = Key('home-again');

const _large = {'id': largeId, 'groupName': 'الحجم', 'name': 'كبير'};

Map<String, Object?> _line(
  int position,
  String itemId,
  String name, {
  int quantity = 1,
  String? note,
  List<Map<String, Object?>> options = const [],
}) => {
  'position': position,
  'itemId': itemId,
  'name': name,
  'quantity': quantity,
  'note': note,
  'options': [
    for (final option in options) {...option, 'priceDelta': '1000'},
  ],
  // Yesterday's price; today it is 60.
  'unitPrice': '4000',
  'lineTotal': '${4000 * quantity}',
  'added': false,
  'quantityBefore': null,
};

/// The past order 1: two large shawarmas, and a falafel that is off today.
Map<String, Object?> _order({bool falafel = false, String? promoCode}) =>
    orderJson(
      id: orderId(1),
      status: 'delivered',
      orderAgain: true,
      promoCode: promoCode,
      lines: [
        _line(
          0,
          shawarmaId,
          'شاورما دجاج',
          quantity: 2,
          note: 'بلا بصل',
          options: const [_large],
        ),
        if (falafel) _line(1, falafelId, 'فلافل'),
      ],
    );

Future<TestApp> _open(
  WidgetTester tester, {
  bool falafel = false,
  void Function(TestApp app)? before,
}) => homeApp(
  tester,
  past: [pastOrder(1)],
  before: (app) {
    answers(app, _order(falafel: falafel, promoCode: 'FOX20'));
    before?.call(app);
  },
);

Cart? _cart(TestApp app) => app.container.read(cartProvider).value?.cart;

Future<void> _press(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await settle(tester);
}

// CU §8.1, §12.3, CU-25: «اطلب مرة أخرى» on the home.
void main() {
  test('says when in days of the city, then the date', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    // 00:30 in the city is still the day before by UTC.
    final now = DateTime.utc(2026, 12, 26, 21, 30);
    String ago(DateTime at) => agoText(l10n, at, now);
    expect(ago(DateTime.utc(2026, 12, 26, 21, 5)), 'اليوم');
    expect(ago(DateTime.utc(2026, 12, 26, 20, 55)), 'أمس');
    expect(ago(DateTime.utc(2026, 12, 25, 12)), 'منذ يومين');
    expect(ago(DateTime.utc(2026, 12, 22, 12)), 'منذ 5 أيام');
    expect(ago(DateTime.utc(2026, 12, 7, 12)), 'منذ 20 يوماً');
    expect(ago(DateTime.utc(2026, 10, 2, 12)), isNot(contains('منذ')));
    // A phone's clock a little behind.
    expect(ago(DateTime.utc(2026, 12, 27, 21, 5)), 'اليوم');
  });

  testWidgets('stands before the categories, under the running order', (
    tester,
  ) async {
    final app = await homeApp(
      tester,
      orders: [orderJson()],
      past: [
        pastOrder(1, items: ['شاورما', 'بطاطا', 'عصير', 'كولا']),
      ],
      before: (app) => app.server.on('/v1/customer/categories', [
        FakeAnswer(200, {
          'categories': [listed(shawarma), listed(grills)],
        }),
      ]),
    );
    final rail = tester.getRect(find.byKey(_rail));
    expect(
      tester.getRect(find.byKey(const Key('order-card-$runningId'))).bottom,
      lessThanOrEqualTo(rail.top),
    );
    expect(tester.getTopLeft(find.text('مشاوي')).dy, greaterThan(rail.bottom));
    expect(find.text('شاورما، بطاطا +2'), findsOneWidget);
    expect(find.textContaining('140 ₺'), findsWidgets);
    await app.done(tester);
  });

  testWidgets('fills the cart at today\'s prices with the notes, without the '
      'code, and stays on the home', (tester) async {
    final app = await _open(tester);
    await _press(tester, _again);
    final cart = _cart(app)!;
    expect(cart.restaurantId, shamId);
    expect(cart.code, isNull);
    final line = cart.lines.single;
    expect(line.unitPrice, '6000');
    expect(line.quantity, 2);
    expect(line.note, 'بلا بصل');
    expect(line.optionIds, [largeId]);
    expect(app.container.read(routerProvider).state.uri.path, '/');
    expect(find.text('في السلة'), findsOneWidget);
    expect(find.byKey(_again), findsNothing);

    // It opens the cart, and is there only while it is true.
    await _press(tester, _inCart);
    expect(app.container.read(routerProvider).state.uri.path, '/cart');
    app.container.read(routerProvider).pop();
    await app.container.read(cartProvider.notifier).clear();
    await settle(tester);
    expect(find.byKey(_inCart), findsNothing);
    expect(find.byKey(_again), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('names what was skipped under the cards', (tester) async {
    final app = await _open(tester, falafel: true);
    await _press(tester, _again);
    expect(_cart(app)!.lines.single.itemId, shawarmaId);
    expect(find.text('لم نضف: فلافل لأنها غير متوفرة'), findsOneWidget);
    expect(find.byKey(_inCart), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('with nothing left to add, the cart is as it was', (
    tester,
  ) async {
    final app = await _open(
      tester,
      before: (app) => answers(
        app,
        orderJson(
          id: orderId(1),
          status: 'delivered',
          orderAgain: true,
          lines: [_line(0, falafelId, 'فلافل')],
        ),
      ),
    );
    await fillCart(app, lines: [cartLine(note: 'قديمة')]);
    await settle(tester);
    await _press(tester, _again);
    // From the same restaurant the question does not name it twice.
    expect(find.text('هل تفرغها وتضع طلبك السابق مكانها؟'), findsOneWidget);
    await _press(tester, const Key('replace-cart'));
    expect(_cart(app)!.lines.single.note, 'قديمة');
    expect(
      find.text('كل أصناف هذا الطلب غير متوفرة الآن، وسلتك كما هي.'),
      findsOneWidget,
    );
    expect(find.byKey(_inCart), findsNothing);
    await app.done(tester);
  });

  testWidgets('asks before another cart is replaced; a refusal changes '
      'nothing and asks the server nothing', (tester) async {
    final app = await _open(tester);
    await fillCart(app, restaurantId: nourId, restaurant: 'مطعم النور');
    await settle(tester);
    final before = _cart(app);
    await _press(tester, _again);
    expect(
      find.text('هل تفرغها وتبدأ سلة جديدة من مطعم الشام؟'),
      findsOneWidget,
    );
    expect(find.text('سلتك فيها صنف واحد من مطعم النور'), findsOneWidget);
    // Over the bar and the cart, not under them.
    expect(find.byKey(const Key('open-cart')).hitTestable(), findsNothing);
    await _press(tester, const Key('keep-cart'));
    expect(_cart(app), same(before));
    expect(app.server.to('/v1/customer/orders/${orderId(1)}'), isEmpty);
    expect(find.byKey(_inCart), findsNothing);

    await _press(tester, _again);
    await _press(tester, const Key('replace-cart'));
    expect(_cart(app)!.restaurantId, shamId);
    expect(find.byKey(_inCart), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a cart filled while it was read is not touched', (tester) async {
    final app = await _open(tester);
    app.server.gate = Completer<void>();
    await tester.tap(find.byKey(_again));
    await tester.pump(const Duration(milliseconds: 300));
    await fillCart(app, restaurantId: nourId, restaurant: 'مطعم النور');
    app.server.gate!.complete();
    app.server.gate = null;
    await settle(tester);
    expect(_cart(app)!.restaurantId, nourId);
    expect(
      find.text('تعذّرت إعادة الطلب، وسلتك كما هي. حاول مرة أخرى.'),
      findsOneWidget,
    );
    expect(find.byKey(_inCart), findsNothing);
    await app.done(tester);
  });

  testWidgets('a restaurant that is gone says so', (tester) async {
    final app = await _open(
      tester,
      before: (app) => app.server.on('/v1/customer/restaurants/$shamId', [
        const FakeAnswer(404, <String, Object?>{}),
      ]),
    );
    await _press(tester, _again);
    expect(find.text('المطعم غير متاح حالياً'), findsOneWidget);
    expect(_cart(app), isNull);
    expect(find.byKey(_again), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('without a connection says so, and works the next time', (
    tester,
  ) async {
    final app = await _open(
      tester,
      before: (app) => app.server.on('/v1/customer/orders/${orderId(1)}', [
        const FakeAnswer.none(),
      ]),
    );
    await _press(tester, _again);
    const failed = 'تعذّرت إعادة الطلب، وسلتك كما هي. حاول مرة أخرى.';
    expect(find.text(failed), findsOneWidget);
    expect(_cart(app), isNull);
    answers(app, _order());
    await _press(tester, _again);
    expect(find.text(failed), findsNothing);
    expect(find.byKey(_inCart), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('«في السلة» and what was said go when the cart is another one', (
    tester,
  ) async {
    final app = await _open(tester, falafel: true);
    await _press(tester, _again);
    const skipped = 'لم نضف: فلافل لأنها غير متوفرة';
    final carts = app.container.read(cartProvider.notifier);
    // More beside it: it is still there.
    await carts.add(shamId, 'مطعم الشام', cartLine(note: 'أخرى'));
    await settle(tester);
    expect(find.byKey(_inCart), findsOneWidget);
    expect(find.text(skipped), findsNothing);
    await carts.remove(0);
    await settle(tester);
    expect(_cart(app)!.lines.single.note, 'أخرى');
    expect(find.byKey(_inCart), findsNothing);
    expect(find.byKey(_again), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('what a press did comes out over the cart and the bar', (
    tester,
  ) async {
    final app = await homeApp(
      tester,
      orders: [orderJson()],
      past: [pastOrder(1)],
      before: (app) => app.server.on('/v1/customer/orders/${orderId(1)}', [
        const FakeAnswer.none(),
      ]),
    );
    await fillCart(app);
    await settle(tester);
    // The cards are in sight, and the place under them is behind the cart.
    await _press(tester, _again);
    await _press(tester, const Key('replace-cart'));
    final note = tester.getRect(
      find.text('تعذّرت إعادة الطلب، وسلتك كما هي. حاول مرة أخرى.'),
    );
    expect(
      note.bottom,
      lessThan(tester.getRect(find.byKey(const Key('open-cart'))).top),
    );
    await app.done(tester);
  });

  testWidgets('with reduced motion nothing moves', (tester) async {
    final app = await homeApp(
      tester,
      still: true,
      past: [pastOrder(1)],
      before: (app) => answers(app, _order(falafel: true)),
    );
    await _press(tester, _again);
    expect(find.text('لم نضف: فلافل لأنها غير متوفرة'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(tester.hasRunningAnimations, isFalse);
    await app.done(tester);
  });

  testWidgets('a second press while it waits sends nothing', (tester) async {
    final app = await _open(tester);
    app.server.gate = Completer<void>();
    await tester.tap(find.byKey(_again));
    await tester.pump(const Duration(milliseconds: 300));
    // «في السلة» is never said before it is true.
    expect(find.text('في السلة'), findsNothing);
    expect(
      tester.widget<FoxButton>(find.byKey(_again)).busyLabel,
      'جارٍ إضافة طلبك إلى السلة',
    );
    await tester.tap(find.byKey(_again), warnIfMissed: false);
    await tester.tap(find.byKey(_again), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    app.server.gate!.complete();
    app.server.gate = null;
    await settle(tester);
    expect(app.server.to('/v1/customer/orders/${orderId(1)}'), hasLength(1));
    expect(app.server.to('/v1/customer/restaurants/$shamId'), hasLength(1));
    await app.done(tester);
  });

  testWidgets('a guest has none, and nothing is asked', (tester) async {
    final app = await homeApp(tester, signedIn: false, past: [pastOrder(1)]);
    expect(find.byKey(_rail), findsNothing);
    expect(app.server.to('/v1/customer/orders'), isEmpty);
    await app.done(tester);
  });

  testWidgets('one card for each restaurant of this home, the newest first', (
    tester,
  ) async {
    final app = await homeApp(
      tester,
      past: [
        for (var n = 1; n <= 20; n++)
          pastOrder(n, placedAt: DateTime.utc(2026, 11, 7, 12 - n ~/ 2, n)),
        pastOrder(
          30,
          restaurantId: nourId,
          restaurant: 'مطعم النور',
          placedAt: DateTime.utc(2026, 11, 8),
        ),
        // Not on this home.
        pastOrder(31, restaurantId: orderId(777), restaurant: 'مطعم بعيد'),
        // CU §12.3: a re-delivery and a running one are not ordered again.
        pastOrder(32, restaurantId: orderId(903), redelivery: true),
        pastOrder(33, restaurantId: orderId(904), active: true),
      ],
    );
    final presses = find.descendant(
      of: find.byKey(_rail),
      matching: find.byType(FoxButton),
    );
    expect(
      [for (final each in presses.evaluate()) each.widget.key],
      [Key('again-${orderId(30)}'), _again],
    );
    await app.done(tester);
  });

  testWidgets('a running order that ends brings its card', (tester) async {
    final app = await homeApp(tester, orders: [orderJson()]);
    expect(find.byKey(_rail), findsNothing);
    ordered(app, [pastOrder(1)]);
    answers(app, orderJson(status: 'delivered', version: 2));
    await scrollHome(tester, -300);
    await settle(tester);
    expect(find.byKey(_again), findsOneWidget);
    await app.done(tester);
  });

  group('the banners (owner, 2026-12-27)', () {
    FakeAnswer home(List<Map<String, Object?>> sections) => homeAnswer(
      [card(shamId, 'مطعم الشام'), card(nourId, 'مطعم النور')],
      sections: sections,
      banners: [
        {
          'id': 'b1',
          'title': 'شاورما الشتاء',
          'imageKey': 'marketing/banners/b1.jpg',
          'target': 'restaurant',
          'restaurantIds': [shamId],
          'categoryId': null,
          'code': null,
        },
      ],
    );
    double top(WidgetTester tester, Key key) =>
        tester.getTopLeft(find.byKey(key)).dy;
    const banners = Key('banners');

    testWidgets('go under the first section while an order runs', (
      tester,
    ) async {
      final app = await homeApp(
        tester,
        size: const Size(390, 1600),
        past: [pastOrder(1)],
        home: home([
          section('banners'),
          section('nearest', ids: [shamId, nourId]),
          section('categories'),
        ]),
      );
      const first = Key('home-section-1');
      expect(top(tester, banners), lessThan(top(tester, _rail)));
      expect(top(tester, _rail), lessThan(top(tester, first)));

      runs(app, [orderJson()]);
      await pullHome(tester);
      await settle(tester);
      expect(find.byKey(banners), findsOneWidget);
      expect(top(tester, _rail), lessThan(top(tester, first)));
      expect(top(tester, first), lessThan(top(tester, banners)));

      runs(app, []);
      await pullHome(tester);
      await settle(tester);
      expect(top(tester, banners), lessThan(top(tester, _rail)));
      await app.done(tester);
    });

    testWidgets('stay where they are without a section to go under', (
      tester,
    ) async {
      final app = await homeApp(
        tester,
        size: const Size(390, 1600),
        orders: [orderJson()],
        home: home([section('banners'), section('categories')]),
      );
      expect(find.byKey(banners), findsOneWidget);
      expect(
        top(tester, banners),
        lessThan(tester.getTopLeft(find.text('مطعم النور')).dy),
      );
      await app.done(tester);
    });
  });
}
