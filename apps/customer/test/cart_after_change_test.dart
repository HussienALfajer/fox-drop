// The cart after something round it changed: the delivery place, a phone that
// cannot keep a change, the 24 hours, and what a line's page says without a menu
// (CU §9.2, §10.1; the review of D.20b).
import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart' show GeoPoint;
import 'package:core_storage/core_storage.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/device.dart';
import 'package:customer/src/location/delivery_point.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'support.dart';

final _ful = cartLine(item: fulId, name: 'فول', unitPrice: 4500);
final _tea = cartLine(item: falafelId, name: 'فلافل', unitPrice: 3000);

/// Another delivery place, in a zone or outside them all.
Future<void> _move(
  WidgetTester tester,
  TestApp app, {
  String zone = 'served',
}) async {
  app.server.on('/v1/customer/location', [zoneAnswer(zone)]);
  unawaited(
    app.container
        .read(deliveryPointProvider.notifier)
        .usePin(const GeoPoint(36.59, 37.05)),
  );
  await tester.pumpAndSettle();
  await asked(tester);
}

class _Store extends MemoryDeviceStore {
  bool full = false;
  int deletes = 0;

  @override
  Future<void> write(String key, String value) async {
    if (full && key == 'cart') throw StateError('no room');
    await super.write(key, value);
  }

  @override
  Future<void> delete(String key) async {
    if (key == 'cart') deletes++;
    if (full && key == 'cart') throw StateError('no room');
    await super.delete(key);
  }
}

