import 'dart:ui' show Tristate;

import 'package:customer/src/restaurant/category_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

Map<String, Object?> _menu(int categories, {int items = 6, int last = 2}) =>
    shamPage(
      more: {
        'menu': [
          for (var c = 0; c < categories; c++)
            menuCategory(c, 'قسم $c', [
              for (var i = 0; i < (c == categories - 1 ? last : items); i++)
                menuItem(orderId(c * 100 + i), 'صنف $c-$i', 1000),
            ]),
        ],
      },
    );

String _id(int category) => orderId(800 + category);
Finder _tab(int category) => find.byKey(Key('menu-category-${_id(category)}'));
Finder _title(int category) =>
    find.byKey(Key('menu-title-${_id(category)}'), skipOffstage: false);

int? _chosen(WidgetTester tester, int categories) {
  for (var c = 0; c < categories; c++) {
    final node = tester.getSemantics(
      find.byKey(Key('menu-category-${_id(c)}'), skipOffstage: false),
    );
    if (node.flagsCollection.isSelected == Tristate.isTrue) return c;
  }
  return null;
}

ScrollPosition _page(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const Key('restaurant-page')),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

/// How far under the held row the title of [category] stands.
double _under(WidgetTester tester, int category) =>
    tester.getTopLeft(_title(category)).dy -
    tester.getBottomLeft(find.byType(CategoryTabs)).dy;

/// Right under it, by what stands over each title.
final _atTop = inInclusiveRange(0, 24);

Future<TestApp> _open(WidgetTester tester, Map<String, Object?> page) =>
    itemApp(tester, open: null, page: page);

// CU §9.1 (slice D.19c): the categories hold under the bar, follow the page and
// take it to the one pressed.
void main() {
  testWidgets('the chosen one follows the page, down and up', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _open(tester, _menu(5));
    expect(_chosen(tester, 5), 0);
    final page = _page(tester);
    for (final way in [
      [1, 2, 3, 4],
      [3, 2, 1, 0],
    ]) {
      for (final c in way) {
        // Twice: the row itself moves until the bar holds it.
        for (var i = 0; i < 2; i++) {
          final to = page.pixels + _under(tester, c) - 12;
          page.jumpTo(to.clamp(0, page.maxScrollExtent));
          await tester.pumpAndSettle();
        }
        expect(_chosen(tester, 5), c, reason: '$c');
        // Its own name is in sight in the row.
        expect(_tab(c).hitTestable(), findsOneWidget, reason: '$c');
      }
    }
    await app.done(tester);
    handle.dispose();
  });

  testWidgets('a press brings its title under the row, the last one too', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final app = await _open(tester, _menu(5, last: 1));
    for (final c in [2, 4, 1, 3]) {
      await tester.ensureVisible(_tab(c));
      await tester.pumpAndSettle();
      await tester.tap(_tab(c));
      await tester.pumpAndSettle();
      expect(_under(tester, c), _atTop, reason: '$c');
      expect(_chosen(tester, 5), c);
    }
    await app.done(tester);
    handle.dispose();
  });

  testWidgets('of two quick presses the second wins', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _open(tester, _menu(5));
    await tester.tap(_tab(3));
    await tester.pump(const Duration(milliseconds: 90));
    await tester.tap(_tab(1), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 60));
    // The page is on its way, and the row says where to.
    expect(_chosen(tester, 5), 1);
    await tester.pumpAndSettle();
    expect(_under(tester, 1), _atTop);
    expect(_chosen(tester, 5), 1);
    await app.done(tester);
    handle.dispose();
  });

  testWidgets('a finger on the page ends its way, and it follows again', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final app = await _open(tester, _menu(5));
    await tester.tap(_tab(4), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
    final finger = await tester.startGesture(const Offset(195, 600));
    await tester.pump();
    final at = _page(tester).pixels;
    await tester.pump(const Duration(milliseconds: 300));
    expect(_page(tester).pixels, at);
    await finger.moveBy(const Offset(0, 2000));
    await finger.up();
    await tester.pumpAndSettle();
    expect(_chosen(tester, 5), 0);
    await app.done(tester);
    handle.dispose();
  });

  testWidgets('one category alone', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _open(tester, _menu(1, last: 3));
    expect(_chosen(tester, 1), 0);
    await tester.tap(_tab(0));
    await tester.pumpAndSettle();
    expect(_under(tester, 0), _atTop);
    expect(tester.takeException(), isNull);
    await app.done(tester);
    handle.dispose();
  });

  testWidgets('with reduced motion it is there at once', (tester) async {
    final app = await itemApp(tester, open: null, page: _menu(5), still: true);
    await tester.tap(_tab(3));
    await tester.pump();
    await tester.pump();
    expect(_under(tester, 3), _atTop);
    await app.done(tester);
  });

  testWidgets('a menu with nothing in it', (tester) async {
    final app = await _open(tester, shamPage(more: {'menu': <Object>[]}));
    expect(find.byType(CategoryTabs), findsNothing);
    expect(tester.takeException(), isNull);
    await app.done(tester);
  });
}
