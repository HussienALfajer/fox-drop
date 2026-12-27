import 'package:customer/src/browsing/all_restaurants.dart';
import 'package:customer/src/browsing/browsing.dart';
import 'package:customer/src/browsing/categories.dart';
import 'package:customer/src/browsing/restaurant_card.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

String _id(int n) => '00000000-0000-4000-8000-0000000000b$n';

/// Open and free, open, open with an offer, free and busy with an offer,
/// paused, closed.
final _cards = [
  card(_id(1), 'الأول', free: true),
  card(_id(2), 'الثاني'),
  card(_id(3), 'الثالث'),
  card(_id(4), 'الرابع', state: 'busy', free: true),
  card(_id(5), 'الخامس', state: 'paused'),
  card(_id(6), 'السادس', state: 'closed', free: true),
];

Future<TestApp> _home(
  WidgetTester tester, {
  List<Map<String, Object?>>? sections,
}) async {
  final app = TestApp()..keepPlace();
  app.server.on('/v1/customer/restaurants', [
    homeAnswer(
      _cards,
      sections:
          sections ??
          [
            section('offers', ids: [_id(3), _id(4)]),
          ],
    ),
  ]);
  await app.pump(tester);
  return app;
}

Future<void> _press(WidgetTester tester, List<String> filters) async {
  for (final filter in filters) {
    await tester.tap(find.byKey(Key('filter-$filter')));
    await tester.pumpAndSettle();
  }
}

/// The restaurants of the list, as its rows say them.
List<int> _rows(WidgetTester tester) => [
  for (final row in tester.widgetList<RestaurantRow>(
    find.descendant(
      of: find.byType(AllRestaurants),
      matching: find.byType(RestaurantRow),
    ),
  ))
    int.parse(row.card.id.substring(row.card.id.length - 1)),
];

String _count(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('restaurants-count'))).data!;

// CU §8.1 «كل المطاعم», §8.2: every restaurant once, and the quick filters over
// the answer already read, which never reorder it.
void main() {
  testWidgets('every restaurant once, in the server\'s order', (tester) async {
    final app = await _home(tester);
    expect(find.text('كل المطاعم'), findsOneWidget);
    expect(_rows(tester), [1, 2, 3, 4, 5, 6]);
    expect(_count(tester), '6 مطاعم توصل إليك');
    await app.done(tester);
  });

  for (final (filters, left) in [
    // A busy and a paused restaurant take no orders (CU §9.2).
    (['open'], [1, 2, 3]),
    (['free'], [1, 4, 6]),
    (['offers'], [3, 4]),
    (['open', 'free'], [1]),
    (['open', 'offers'], [3]),
    (['free', 'offers'], [4]),
    // On and off again.
    (['open', 'open'], [1, 2, 3, 4, 5, 6]),
  ]) {
    testWidgets('${filters.join(' and ')} leaves ${left.length}', (
      tester,
    ) async {
      final app = await _home(tester);
      final asked = app.server.to('/v1/customer/restaurants').length;
      await _press(tester, filters);
      expect(_rows(tester), left);
      expect(_count(tester), switch (left.length) {
        1 => 'مطعم واحد يوصل إليك',
        2 => 'مطعمان يوصلان إليك',
        final n => '$n مطاعم توصل إليك',
      });
      expect(app.server.to('/v1/customer/restaurants'), hasLength(asked));
      await app.done(tester);
    });
  }

  testWidgets('all three leave none: his place, and the way out', (
    tester,
  ) async {
    final app = await _home(tester);
    await _press(tester, ['open', 'free', 'offers']);
    expect(_rows(tester), isEmpty);
    expect(_count(tester), 'لا نتائج');
    expect(find.text('لا يوجد مطعم بهذه التصفية الآن'), findsOneWidget);
    expect(
      tester
          .widget<Fox>(
            find.descendant(
              of: find.byKey(const Key('no-results')),
              matching: find.byType(Fox),
            ),
          )
          .scene,
      FoxScene.noResults,
    );
    await tester.tap(find.text('إزالة التصفية'));
    await tester.pumpAndSettle();
    expect(_rows(tester), hasLength(6));
    await app.done(tester);
  });

  testWidgets('«عروض» is there only with its section', (tester) async {
    final app = await _home(tester, sections: []);
    expect(find.byKey(const Key('filter-open')), findsOneWidget);
    expect(find.byKey(const Key('filter-offers')), findsNothing);
    await app.done(tester);
  });

  test('«عروض» filters nothing without its restaurants', () {
    expect(
      HomeView.empty.shown(const {HomeFilter.open, HomeFilter.offers}),
      const {HomeFilter.open},
    );
  });

  testWidgets('«عروض» that goes while it is on filters nothing', (
    tester,
  ) async {
    final app = await _home(tester);
    await _press(tester, ['offers']);
    expect(_rows(tester), [3, 4]);
    app.server.on('/v1/customer/restaurants', [homeAnswer(_cards)]);
    await pullHome(tester);
    await tester.pumpAndSettle();
    expect(_rows(tester), hasLength(6));
    expect(_count(tester), '6 مطاعم توصل إليك');
    await app.done(tester);
  });
}
