import 'dart:async';

import 'package:core_api/core_api.dart';
import 'package:core_auth/testing.dart';
import 'package:customer/src/browsing/browsing.dart';
import 'package:customer/src/browsing/categories.dart';
import 'package:customer/src/browsing/category_row.dart';
import 'package:customer/src/food/food_art.dart';
import 'package:customer/src/home/header.dart';
import 'package:customer/src/media_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

const _roseId = '00000000-0000-4000-8000-0000000000b3';

Future<TestApp> _home(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  bool still = false,
  Completer<void>? categories,
  void Function(TestApp app)? before,
}) async {
  if (still) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }
  final app = TestApp(
    overrides: [
      if (categories != null)
        categoriesProvider.overrideWith((ref) async* {
          await categories.future;
          yield [
            // Short, since the tests' letters are wide: a name of one line.
            Category(
              (category) => category
                ..id = shawarmaId
                ..name = 'فول',
            ),
          ];
        }),
    ],
  )..keepPlace();
  app.server
    ..on('/v1/customer/categories', [
      FakeAnswer(200, {
        'categories': [
          listed(shawarma, drawing: 'shawarma'),
          listed(grills, imageKey: 'categories/grills.jpg'),
          listed(juices, drawing: 'a drawing of a later version'),
        ],
      }),
    ])
    ..on('/v1/customer/restaurants', [
      homeAnswer(
        [
          card(shamId, 'مطعم الشام'),
          card(_roseId, 'مطعم الورد', categories: [grills, shawarma]),
          card(nourId, 'مطعم النور', state: 'closed', categories: [grills]),
        ],
        sections: [
          section('categories'),
          section('nearest', ids: [shamId, _roseId, nourId]),
        ],
      ),
    ]);
  before?.call(app);
  await app.pump(tester, size: size, settle: categories == null);
  return app;
}

Future<void> _choose(WidgetTester tester, String? id) async {
  await tester.tap(find.byKey(Key('category-${id ?? 'all'}')));
  await tester.pumpAndSettle();
}

/// The phone's own back.
Future<void> _back(WidgetTester tester) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
    (_) {},
  );
  await tester.pumpAndSettle();
}

Finder _row(String id) => find.byKey(Key('restaurant-$id'));
final _section = find.text('الأقرب إليك');

bool _chosen(WidgetTester tester, String key) =>
    tester
        .getSemantics(find.byKey(Key(key)))
        .flagsCollection
        .isSelected
        .toBoolOrNull() ??
    false;

