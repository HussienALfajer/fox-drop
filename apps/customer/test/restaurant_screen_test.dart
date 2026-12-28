import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_time/core_time.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/browsing/browse_cache.dart';
import 'package:customer/src/browsing/restaurant_card.dart';
import 'package:customer/src/home/place_panel.dart';
import 'package:customer/src/restaurant/item_row.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

const _path = '/v1/customer/restaurants/$shamId';
String _ltr(String text) => '\u2066$text\u2069';

Finder _key(String key) => find.byKey(Key(key));

Finder _in(String key, String text) =>
    find.descendant(of: _key(key), matching: find.text(text));

Map<String, Object?> _state(
  String state, {
  bool busyMode = false,
  DateTime? until,
  DateTime? opensAt,
  String? message,
}) => {
  'state': {
    'state': state,
    'busyMode': busyMode,
    'until': until?.toIso8601String(),
    'opensAt': opensAt?.toIso8601String(),
    'message': message,
  },
};

/// The page of «مطعم الشام» with [more] of it, on a phone.
Future<TestApp> _open(
  WidgetTester tester, {
  Map<String, Object?> more = const {},
  bool deliversHere = true,
  ServerClock? clock,
  MemoryDeviceStore? device,
  void Function(TestApp app)? before,
}) => itemApp(
  tester,
  device: device,
  open: null,
  page: shamPage(deliversHere: deliversHere, more: more),
  before: before,
  overrides: [if (clock != null) serverClockProvider.overrideWithValue(clock)],
);

ServerClock _at(DateTime now) => ServerClock(deviceNow: () => now);

const _street = GeoPoint(36.5901, 37.0412);

/// Chooses another place in the open panel, on the map.
Future<void> _choosePlace(WidgetTester tester, TestApp app) async {
  expect(find.byType(PlacePanel), findsOneWidget);
  app.server.on('/v1/customer/location', [zoneAnswer('served')]);
  await tester.tap(_key('place-map'));
  await tester.pumpAndSettle();
  app.pinMap.move(const MapCamera(_street, 17));
  await tester.pump();
  await tester.tap(_key('confirm-pin'));
  await tester.pumpAndSettle();
  expect(find.byType(PlacePanel), findsNothing);
}

/// The page as an earlier opening kept it.
MemoryDeviceStore _kept() =>
    MemoryDeviceStore()
      ..values[browsePageKey(shamId)] = BrowseEntry(
        savedAt: DateTime.now().subtract(const Duration(days: 1)),
        accountId: null,
        point: azaz,
        body: shamPage(),
      ).encode();

