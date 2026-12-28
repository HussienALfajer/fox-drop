import 'package:customer/src/router.dart';
import 'package:customer/src/search/search_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

Finder _key(String key) => find.byKey(Key(key));

final _page = shamPage(
  more: {
    'menu': [
      menuCategory(0, 'حلويات', [
        menuItem(
          shawarmaId,
          'كنافة بالجبن',
          5000,
          available: false,
          reason: 'tomorrow',
        ),
        menuItem(falafelId, 'كنافة ناعمة', 3000, description: 'بالقشطة'),
        menuItem(fulId, 'بقلاوة', 4000, description: 'مع كنافة صغيرة وقشطة'),
      ]),
      menuCategory(1, 'مشروبات', [
        for (var i = 0; i < 30; i++) menuItem(orderId(i), 'عصير $i', 1000),
      ]),
    ],
  },
);

Future<TestApp> _open(WidgetTester tester) =>
    itemApp(tester, open: null, page: _page);

Future<void> _search(WidgetTester tester, String text) async {
  if (_key('menu-search').evaluate().isEmpty) {
    await tester.tap(_key('menu-search-open'));
    await tester.pumpAndSettle();
  }
  await tester.enterText(_key('menu-search'), text);
  await tester.pumpAndSettle();
}

/// The rows of the search, from the top.
List<String> _found(WidgetTester tester) {
  final rows = {
    for (final name in const ['كنافة بالجبن', 'كنافة ناعمة', 'بقلاوة'])
      if (find.text(name).hitTestable().evaluate().firstOrNull case final row?)
        name: tester.getTopLeft(find.byWidget(row.widget)).dy,
  };
  return rows.keys.toList()..sort((a, b) => rows[a]!.compareTo(rows[b]!));
}

void main() {
  // The server's own examples (search-text.test.ts): both must agree.
  group('the rule of the search (CU §8.3)', () {
    test('ة is ه, ى is ي, and every alef is ا', () {
      expect(searchText('شاورمة'), searchText('شاورمه'));
      expect(searchText('حلوى'), searchText('حلوي'));
      for (final alef in ['أ', 'إ', 'آ', 'ٱ']) {
        expect(searchText('$alefكل'), 'اكل');
      }
    });

    test('an alef with its mark apart is one too', () {
      expect(searchText('ا\u0654كل'), 'اكل');
      expect(searchText('ا\u0653كل'), 'اكل');
    });

    test('no diacritics and no tatweel', () {
      expect(searchText('شَاوِرْمَا'), 'شاورما');
      expect(searchText('بـــرغر'), 'برغر');
      expect(searchText('مُحَمَّد'), 'محمد');
    });

    test('Latin letters in any case, and spaces folded', () {
      expect(searchText('  Pizza   HUT '), 'pizza hut');
    });

    test('every word of the search is in the fields', () {
      expect(matchesSearch('شاورمة', ['مطعم الشاورما']), isFalse);
      expect(matchesSearch('شاورمه', ['شاورمة دجاج']), isTrue);
      expect(matchesSearch('دجاج شاورمة', ['شاورمة دجاج']), isTrue);
      expect(matchesSearch('دجاج لحم', ['شاورمة دجاج']), isFalse);
      expect(matchesSearch('برغ', ['برغر لحم']), isTrue);
      expect(matchesSearch('pizza مشروبات', ['Pizza Home', 'مشروبات']), isTrue);
      expect(matchesSearch('فلافل', [null, 'فلافل']), isTrue);
      expect(matchesSearch('   ', ['فلافل']), isFalse);
    });
  });

  testWidgets('«كنافه» finds «كنافة», what is available first', (tester) async {
    final app = await _open(tester);
    await _search(tester, 'كنافه');
    expect(_found(tester), ['كنافة ناعمة', 'بقلاوة', 'كنافة بالجبن']);
    expect(find.text('3 أصناف'), findsOneWidget);
    // Several words, over the name and the description.
    await _search(tester, 'قشطه كنافه');
    expect(_found(tester), ['كنافة ناعمة', 'بقلاوة']);
    expect(find.text('صنفان'), findsOneWidget);
    await _search(tester, 'جبن');
    expect(find.text('صنف واحد'), findsOneWidget);
    expect(find.text('يتوفر غداً').hitTestable(), findsOneWidget);
    await _search(tester, 'عصير');
    expect(find.text('30 صنفاً'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('nothing typed shows the whole menu, and clears', (tester) async {
    final app = await _open(tester);
    // What cannot be ordered now is under the thirty drinks.
    const all = ['كنافة ناعمة', 'بقلاوة'];
    await _search(tester, '');
    expect(_found(tester), all);
    expect(find.text('عصير 0').hitTestable(), findsOneWidget);
    expect(_key('menu-search-count'), findsNothing);
    expect(_key('menu-search-clear').hitTestable(), findsNothing);
    await _search(tester, 'بقلاوة');
    await tester.tap(_key('menu-search-clear'));
    await tester.pumpAndSettle();
    expect(_found(tester), all);
    await app.done(tester);
  });

  testWidgets('no result says so, and leads back to the menu', (tester) async {
    final app = await _open(tester);
    await _search(tester, ' بيتزا ');
    expect(find.text('لا يوجد «بيتزا» في هذه القائمة'), findsOneWidget);
    await tester.tap(find.text('عرض كل القائمة'));
    await tester.pumpAndSettle();
    expect(_key('menu-search'), findsNothing);
    expect(itemRow(falafelId, anywhere: true), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('it keeps the page\'s place, and the phone\'s back closes it '
      'alone', (tester) async {
    final app = await _open(tester);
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
    page.jumpTo(400);
    await tester.pumpAndSettle();
    await _search(tester, 'كنافه');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_key('menu-search'), findsNothing);
    expect(page.pixels, 400);
    expect(
      app.container.read(routerProvider).state.uri.path,
      '/restaurants/$shamId',
    );
    await app.done(tester);
  });

  testWidgets('an item opens from it, and it is there on return', (
    tester,
  ) async {
    final app = await _open(tester);
    await _search(tester, 'ناعمه');
    await tester.tap(itemRow(falafelId).hitTestable());
    await tester.pumpAndSettle();
    expect(itemAdd, findsOneWidget);
    await tester.tap(_key('page-back').hitTestable());
    await tester.pumpAndSettle();
    expect(_key('menu-search'), findsOneWidget);
    expect(_found(tester), ['كنافة ناعمة']);
    await app.done(tester);
  });
}
