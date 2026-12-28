import 'package:core_auth/testing.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/browsing/browsing.dart';
import 'package:customer/src/browsing/home_section.dart';
import 'package:customer/src/media.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 11, 7, 12);

  RestaurantState state(
    String s, {
    bool busyMode = false,
    DateTime? until,
    DateTime? opensAt,
    String? message,
  }) => RestaurantState(
    state: s,
    busyMode: busyMode,
    until: until,
    opensAt: opensAt,
    message: message,
  );

  test('the state messages of CU §9.2', () {
    expect(restaurantStateText(l10n, state('open'), now), isNull);
    expect(
      restaurantStateText(l10n, state('open', busyMode: true), now),
      'قد يستغرق الطلب وقتاً أطول قليلاً',
    );
    expect(
      restaurantStateText(l10n, state('busy'), now),
      'المطعم مشغول حالياً، جرّب بعد قليل',
    );
    expect(
      restaurantStateText(
        l10n,
        state(
          'paused',
          until: now.add(const Duration(minutes: 29, seconds: 30)),
        ),
        now,
      ),
      'المطعم متوقف مؤقتاً، يعود خلال 30 د',
    );
    expect(
      restaurantStateText(l10n, state('paused', message: 'صيانة المطبخ'), now),
      'المطعم متوقف مؤقتاً، يعود قريباً\nصيانة المطبخ',
    );
    expect(
      restaurantStateText(
        l10n,
        state('closed', opensAt: DateTime.utc(2026, 11, 8, 6)),
        now,
      ),
      'مغلق — يفتح الأحد 9:00 ص',
    );
    expect(
      restaurantStateText(
        l10n,
        state(
          'holiday',
          until: DateTime.utc(2026, 11, 9, 21),
          message: 'عطلة العيد',
        ),
        now,
      ),
      'مغلق حتى 10/11/2026\nعطلة العيد',
    );
    expect(state('busy').takesOrders, isFalse);
    expect(state('open', busyMode: true).takesOrders, isTrue);
  });

  testWidgets('lists the restaurants that deliver to the point', (
    tester,
  ) async {
    final app = await browsingApp(tester);

    final list = app.server.to('/v1/customer/restaurants').single;
    expect(list.uri.queryParameters, {
      'latitude': '${azaz.latitude}',
      'longitude': '${azaz.longitude}',
      'home': 'true',
    });
    expect(find.text('مطعم الشام'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'مطعم الشام، شاورما، جديد، \u206630–40\u2069 د، توصيل \u206610 ₺\u2069',
      ),
      findsOneWidget,
    );
    // Closed last, faded, with when it opens (CU §8.2).
    expect(
      find.bySemanticsLabel(
        'مطعم النور، شاورما، جديد، \u206630–40\u2069 د، '
        'توصيل \u206610 ₺\u2069، مغلق — يفتح الأحد 9:00 ص',
      ),
      findsOneWidget,
    );
    expect(inOrder(tester, ['مطعم النور', 'مطعم الشام']), [
      'مطعم الشام',
      'مطعم النور',
    ]);
    expect(
      find.descendant(
        of: find.byKey(const Key('restaurant-$nourId')),
        matching: find.byType(ColorFiltered),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('restaurant-$shamId')),
        matching: find.byType(ColorFiltered),
      ),
      findsNothing,
    );
  });

  testWidgets('the home shows the sections in the panel\'s order (CU §8.1)', (
    tester,
  ) async {
    const grills = '00000000-0000-4000-8000-0000000000c2';
    final app = await browsingApp(
      tester,
      before: (app) {
        app.server.on('/v1/customer/categories', [
          const FakeAnswer(200, {
            'categories': [
              {'id': grills, 'name': 'مشاوي', 'imageKey': null},
            ],
          }),
        ]);
        app.server.on('/v1/customer/restaurants', [
          FakeAnswer(200, {
            'restaurants': [
              card(shamId, 'مطعم الشام'),
              card(nourId, 'مطعم النور', state: 'closed'),
            ],
            'sections': [
              {
                'kind': 'custom',
                'title': 'أفضل شاورما في أعزاز',
                'restaurantIds': [nourId],
              },
              {'kind': 'banners', 'title': null, 'restaurantIds': <Object?>[]},
              {
                'kind': 'categories',
                'title': null,
                'restaurantIds': <Object?>[],
              },
              {
                'kind': 'nearest',
                'title': null,
                'restaurantIds': [shamId, nourId],
              },
              // A restaurant the answer has no card for is left out.
              {
                'kind': 'offers',
                'title': null,
                'restaurantIds': ['00000000-0000-4000-8000-0000000000ff'],
              },
            ],
          }),
        ]);
      },
    );
    final custom = find.byKey(const Key('home-section-0'));
    final nearest = find.byKey(const Key('home-section-3'));
    expect(
      find.descendant(of: custom, matching: find.text('أفضل شاورما في أعزاز')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: custom, matching: find.text('مطعم النور')),
      findsOneWidget,
    );
    // The admin's title stands alone; a built-in one has its line.
    expect(find.text('أقرب المطاعم إلى مكان التوصيل'), findsOneWidget);
    expect(
      find.descendant(of: nearest, matching: find.text('الأقرب إليك')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: nearest, matching: find.text('مطعم الشام')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('category-$grills')), findsOneWidget);
    expect(find.text('العروض'), findsNothing);
    // The custom section, then the categories, then «الأقرب إليك».
    double top(Finder finder) => tester.getTopLeft(finder.first).dy;
    expect(top(custom) < top(find.byKey(const Key('categories'))), isTrue);
    expect(top(find.byKey(const Key('categories'))) < top(nearest), isTrue);

    // A pull reads the home again.
    final before = app.server.to('/v1/customer/restaurants').length;
    await pullHome(tester);
    await tester.pumpAndSettle();
    expect(app.server.to('/v1/customer/restaurants').length, before + 1);
  });

  // CU §19 item 7: closed last and faded, in a section too.
  testWidgets(
    'a section keeps the server\'s order, and «عرض الكل» opens all of '
    'it when there is more',
    (tester) async {
      const thirdId = '00000000-0000-4000-8000-0000000000b3';
      final app = await browsingApp(
        tester,
        before: (app) => app.server.on('/v1/customer/restaurants', [
          homeAnswer(
            [
              card(shamId, 'مطعم الشام', free: true, rating: 4.75),
              card(thirdId, 'مطعم الورد', state: 'busy'),
              card(
                nourId,
                'مطعم النور',
                state: 'closed',
                opensAt: DateTime.utc(2026, 11, 8, 6).toIso8601String(),
              ),
            ],
            sections: [
              section('nearest', ids: [shamId, thirdId, nourId]),
              section('offers', ids: [shamId, thirdId]),
            ],
          ),
        ]),
      );
      Finder card_(String id) => find.byKey(Key('card-$id'));
      double start(String id) => tester.getTopRight(card_(id).first).dx;
      expect(start(shamId) > start(thirdId), isTrue);
      expect(start(thirdId) > start(nourId), isTrue);
      Finder inside(String id, Finder what) =>
          find.descendant(of: card_(id).first, matching: what);
      // Open: the estimate on the photo and the fee. Not open: its state alone.
      expect(inside(shamId, find.text('4.8')), findsOneWidget);
      expect(inside(shamId, find.text('توصيل مجاني')), findsOneWidget);
      expect(inside(shamId, find.text('\u206630–40\u2069 د')), findsOneWidget);
      expect(inside(thirdId, find.text('مشغول')), findsOneWidget);
      expect(inside(thirdId, find.byType(ColorFiltered)), findsNothing);
      expect(
        inside(nourId, find.text('مغلق — يفتح الأحد 9:00 ص')),
        findsOneWidget,
      );
      expect(inside(nourId, find.byType(ColorFiltered)), findsNWidgets(2));
      expect(inside(nourId, find.text('\u206630–40\u2069 د')), findsNothing);

      // Two restaurants are all there already.
      expect(find.text('عرض الكل'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('عرض الكل: الأقرب إليك'));
      await tester.pumpAndSettle();
      expect(find.byType(SectionScreen), findsOneWidget);
      expect(find.text('الأقرب إليك'), findsOneWidget);
      expect(inOrder(tester, ['مطعم النور', 'مطعم الورد', 'مطعم الشام']), [
        'مطعم الشام',
        'مطعم الورد',
        'مطعم النور',
      ]);
      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pumpAndSettle();
      expect(find.byType(SectionScreen), findsNothing);
      expect(find.text('كل المطاعم'), findsOneWidget);
      await app.done(tester);
    },
  );

  testWidgets('marks a restaurant in test mode «تجريبي» (CU §8.2)', (
    tester,
  ) async {
    await browsingApp(
      tester,
      signedIn: true,
      before: (app) => app.server.on('/v1/customer/restaurants', [
        FakeAnswer(200, {
          'restaurants': [
            card(
              '00000000-0000-4000-8000-0000000000b9',
              'مطعم التجربة',
              testMode: true,
            ),
          ],
        }),
      ]),
    );
    expect(find.text('تجريبي، شاورما'), findsOneWidget);
  });

  testWidgets('a restaurant page shows its menu and availability', (
    tester,
  ) async {
    await browsingApp(tester);
    await openSham(tester);

    expect(find.text('الحد الأدنى للطلب 100 ₺'), findsOneWidget);
    expect(find.text('توصيل مجاني للطلبات من 300 ₺ فأكثر'), findsOneWidget);
    expect(find.text('50 ₺'), findsOneWidget);
    expect(find.text('30 ₺\nيتوفر غداً'), findsOneWidget);
    expect(find.text('40 ₺\nمتوفر من 6:00 ص'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('menu-search')), 'فول');
    await tester.pumpAndSettle();
    expect(find.text('شاورما دجاج'), findsNothing);
    expect(find.byKey(const Key('item-$fulId')), findsOneWidget);

    await tester.tap(find.text('أوقات العمل'));
    await tester.pumpAndSettle();
    expect(find.text('10:00 ص – 11:00 م'), findsOneWidget);
  });

  test('an image is asked at the smallest width that fills it (CU §4.5)', () {
    expect(mediaWidth(56), 160);
    expect(mediaWidth(161), 320);
    expect(mediaWidth(1080), 1280);
    expect(mediaWidth(3000), 1280);
    expect(
      mediaUrl('https://api.test/media', 'menu/items/a.jpg', 300),
      'https://api.test/media/_/w320/plain/menu/items/a.jpg',
    );
  });

  testWidgets('a restaurant page shows its cover, logo and item photos', (
    tester,
  ) async {
    final page = shamPage();
    page['logoKey'] = 'restaurants/logos/sham.png';
    page['coverKey'] = 'restaurants/covers/sham.png';
    final category = (page['menu']! as List<Object?>).first!;
    final items = (category as Map<String, Object?>)['items']! as List<Object?>;
    (items.first! as Map<String, Object?>)['photoKey'] = 'menu/items/one.png';
    final app = await browsingApp(tester, page: page);
    await openSham(tester);

    // The test phone is 800 pixels wide: the cover takes the 1280 preset,
    // the 56 and 64 pixel logo and photo the 160 one.
    expect(
      app.mediaUrls,
      containsAll([
        'https://api.test/media/_/w1280/plain/restaurants/covers/sham.png',
        'https://api.test/media/_/w160/plain/restaurants/logos/sham.png',
        'https://api.test/media/_/w160/plain/menu/items/one.png',
      ]),
    );
    expect(find.bySemanticsLabel('مطعم الشام'), findsWidgets);
  });

  testWidgets('a closed restaurant keeps its menu with the add button off', (
    tester,
  ) async {
    await browsingApp(tester, page: shamPage(state: 'busy'));
    await openSham(tester);
    expect(find.text('المطعم مشغول حالياً، جرّب بعد قليل'), findsOneWidget);

    await tester.tap(find.text('شاورما دجاج'));
    await tester.pumpAndSettle();
    expect(tester.widget<FoxButton>(itemAdd).onPressed, isNull);
  });

  testWidgets('an unavailable item opens for reading (CU §9.3)', (
    tester,
  ) async {
    await browsingApp(tester);
    await openSham(tester);
    await tester.tap(find.text('فلافل'));
    await tester.pumpAndSettle();
    expect(tester.widget<FoxButton>(itemAdd).onPressed, isNull);
    expect(find.text('يتوفر غداً').hitTestable(), findsOneWidget);
  });

  // CU §4.7, §6.2 item 2: browsing goes on with the stop's message.
  testWidgets('an emergency stop shows its browsing message', (tester) async {
    final app = await browsingApp(
      tester,
      before: (app) =>
          app.emergencyStop(active: true, browseMessage: 'نتوقف قليلاً ونعود'),
    );
    expect(find.text('نتوقف قليلاً ونعود'), findsOneWidget);
    expect(find.text('مطعم الشام'), findsOneWidget);
    expect(
      app.server.to('/v1/customer/emergency-stop').last.uri.queryParameters,
      {'latitude': '${azaz.latitude}', 'longitude': '${azaz.longitude}'},
    );
    await openSham(tester);
    expect(find.text('نتوقف قليلاً ونعود'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a row of cards is higher only for a state\'s badge', (
    tester,
  ) async {
    Future<double> height(String state) async {
      final app = TestApp()..keepPlace();
      app.server.on('/v1/customer/restaurants', [
        homeAnswer(
          [
            card(shamId, 'مطعم الشام'),
            card(nourId, 'مطعم النور', state: state),
          ],
          sections: [
            section('nearest', ids: [shamId, nourId]),
          ],
        ),
      ]);
      await app.pump(tester, size: const Size(390, 844));
      final sham = tester.getSize(find.byKey(const Key('card-$shamId')));
      expect(tester.getSize(find.byKey(const Key('card-$nourId'))), sham);
      await app.done(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      return sham.height;
    }

    expect(await height('busy'), greaterThan(await height('open') + 5));
  });
}