void main() {
  group('who it is (CU §9.1)', () {
    testWidgets('its name, categories, facts and rules', (tester) async {
      final app = await _open(
        tester,
        more: {'rating': 4.6, 'ratingCount': 128, 'testMode': true},
      );
      expect(find.text('مطعم الشام').hitTestable(), findsOneWidget);
      expect(find.text('تجريبي، شاورما'), findsOneWidget);
      expect(_in('fact-rating', '4.6'), findsOneWidget);
      expect(_in('fact-rating', '128 تقييماً'), findsOneWidget);
      expect(_in('fact-time', '${_ltr('30–40')} د'), findsOneWidget);
      expect(_in('fact-time', 'وقت التوصيل'), findsOneWidget);
      expect(_in('fact-fee', _ltr('10 ₺')), findsOneWidget);
      expect(_in('fact-fee', 'التوصيل'), findsOneWidget);
      expect(_key('fact-minimum'), findsNothing);
      expect(find.text('الحد الأدنى للطلب ${_ltr('100 ₺')}'), findsOneWidget);
      expect(
        find.text('توصيل مجاني للطلبات من ${_ltr('300 ₺')} فأكثر'),
        findsOneWidget,
      );
      expect(_key('restaurant-state'), findsNothing);
      await app.done(tester);
    });

    testWidgets('new, with a free delivery and no minimum', (tester) async {
      final app = await _open(
        tester,
        more: {
          'rating': null,
          'ratingCount': null,
          'deliveryFee': {'fee': try_(0), 'free': true},
          'minimumOrder': null,
        },
      );
      expect(_in('fact-rating', 'جديد'), findsOneWidget);
      expect(_in('fact-rating', 'التقييم'), findsOneWidget);
      expect(_in('fact-fee', 'مجاني'), findsOneWidget);
      expect(find.textContaining('الحد الأدنى'), findsNothing);
      expect(find.textContaining('توصيل مجاني للطلبات'), findsNothing);
      await app.done(tester);
    });

    testWidgets('a fee the server does not know is left out', (tester) async {
      final app = await _open(tester, more: {'deliveryFee': null});
      expect(_key('fact-fee'), findsNothing);
      expect(_key('fact-time'), findsOneWidget);
      await app.done(tester);
    });

    for (final (count, words) in const [
      (1, 'تقييم واحد'),
      (2, 'تقييمان'),
      (5, '5 تقييمات'),
      (11, '11 تقييماً'),
      (100, '100 تقييم'),
    ]) {
      testWidgets('$count ratings', (tester) async {
        final app = await _open(
          tester,
          more: {'rating': 4, 'ratingCount': count},
        );
        expect(_in('fact-rating', '4.0'), findsOneWidget);
        expect(_in('fact-rating', words), findsOneWidget);
        await app.done(tester);
      });
    }
  });

  group('its state (CU §9.2)', () {
    final now = DateTime.utc(2026, 11, 7, 9);
    final states = <(String, Map<String, Object?>, List<String>, bool)>[
      (
        'busy mode',
        _state('open', busyMode: true),
        ['قد يستغرق الطلب وقتاً أطول قليلاً'],
        true,
      ),
      ('busy', _state('busy'), ['المطعم مشغول حالياً، جرّب بعد قليل'], false),
      (
        'paused with an end',
        _state('paused', until: now.add(const Duration(minutes: 25))),
        ['المطعم متوقف مؤقتاً، يعود خلال 25 د'],
        false,
      ),
      (
        'paused by the operations, without an end',
        _state('paused', message: 'انقطعت الكهرباء عن الحي.'),
        ['المطعم متوقف مؤقتاً، يعود قريباً', 'انقطعت الكهرباء عن الحي.'],
        false,
      ),
      (
        'closed',
        _state('closed', opensAt: DateTime.utc(2026, 11, 8, 6)),
        ['مغلق — يفتح الأحد 9:00 ص'],
        false,
      ),
      (
        'on holiday',
        _state(
          'holiday',
          until: DateTime.utc(2027, 1, 2, 9),
          message: 'كل عام وأنتم بخير.',
        ),
        ['مغلق حتى 02/01/2027', 'كل عام وأنتم بخير.'],
        false,
      ),
    ];
    for (final (name, state, words, takesOrders) in states) {
      testWidgets(name, (tester) async {
        final app = await _open(tester, more: state, clock: _at(now));
        for (final word in words) {
          expect(_in('restaurant-state', word), findsOneWidget);
        }
        // No time while no order can be taken; the fee stays.
        expect(_key('fact-time'), takesOrders ? findsOneWidget : findsNothing);
        expect(_key('fact-fee'), findsOneWidget);
        // Its cover and its logo lose their colours when it is closed.
        final grey = name == 'closed' || name == 'on holiday';
        for (final part in ['restaurant-cover', 'restaurant-logo']) {
          final faded = tester.widgetList<Faded>(
            find.descendant(of: _key(part), matching: find.byType(Faded)),
          );
          expect(faded.any((each) => each.closed), grey, reason: part);
        }
        // The menu stays open for reading, and adds nothing.
        await bringIn(tester, itemRow(shawarmaId, anywhere: true));
        await tester.tap(itemRow(shawarmaId));
        await tester.pumpAndSettle();
        expect(
          tester.widget<FoxButton>(itemAdd).onPressed,
          takesOrders ? isNotNull : isNull,
        );
        await app.done(tester);
      });
    }

    testWidgets('it does not deliver here: neither fee nor time, and the way '
        'to another place, which reads the page again', (tester) async {
      final app = await _open(tester, deliversHere: false);
      expect(
        _in('restaurant-state', 'هذا المطعم لا يوصل إلى هذا العنوان'),
        findsOneWidget,
      );
      expect(_key('fact-time'), findsNothing);
      expect(_key('fact-fee'), findsNothing);
      expect(_in('fact-minimum', _ltr('100 ₺')), findsOneWidget);
      // Said once, in the band.
      expect(find.textContaining('الحد الأدنى للطلب'), findsOneWidget);
      expect(find.textContaining('توصيل مجاني للطلبات'), findsNothing);

      app.server.on(_path, [FakeAnswer(200, shamPage())]);
      await tester.tap(_key('restaurant-place'));
      await tester.pumpAndSettle();
      await _choosePlace(tester, app);
      expect(_key('restaurant-state'), findsNothing);
      expect(_key('fact-time'), findsOneWidget);
      expect(_key('fact-fee'), findsOneWidget);
      final asked = app.server.to(_path).last.uri.queryParameters;
      expect(asked['latitude'], '${_street.latitude}');
      await app.done(tester);
    });
  });

  group('the menu (CU §9.3)', () {
    testWidgets('each reason in its place, the window under its title, and an '
        'unavailable item opens', (tester) async {
      final app = await _open(tester);
      expect(_in('item-$shawarmaId', _ltr('50 ₺')), findsOneWidget);
      await bringIn(tester, itemRow(falafelId, anywhere: true));
      expect(_in('item-$falafelId', 'يتوفر غداً'), findsOneWidget);
      await bringIn(tester, itemRow(fulId, anywhere: true));
      expect(_in('item-$fulId', 'متوفر من 6:00 ص'), findsOneWidget);
      expect(find.text('من 6:00 ص إلى 12:00 م'), findsOneWidget);
      await tester.tap(itemRow(fulId));
      await tester.pumpAndSettle();
      expect(tester.widget<FoxButton>(itemAdd).onPressed, isNull);
      await app.done(tester);
    });

    testWidgets('badges, a price that starts from, and a badge this app does '
        'not know', (tester) async {
      final app = await itemApp(
        tester,
        open: null,
        page: shamPage(
          items: [
            menuItem(shawarmaId, 'شاورما', 5000, badge: 'most_ordered'),
            menuItem(falafelId, 'فلافل', 3000, badge: 'chef_choice'),
            menuItem(fulId, 'فول', 4000, fromPrice: try_(4500)),
          ],
        ),
      );
      expect(_in('item-$shawarmaId', 'الأكثر طلباً'), findsOneWidget);
      expect(
        find.descendant(of: itemRow(falafelId), matching: find.byType(ItemTag)),
        findsNothing,
      );
      expect(find.textContaining('chef'), findsNothing);
      await bringIn(tester, itemRow(fulId, anywhere: true));
      expect(_in('item-$fulId', 'من ${_ltr('45 ₺')}'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('photos are asked for only near the screen', (tester) async {
      final app = await itemApp(
        tester,
        open: null,
        page: shamPage(
          items: [
            for (var i = 0; i < 60; i++)
              menuItem(orderId(i), 'صنف $i', 1000, photoKey: 'menu/$i.png'),
          ],
        ),
      );
      bool asked(int i) => app.mediaUrls.any((url) => url.endsWith('/$i.png'));
      expect(asked(0), isTrue);
      expect(asked(59), isFalse);
      // Yet every row has its place.
      expect(find.byType(ItemRow, skipOffstage: false), findsNWidgets(60));
      await bringIn(
        tester,
        find.byKey(Key('item-${orderId(59)}'), skipOffstage: false),
      );
      expect(asked(59), isTrue);
      expect(asked(30), isFalse);
      await app.done(tester);
    });
  });

  group('its sheets', () {
    final schedule = [
      {'weekday': 6, 'opensAt': 600, 'closesAt': 1380},
      {'weekday': 0, 'opensAt': 600, 'closesAt': 840},
      {'weekday': 0, 'opensAt': 1020, 'closesAt': 120},
      {'weekday': 1, 'opensAt': 600, 'closesAt': 1380},
    ];

    testWidgets('the hours: seven days from Saturday, two periods, one over '
        'midnight, a closed day, today by the city, and the description', (
      tester,
    ) async {
      final app = await _open(
        tester,
        more: {'schedule': schedule, 'description': 'مشاوي حلبية منذ 1990.'},
        // Saturday for the phone, Sunday 1:30 in the city.
        clock: _at(DateTime.utc(2026, 11, 7, 22, 30)),
      );
      await tester.tap(_key('opening-hours'));
      await tester.pumpAndSettle();
      expect(
        inOrder(tester, const [
          'الجمعة', 'الخميس', 'الأربعاء', 'الثلاثاء', //
          'الاثنين', 'الأحد', 'السبت',
        ]),
        const [
          'السبت', 'الأحد', 'الاثنين', 'الثلاثاء', //
          'الأربعاء', 'الخميس', 'الجمعة',
        ],
      );
      expect(_in('day-0', '10:00 ص – 2:00 م'), findsOneWidget);
      expect(_in('day-0', '5:00 م – 2:00 ص'), findsOneWidget);
      expect(_in('day-2', 'مغلق طوال اليوم'), findsOneWidget);
      expect(find.byKey(const Key('today')), findsOneWidget);
      expect(
        find.descendant(of: _key('today'), matching: find.text('الأحد')),
        findsOneWidget,
      );
      expect(find.text('مشاوي حلبية منذ 1990.'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('«نفس أسعار المحل» explains, and leads to the report', (
      tester,
    ) async {
      final app = await _open(tester);
      await tester.tap(_key('same-prices'));
      await tester.pumpAndSettle();
      expect(find.textContaining('هي نفس أسعاره في المحل'), findsOneWidget);
      await tester.tap(_key('report-price'));
      await tester.pumpAndSettle();
      expect(find.textContaining('هي نفس أسعاره في المحل'), findsNothing);
      expect(
        app.container.read(routerProvider).state.uri.path,
        isNot('/restaurants/$shamId'),
      );
      await app.done(tester);
    });
  });

  group('before the page and instead of it (CU §4.5)', () {
    testWidgets('it waits with the places of what comes', (tester) async {
      final app = TestApp()..keepPlace();
      app.server.on(_path, [FakeAnswer(200, shamPage())]);
      await app.pump(tester, size: homePhone);
      final gate = app.server.gate = Completer<void>();
      unawaited(
        app.container.read(routerProvider).push('/restaurants/$shamId'),
      );
      await settle(tester);
      expect(find.bySemanticsLabel('جارٍ تحميل القائمة'), findsOneWidget);
      expect(find.byType(FoxBone), findsWidgets);
      expect(_key('page-back').hitTestable(), findsOneWidget);
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(find.byType(FoxBone), findsNothing);
      expect(itemRow(shawarmaId, anywhere: true), findsOneWidget);
      await app.done(tester);
    });

    for (final (name, answer) in const [
      ('no connection', FakeAnswer.none()),
      ('a server\'s error', FakeAnswer(500)),
    ]) {
      testWidgets('$name with nothing kept, then again', (tester) async {
        final app = await _open(
          tester,
          before: (app) => app.server.on(_path, [answer]),
        );
        expect(find.text('تعذّر تحميل قائمة المطعم'), findsOneWidget);
        expect(_key('offline'), findsNothing);
        app.server.on(_path, [FakeAnswer(200, shamPage())]);
        await tester.tap(find.text('إعادة المحاولة'));
        await tester.pumpAndSettle();
        expect(itemRow(shawarmaId, anywhere: true), findsOneWidget);
        await app.done(tester);
      });
    }

    testWidgets('gone at once, with the way to the restaurants', (
      tester,
    ) async {
      final app = await _open(
        tester,
        before: (app) => app.server.on(_path, [
          const FakeAnswer(404, {'error': 'unknown_restaurant'}),
        ]),
      );
      expect(find.text('المطعم غير متاح حالياً'), findsOneWidget);
      await tester.tap(find.text('تصفّح المطاعم'));
      await tester.pumpAndSettle();
      expect(app.container.read(routerProvider).state.uri.path, '/');
      await app.done(tester);
    });

    testWidgets('gone, though it was kept and on the screen', (tester) async {
      final app = TestApp(device: _kept())..keepPlace();
      app.server.on(_path, [
        const FakeAnswer(404, {'error': 'unknown_restaurant'}),
      ]);
      await app.pump(tester, size: homePhone);
      final gate = app.server.gate = Completer<void>();
      unawaited(
        app.container.read(routerProvider).push('/restaurants/$shamId'),
      );
      await settle(tester);
      expect(itemRow(shawarmaId, anywhere: true), findsOneWidget);
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(itemRow(shawarmaId), findsNothing);
      expect(find.text('المطعم غير متاح حالياً'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('no place yet: it asks, and opens by itself', (tester) async {
      final app = TestApp();
      app.server.on(_path, [FakeAnswer(200, shamPage())]);
      await app.pump(tester, size: homePhone);
      unawaited(
        app.container.read(routerProvider).push('/restaurants/$shamId'),
      );
      await tester.pumpAndSettle();
      expect(find.text('أين نوصل طلبك؟').hitTestable(), findsOneWidget);
      expect(app.server.to(_path), isEmpty);
      await tester.tap(find.text('تحديد المكان').hitTestable());
      await tester.pumpAndSettle();
      await _choosePlace(tester, app);
      expect(itemRow(shawarmaId, anywhere: true), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('kept, without a connection, with the way to try again', (
      tester,
    ) async {
      final app = await _open(
        tester,
        device: _kept(),
        before: (app) => app.server.on(_path, [const FakeAnswer.none()]),
      );
      expect(_key('offline'), findsOneWidget);
      expect(itemRow(shawarmaId, anywhere: true), findsOneWidget);

      // The strip and the page stay while it tries.
      final gate = app.server.gate = Completer<void>();
      await tester.tap(_key('offline-retry'));
      await settle(tester);
      expect(_key('offline'), findsOneWidget);
      expect(itemRow(shawarmaId, anywhere: true), findsOneWidget);
      app.server.on(_path, [FakeAnswer(200, shamPage())]);
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(_key('offline'), findsNothing);
      expect(itemRow(shawarmaId, anywhere: true), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('the stop stands before no connection, one at a time', (
      tester,
    ) async {
      final app = await _open(
        tester,
        device: _kept(),
        before: (app) => app
          ..server.on(_path, [const FakeAnswer.none()])
          ..emergencyStop(active: true, browseMessage: 'نتوقف قليلاً ونعود'),
      );
      expect(find.text('نتوقف قليلاً ونعود').hitTestable(), findsOneWidget);
      expect(_key('offline'), findsNothing);
      // Browsing goes on under it.
      expect(itemRow(shawarmaId, anywhere: true), findsOneWidget);
      await app.done(tester);
    });
  });

  testWidgets(
    'the name and the ground come to the top bar as the page goes up',
    (tester) async {
      final app = await _open(tester);
      final name = _key('restaurant-top-name');
      double ink() => tester.widget<Text>(name).style!.color!.a;
      expect(ink(), 0);
      await bringIn(tester, itemRow(fulId, anywhere: true));
      expect(ink(), 1);
      expect(_key('menu-search-open').hitTestable(), findsOneWidget);
      expect(_key('heart-$shamId').hitTestable(), findsOneWidget);
      await app.done(tester);
    },
  );

  testWidgets('the cart floats over the page, whosever it is', (tester) async {
    final app = await _open(tester);
    expect(_key('open-cart'), findsNothing);
    await fillCart(app, restaurantId: nourId, restaurant: 'مطعم النور');
    await tester.pumpAndSettle();
    expect(_key('open-cart').hitTestable(), findsOneWidget);
    // The last row can be brought clear of it.
    final page = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: _key('restaurant-page'),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    page.jumpTo(page.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(itemRow(fulId)).bottom,
      lessThanOrEqualTo(tester.getRect(_key('open-cart')).top),
    );
    await tester.tap(_key('open-cart'));
    await tester.pumpAndSettle();
    expect(app.container.read(routerProvider).state.uri.path, '/cart');
    await app.done(tester);
  });
}