void main() {
  group('another place', () {
    testWidgets('a failed answer about it says nothing of the one before', (
      tester,
    ) async {
      final app = await cartApp(
        tester,
        [_ful],
        quotes: [
          FakeAnswer(200, quoteFor([_ful], problems: [problem('not_covered')])),
          const FakeAnswer.none(),
        ],
      );
      expect(find.textContaining('لا يوصل إلى هذا العنوان'), findsOneWidget);
      await _move(tester, app);
      expect(find.textContaining('لا يوصل إلى هذا العنوان'), findsNothing);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('the fee of the one before is not shown as its own', (
      tester,
    ) async {
      final app = await cartApp(
        tester,
        [_ful],
        quotes: [
          FakeAnswer(200, quoteFor([_ful], fee: 3300)),
          const FakeAnswer.none(),
        ],
      );
      // Its digits are drawn one by one, and said whole.
      expect(find.bySemanticsLabel(RegExp('33')), findsWidgets);
      await _move(tester, app);
      expect(find.bySemanticsLabel(RegExp('33')), findsNothing);
      await app.done(tester);
    });
  });

  // Seen on the phone (2026-12-30): each way round added a page, and the cart
  // came back with its old answer.
  for (final over in [
    ['/restaurants/$shamId'],
    ['/checkout', '/restaurants/$shamId'],
  ]) {
    testWidgets('from a menu over it, through $over, it comes back', (
      tester,
    ) async {
      final app = await cartApp(tester, [_ful]);
      final router = app.container.read(routerProvider);
      for (final place in over) {
        unawaited(router.push(place));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const Key('open-cart')));
      await tester.pumpAndSettle();
      expect((placeOnTop(router), placeUnder(router)), ('/cart', '/'));
      expect(cartNext.hitTestable(), findsOneWidget);
      await app.done(tester);
    });
  }

  testWidgets('back from the menu it led to, it asks again', (tester) async {
    // Under the minimum, its button is «أضف أصنافاً».
    final app = await cartApp(tester, [_ful]);
    final before = app.server.to(quotePath).length;
    await tester.tap(cartNext);
    await tester.pumpAndSettle();
    expect(app.server.to(quotePath).length, before);
    await tester.tap(find.byKey(const Key('open-cart')));
    await tester.pumpAndSettle();
    await asked(tester);
    expect(app.server.to(quotePath).length, before + 1);
    await app.done(tester);
  });

  group('a line’s page without a menu', () {
    for (final (zone, says) in [
      ('outside_zones', 'خارج منطقة التوصيل حالياً'),
      ('no_restaurants', 'لا توجد مطاعم توصل إلى موقعك حالياً'),
    ]) {
      testWidgets('$zone, says so and not that the item is gone', (
        tester,
      ) async {
        final app = await cartApp(tester, [_ful]);
        await _move(tester, app, zone: zone);
        await tester.tap(find.byKey(const Key('cart-open-0')));
        await tester.pumpAndSettle();
        expect(find.text(says), findsOneWidget);
        expect(find.text('تغيير العنوان'), findsOneWidget);
        await app.done(tester);
      });
    }

    testWidgets('without a place, asks for it', (tester) async {
      final app = await cartApp(tester, [_ful], place: false);
      await tester.tap(find.byKey(const Key('cart-open-0')));
      await tester.pumpAndSettle();
      expect(find.text('تحديد المكان'), findsOneWidget);
      await app.done(tester);
    });
  });

  for (final photo in [true, false]) {
    testWidgets('«+» is pressed to its edge, ${photo ? 'over' : 'without'} '
        'a photo', (tester) async {
      final app = await cartApp(
        tester,
        [_ful],
        page: shamPage(
          items: [
            menuItem(
              fulId,
              'فول',
              4500,
              photoKey: photo ? 'menu/items/two.png' : null,
            ),
          ],
        ),
      );
      final more = tester.getRect(cartStep(0, 'more'));
      await tester.tapAt(more.centerLeft + const Offset(1, 0));
      await tester.pumpAndSettle();
      await asked(tester);
      expect(
        app.container.read(cartProvider).value?.cart?.lines.single.quantity,
        2,
      );
      await app.done(tester);
    });
  }

  testWidgets('a choice gone from a group that may be left is in sight', (
    tester,
  ) async {
    final line = cartLine(options: const {normalId: 'عادي', garlicId: 'ثوم'});
    final app = await cartApp(
      tester,
      [line],
      size: const Size(360, 480),
      quotes: [
        FakeAnswer(
          200,
          quoteFor(
            [line],
            prices: {0: null},
            problems: [
              problem('option_unavailable', line: 0, options: [garlicId]),
            ],
          ),
        ),
      ],
    );
    final fix = find.byKey(const Key('cart-fix-0'));
    await bringIn(tester, fix);
    await tester.tap(fix);
    await tester.pumpAndSettle();
    expect(itemOption(garlicId).hitTestable(), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('«تراجع» that the phone could not keep can be asked again', (
    tester,
  ) async {
    final store = _Store();
    final app = await cartApp(tester, [_ful], device: store);
    final step = cartStep(0, 'less');
    await bringIn(tester, step);
    await tester.tap(step);
    await tester.pumpAndSettle();
    store.full = true;
    await tester.tap(find.text('تراجع عن الحذف'));
    await tester.pumpAndSettle();
    expect(app.container.read(cartProvider).value?.cart, isNull);
    store.full = false;
    await tester.tap(find.text('تراجع عن الحذف'));
    await tester.pumpAndSettle();
    expect(app.container.read(cartProvider).value?.cart?.lines, hasLength(1));
    await tester.pump(const Duration(seconds: 10));
    await app.done(tester);
  });

  group('24 hours', () {
    var now = DateTime.utc(2026, 11, 7, 9);
    final clock = [clockProvider.overrideWithValue(() => now)];
    setUp(() => now = DateTime.utc(2026, 11, 7, 9));

    for (final lines in [
      [_ful],
      [_ful, _tea],
    ]) {
      testWidgets('count from removing, of ${lines.length}', (tester) async {
        final app = await cartApp(tester, lines, overrides: clock);
        now = now.add(const Duration(hours: 23, minutes: 59));
        final step = cartStep(0, 'less');
        await bringIn(tester, step);
        await tester.tap(step);
        await tester.pumpAndSettle();
        now = now.add(const Duration(minutes: 2));
        await tester.tap(
          lines.length == 1
              ? find.text('تراجع عن الحذف')
              : find.byKey(const Key('cart-undo')),
        );
        await tester.pumpAndSettle();
        expect(
          app.container.read(cartProvider).value?.cart?.lines,
          hasLength(lines.length),
        );
        await app.done(tester);
      });
    }

    testWidgets('that cannot be ended are looked at once a minute', (
      tester,
    ) async {
      final store = _Store();
      final app = await cartApp(
        tester,
        [_ful],
        device: store,
        overrides: clock,
      );
      store.full = true;
      now = now.add(const Duration(hours: 25));
      final before = store.deletes;
      await tester.pump(const Duration(hours: 24, seconds: 2));
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // The cart, and the home's bar under it.
      expect(store.deletes - before, 2);
      await app.done(tester);
    });
  });
}