// CU §8.1, §8.2 (D.18d): a category filters the home in place.
void main() {
  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('what is under the row does not move when its answer comes, at '
        '${size.width.toInt()}', (tester) async {
      final answer = Completer<void>();
      final app = await _home(tester, size: size, categories: answer);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('categories')), findsNothing);
      final waits = tester.getTopLeft(_section).dy;
      answer.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('categories')), findsOneWidget);
      expect(tester.getTopLeft(_section).dy, moreOrLessEquals(waits));
      await app.done(tester);
    });
  }

  final all = shawarma['id']!;
  final grill = grills['id']!;
  final juice = juices['id']!;

  testWidgets('a press leaves its restaurants under its name and their number, '
      'in the server\'s order', (tester) async {
    final app = await _home(tester);
    expect(_chosen(tester, 'category-all'), isTrue);
    expect(_section, findsOneWidget);
    final asked = app.server.to('/v1/customer/restaurants').length;

    await _choose(tester, grill);
    expect(_chosen(tester, 'category-$grill'), isTrue);
    expect(_chosen(tester, 'category-all'), isFalse);
    expect(_section, findsNothing);
    expect(find.text('كل المطاعم'), findsNothing);
    expect(find.text('مطعمان يوصلان إليك'), findsOneWidget);
    expect(_row(shamId), findsNothing);
    // Closed last (CU §19 item 7).
    expect(
      tester.getTopLeft(_row(_roseId)).dy < tester.getTopLeft(_row(nourId)).dy,
      isTrue,
    );
    // Over the answer already read.
    expect(app.server.to('/v1/customer/restaurants'), hasLength(asked));
    await app.done(tester);
  });

  testWidgets('the row holds under the search, however short the list is', (
    tester,
  ) async {
    final app = await _home(tester);
    await _choose(tester, grill);
    final header = tester.getRect(find.byType(HomeHeader));
    expect(
      tester.getTopLeft(find.byType(CategoryRow)).dy,
      moreOrLessEquals(header.bottom, epsilon: 0.5),
    );
    await tester.drag(
      find.byKey(const Key('home-page')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(CategoryRow)).dy,
      moreOrLessEquals(header.bottom, epsilon: 0.5),
    );
    await app.done(tester);
  });

  for (final (name, leave) in <(String, Future<void> Function(WidgetTester))>[
    ('«الكل»', (tester) => _choose(tester, null)),
    ('the same category again', (tester) => _choose(tester, grills['id'])),
    ('the phone\'s back', _back),
    (
      '«الرئيسية»',
      (tester) async {
        await tester.tap(find.byKey(const Key('open-home')));
        await tester.pumpAndSettle();
      },
    ),
  ]) {
    testWidgets('$name goes back to every restaurant, with no filter left', (
      tester,
    ) async {
      final app = await _home(tester);
      await _choose(tester, grill);
      await tester.tap(find.byKey(const Key('filter-open')));
      await tester.pumpAndSettle();
      expect(find.text('مطعم واحد يوصل إليك'), findsOneWidget);

      await leave(tester);
      expect(_chosen(tester, 'category-all'), isTrue);
      expect(app.container.read(chosenCategoryProvider), isNull);
      expect(app.container.read(homeFiltersProvider), isEmpty);
      expect(_section, findsOneWidget);
      await app.done(tester);
    });
  }

  testWidgets('back from it leaves the row where it is, then the scenery and '
      'the place are over the top of the page', (tester) async {
    final app = await _home(tester);
    final pill = find.byKey(const Key('place-pill'));
    final search = find.byKey(const Key('home-search'));
    final row = find.byKey(const Key('categories'));
    final placed = tester.getTopLeft(pill).dy;
    final searched = tester.getTopLeft(search).dy;
    await _choose(tester, grill);
    final held = tester.getTopLeft(row).dy;
    await tester.tap(find.byKey(const Key('category-all')));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getTopLeft(row).dy, moreOrLessEquals(held));
    }
    await tester.pumpAndSettle();
    await tester.drag(find.byKey(const Key('home-page')), const Offset(0, 250));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(search).dy, moreOrLessEquals(searched));
    expect(tester.getTopLeft(pill).dy, moreOrLessEquals(placed));
    await app.done(tester);
  });

  testWidgets('chosen and left at once leaves the page as long as it was', (
    tester,
  ) async {
    final app = await _home(tester);
    double most() => tester
        .widget<CustomScrollView>(find.byKey(const Key('home-page')))
        .controller!
        .position
        .maxScrollExtent;
    final before = most();
    await tester.tap(find.byKey(Key('category-$grill')));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.byKey(const Key('category-all')));
    await tester.pumpAndSettle();
    expect(most(), before);
    await app.done(tester);
  });

  testWidgets('a page that gets too short for where it is scrolled to takes '
      'the scenery with it', (tester) async {
    final app = await _home(tester);
    final pill = find.byKey(const Key('place-pill'));
    final placed = tester.getTopLeft(pill).dy;
    await tester.drag(
      find.byKey(const Key('home-page')),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(pill).dy, lessThan(placed));
    app.server.on('/v1/customer/restaurants', [
      homeAnswer([card(shamId, 'مطعم الشام')]),
    ]);
    app.container.invalidate(homeProvider);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(pill).dy, moreOrLessEquals(placed));
    await app.done(tester);
  });

  testWidgets('another tab and back keeps the category', (tester) async {
    final app = await _home(tester);
    await _choose(tester, grill);
    await tester.tap(find.byKey(const Key('open-search')));
    await tester.pumpAndSettle();
    await _back(tester);
    expect(_chosen(tester, 'category-$grill'), isTrue);
    expect(find.text('مطعمان يوصلان إليك'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('one without a restaurant says so, with the way out', (
    tester,
  ) async {
    final app = await _home(tester);
    await _choose(tester, juice);
    expect(find.text('لا نتائج'), findsOneWidget);
    expect(find.text('لا يوجد مطعم «عصائر» يوصل إليك الآن'), findsOneWidget);
    await tester.tap(find.text('عرض كل المطاعم'));
    await tester.pumpAndSettle();
    expect(_section, findsOneWidget);
    await app.done(tester);
  });

  testWidgets('shows the drawing, else the panel\'s picture', (tester) async {
    final app = await _home(tester);
    Finder inside(String id, Type type) => find.descendant(
      of: find.byKey(Key('category-$id')),
      matching: find.byType(type),
    );
    expect(tester.widget<FoodArt>(inside(all, FoodArt)).code, 'shawarma');
    expect(inside(all, MediaImage), findsNothing);
    expect(
      tester.widget<MediaImage>(inside(grill, MediaImage)).imageKey,
      'categories/grills.jpg',
    );
    // Neither: the fox mark, not an empty tile.
    expect(inside(juice, Opacity), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('quick presses end on the last one', (tester) async {
    final app = await _home(tester);
    for (final id in [all, grill, all, juice, grill]) {
      await tester.tap(find.byKey(Key('category-$id')));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pumpAndSettle();
    expect(app.container.read(chosenCategoryProvider), grill);
    expect(_row(_roseId), findsOneWidget);
    expect(_row(nourId), findsOneWidget);
    expect(_row(shamId), findsNothing);
    await app.done(tester);
  });

  testWidgets('chosen from far down, its list begins at its title', (
    tester,
  ) async {
    final app = await _home(
      tester,
      before: (app) => app.server.on('/v1/customer/restaurants', [
        homeAnswer(
          [
            for (var i = 10; i < 40; i++)
              card('00000000-0000-4000-8000-0000000000$i', 'مطعم $i'),
          ],
          sections: [section('categories')],
        ),
      ]),
    );
    await _choose(tester, all);
    for (var i = 0; i < 4; i++) {
      await tester.drag(
        find.byKey(const Key('home-page')),
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
    }
    await _choose(tester, juice);
    expect(
      tester.getTopLeft(find.text('لا نتائج')).dy,
      lessThan(tester.getBottomLeft(find.byType(CategoryRow)).dy + 60),
    );
    await app.done(tester);
  });

  testWidgets('«الرئيسية» from far down a category goes to the very top', (
    tester,
  ) async {
    final app = await _home(
      tester,
      before: (app) => app.server.on('/v1/customer/restaurants', [
        homeAnswer(
          [
            for (var i = 10; i < 50; i++)
              card('00000000-0000-4000-8000-0000000000$i', 'مطعم $i'),
          ],
          sections: [section('categories')],
        ),
      ]),
    );
    await _choose(tester, all);
    for (var i = 0; i < 4; i++) {
      await tester.drag(
        find.byKey(const Key('home-page')),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
    }
    final scroll = tester
        .widget<CustomScrollView>(find.byKey(const Key('home-page')))
        .controller!;
    expect(scroll.offset, greaterThan(1500));
    await tester.tap(find.byKey(const Key('open-home')));
    await tester.pumpAndSettle();
    expect(scroll.offset, 0);
    expect(app.container.read(chosenCategoryProvider), isNull);
    await app.done(tester);
  });

  testWidgets('the old list never stands under the new title', (tester) async {
    final app = await _home(tester);
    await tester.tap(find.byKey(Key('category-$grill')));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (find.text('مطعمان يوصلان إليك').evaluate().isNotEmpty) {
        expect(_row(shamId), findsNothing);
      }
    }
    expect(find.text('مطعمان يوصلان إليك'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('with reduced motion it changes at once', (tester) async {
    final app = await _home(tester, still: true);
    await tester.tap(find.byKey(Key('category-$grill')));
    await tester.pump();
    await tester.pump();
    expect(_section, findsNothing);
    expect(_row(_roseId), findsOneWidget);
    // The small give under the finger alone is left.
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.hasRunningAnimations, isFalse);
    await app.done(tester);
  });

  testWidgets('a failed read of the categories can be tried again', (
    tester,
  ) async {
    final app = await _home(
      tester,
      before: (app) => app.server.on('/v1/customer/categories', [
        const FakeAnswer(500),
        FakeAnswer(200, {
          'categories': [listed(shawarma)],
        }),
      ]),
    );
    await tester.tap(find.text('حاول مجدداً'));
    await tester.pumpAndSettle();
    expect(find.byKey(Key('category-$all')), findsOneWidget);
    await app.done(tester);
  });
}
