import 'package:customer/src/item/item_route.dart';
import 'package:customer/src/item/item_screen.dart';
import 'package:customer/src/media_image.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

final _page = find.byType(ItemScreen);
final _flight = find.byKey(const Key('item-flight'));
final _photo = find.descendant(
  of: itemRow(shawarmaId),
  matching: find.byType(MediaImage),
);
final _big = find.byKey(const Key('item-photo'));

/// The first item has a photo, and stands among enough others to scroll.
Map<String, Object?> _menu() => shamPage(
  items: [
    menuItem(shawarmaId, 'كباب حلبي', 18000, photoKey: 'menu/items/one.png'),
    for (var i = 0; i < 20; i++) menuItem(orderId(700 + i), 'صنف $i', 1000),
  ],
);

Future<TestApp> _open(WidgetTester tester, {bool still = false}) =>
    itemApp(tester, page: _menu(), open: null, still: still);

/// The row is pressed, and what it opens is in its first frame.
Future<void> _press(WidgetTester tester) async {
  await tester.ensureVisible(itemRow(shawarmaId));
  await tester.pumpAndSettle();
  await tester.tap(itemRow(shawarmaId));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

void _back(TestApp app) => app.container.read(routerProvider).pop();

int _pages(TestApp app) => app.container
    .read(routerProvider)
    .routerDelegate
    .currentConfiguration
    .matches
    .length;

/// Whether the row draws its photo, also behind the page.
bool _drawn(WidgetTester tester) => tester
    .widget<Visibility>(
      find
          .ancestor(
            of: find.descendant(
              of: find.byKey(
                const Key('item-$shawarmaId'),
                skipOffstage: false,
              ),
              matching: find.byType(MediaImage, skipOffstage: false),
              skipOffstage: false,
            ),
            matching: find.byType(Visibility, skipOffstage: false),
          )
          .first,
    )
    .visible;

// D.19b, from the drawing of 2026-12-28: the photo that was pressed travels to
// the top of the item's page, and back.
void main() {
  // docs/performance/customer-app.md, problem 1.
  testWidgets('a page that comes or goes builds no other row', (tester) async {
    final app = await _open(tester);
    final built = <Element>{};
    debugOnRebuildDirtyWidget = (element, _) {
      if (element.widget is ItemFrom) built.add(element);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    await _press(tester);
    await tester.pumpAndSettle();
    _back(app);
    await tester.pumpAndSettle();
    debugOnRebuildDirtyWidget = null;
    // Only the one whose photo travels.
    expect(built, hasLength(1));
    await app.done(tester);
  });

  testWidgets('the photo goes from the row to the top, then back', (
    tester,
  ) async {
    final app = await _open(tester);
    await tester.ensureVisible(itemRow(shawarmaId));
    await tester.pumpAndSettle();
    final from = tester.getRect(_photo);
    await _press(tester);
    expect(_page, findsOneWidget);
    expect(_drawn(tester), isFalse);
    var before = tester.getRect(_flight);
    expect(before.topLeft, within(distance: 6, from: from.topLeft));
    expect(before.width, moreOrLessEquals(from.width, epsilon: 6));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      final now = tester.getRect(_flight);
      expect(now.width, greaterThan(before.width));
      expect(now.top, lessThan(before.top));
      before = now;
    }
    await tester.pumpAndSettle();
    expect(_flight, findsNothing);
    expect(tester.getRect(_big).topLeft, Offset.zero);
    expect(tester.getRect(_big).width, homePhone.width);

    _back(app);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(tester.getRect(_flight).width, greaterThan(homePhone.width - 10));
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.getRect(_flight).width, lessThan(homePhone.width / 2));
    await tester.pumpAndSettle();
    expect(_page, findsNothing);
    expect(_drawn(tester), isTrue);
    expect(tester.getRect(_photo), from);
  });

  testWidgets('back in the middle turns it round', (tester) async {
    final app = await _open(tester);
    await _press(tester);
    await tester.pump(const Duration(milliseconds: 120));
    final there = tester.getRect(_flight);
    _back(app);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    final turned = tester.getRect(_flight);
    expect(turned.width, moreOrLessEquals(there.width, epsilon: 12));
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getRect(_flight).width, lessThan(turned.width));
    await tester.pumpAndSettle();
    expect(_page, findsNothing);
    expect(_drawn(tester), isTrue);
  });

  testWidgets('two quick presses open one page', (tester) async {
    final app = await _open(tester);
    await tester.ensureVisible(itemRow(shawarmaId));
    await tester.pumpAndSettle();
    final before = _pages(app);
    await tester.tap(itemRow(shawarmaId));
    await tester.tap(itemRow(shawarmaId), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_pages(app), before + 1);
    // And it opens again after it closed.
    _back(app);
    await tester.pumpAndSettle();
    await tester.tap(itemRow(shawarmaId));
    await tester.pumpAndSettle();
    expect(_page, findsOneWidget);
  });

  testWidgets('a page that was scrolled fades, and the row has its photo', (
    tester,
  ) async {
    final app = await _open(tester);
    await _press(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('item-note')), 'بدون بصل');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('item-page')),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    _back(app);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(_flight, findsNothing);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(_page, findsNothing);
    expect(_drawn(tester), isTrue);
  });

  testWidgets('a row that is out of sight now gets no photo back', (
    tester,
  ) async {
    final app = await _open(tester);
    await _press(tester);
    await tester.pumpAndSettle();
    final list = tester.state<ScrollableState>(
      find
          .ancestor(
            of: find.byKey(const Key('item-$shawarmaId'), skipOffstage: false),
            matching: find.byType(Scrollable, skipOffstage: false),
          )
          .first,
    );
    list.position.jumpTo(list.position.maxScrollExtent);
    await tester.pump();
    _back(app);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(_flight, findsNothing);
    await tester.pumpAndSettle();
    expect(_page, findsNothing);
  });

  testWidgets('an item without a photo comes without one', (tester) async {
    await itemApp(tester, open: null);
    await tester.ensureVisible(itemRow(shawarmaId));
    await tester.pumpAndSettle();
    await tester.tap(itemRow(shawarmaId));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(_flight, findsNothing);
    await tester.pumpAndSettle();
    expect(_page, findsOneWidget);
    expect(_big, findsNothing);
  });

  testWidgets('with reduced motion it only fades, there and back', (
    tester,
  ) async {
    final app = await _open(tester, still: true);
    await _press(tester);
    expect(_flight, findsNothing);
    expect(tester.getRect(_page), Offset.zero & homePhone);
    await tester.pump(const Duration(milliseconds: 60));
    expect(_flight, findsNothing);
    expect(tester.getRect(_page), Offset.zero & homePhone);
    await tester.pumpAndSettle();
    _back(app);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(_flight, findsNothing);
    await tester.pumpAndSettle();
    expect(_page, findsNothing);
    expect(_drawn(tester), isTrue);
  });
}
