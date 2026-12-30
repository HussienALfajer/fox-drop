import 'package:core_auth/testing.dart';
import 'package:customer/src/browsing/browsing.dart';
import 'package:customer/src/browsing/restaurant_card.dart';
import 'package:customer/src/browsing/restaurant_screen.dart';
import 'package:customer/src/cart/cart_screen.dart';
import 'package:customer/src/home/opening.dart';
import 'package:customer/src/home/shell.dart';
import 'package:customer/src/home_screen.dart';
import 'package:customer/src/router.dart';
import 'package:customer/src/still_picture.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

const _phone = Size(390, 844);
final _row = find.byKey(const Key('restaurant-$shamId'));
final _screen = find.byType(RestaurantScreen);

Future<TestApp> _home(WidgetTester tester, {bool still = false}) async {
  if (still) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }
  final app = TestApp()..keepPlace();
  app.server
    ..on('/v1/customer/restaurants', [
      homeAnswer([card(shamId, 'مطعم الشام'), card(nourId, 'مطعم النور')]),
    ])
    ..on('/v1/customer/restaurants/$shamId', [FakeAnswer(200, shamPage())]);
  await app.pump(tester, size: _phone);
  return app;
}

/// How much of the screen the page's frame takes now.
Rect _frame(WidgetTester tester) {
  final clip = tester.widget<ClipRRect>(
    find.ancestor(of: _screen, matching: find.byType(ClipRRect)).first,
  );
  return clip.clipper!.getClip(_phone).outerRect;
}

int _pages(TestApp app) => app.container
    .read(routerProvider)
    .routerDelegate
    .currentConfiguration
    .matches
    .length;

/// Whether the row is drawn: it keeps its place, and its presses, when not.
bool _drawn(WidgetTester tester) => tester
    .widget<Visibility>(
      find
          .ancestor(
            // Also behind the page.
            of: find.byKey(
              const Key('restaurant-$shamId'),
              skipOffstage: false,
            ),
            matching: find.byType(Visibility, skipOffstage: false),
          )
          .first,
    )
    .visible;

/// The restaurant's logos that nothing over them hides: in its row, in the copy
/// of the row under the page, in the page's head, or on its way.
List<Element> _seenLogos() => [
  for (final logo
      in find
          .byWidgetPredicate(
            (widget) => widget is RestaurantLogo && widget.id == shamId,
          )
          .evaluate())
    if (find
        .ancestor(
          of: find.byElementPredicate((element) => element == logo),
          matching: find.byWidgetPredicate(
            (widget) => widget is Visibility && !widget.visible,
          ),
        )
        .evaluate()
        .isEmpty)
      logo,
];

// D.18d, from the drawing of 2026-12-27: a restaurant's page grows out of what
// was pressed and goes back into it.
void main() {
  testWidgets('it begins at the row, grows, and is the whole screen', (
    tester,
  ) async {
    final app = await _home(tester);
    final row = tester.getRect(_row);
    await tester.tap(_row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(_screen, findsOneWidget);
    final first = _frame(tester);
    expect(first.top, moreOrLessEquals(row.top, epsilon: 3));
    expect(first.height, moreOrLessEquals(row.height, epsilon: 6));

    var before = first;
    for (var i = 0; i < 4; i++) {
      // What is under it never shows through.
      final ground = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.ancestor(of: _screen, matching: find.byType(ClipRRect)),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(ground.color.a, 1);
      await tester.pump(const Duration(milliseconds: 80));
      final now = _frame(tester);
      expect(now.height, greaterThan(before.height));
      expect(now.top, lessThan(before.top));
      before = now;
    }
    await tester.pumpAndSettle();
    expect(_frame(tester), Offset.zero & _phone);
    expect(_drawn(tester), isFalse);
    expect(tester.getRect(_screen), Offset.zero & _phone);

    app.container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(_screen, findsNothing);
    expect(tester.getRect(_row), row);
    await tester.tap(_row);
    await tester.pumpAndSettle();
    expect(_screen, findsOneWidget);
    await app.done(tester);
  });

  // docs/performance/customer-app.md, problem 1: a page that is half seen
  // through is drawn into a layer of its own in every frame.
  testWidgets('the page is never drawn half seen through', (tester) async {
    final app = await _home(tester);
    Future<void> watch() async {
      for (var i = 0; i < 40 && _screen.evaluate().isNotEmpty; i++) {
        final over = find.ancestor(of: _screen, matching: find.byType(Opacity));
        for (final each in tester.widgetList<Opacity>(over)) {
          expect(each.opacity, anyOf(0, 1));
        }
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    await tester.tap(_row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    await watch();
    await tester.pumpAndSettle();
    app.container.read(routerProvider).pop();
    await tester.pump();
    await watch();
    await app.done(tester);
  });

  // Problem 2 there: the home stays under every page.
  testWidgets('a keyboard over the page builds nothing of the home', (
    tester,
  ) async {
    final app = await _home(tester);
    await tester.tap(_row);
    await tester.pumpAndSettle();
    final built = <Type>{};
    debugOnRebuildDirtyWidget = (element, _) =>
        built.add(element.widget.runtimeType);
    addTearDown(tester.view.resetViewInsets);
    for (final height in [80.0, 200.0, 300.0]) {
      tester.view.viewInsets = FakeViewPadding(bottom: height);
      await tester.pump();
    }
    debugOnRebuildDirtyWidget = null;
    // The page itself hears of it.
    expect(built, contains(MediaQuery));
    expect(built, isNot(contains(HomeScreen)));
    expect(built, isNot(contains(HomeShell)));
    // Nor what is in the home, not only its root.
    expect(built, isNot(contains(CustomScrollView)));
    await app.done(tester);
  });

  // Problem 1 there: every card was built in the frame in which a page came or
  // went, and that frame was the longest of the movement.
  testWidgets('a page that comes or goes builds no other card of the home', (
    tester,
  ) async {
    final app = await _home(tester);
    final built = <Element>{};
    debugOnRebuildDirtyWidget = (element, _) {
      if (element.widget is OpenFrom) built.add(element);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    await tester.tap(_row);
    await tester.pumpAndSettle();
    app.container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    debugOnRebuildDirtyWidget = null;
    // What was pressed leaves its place, and comes back to it.
    expect(built, hasLength(1));
    await app.done(tester);
  });

  // And its letters were drawn anew at each size it has on its way.
  testWidgets('the page is a picture on its way out, and never before', (
    tester,
  ) async {
    final app = await _home(tester);
    bool still() => tester
        .widget<StillPicture>(
          find.descendant(of: _screen, matching: find.byType(StillPicture)),
        )
        .still;
    await tester.tap(_row);
    await tester.pump();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(still(), isFalse);
    }
    await tester.pumpAndSettle();
    app.container.read(routerProvider).pop();
    // What travels leaves its place on the page first.
    await tester.pump();
    expect(still(), isFalse);
    await tester.pump(const Duration(milliseconds: 16));
    expect(still(), isTrue);
    await tester.pumpAndSettle();
    expect(_screen, findsNothing);
    await app.done(tester);
  });

  /// The cart's page at each frame of its way in and out: how large it is
  /// drawn, and whether it is a picture.
  Future<List<(double, bool)>> cartsWay(
    WidgetTester tester,
    TestApp app,
  ) async {
    final screen = find.byType(CartScreen);
    final seen = <(double, bool)>[];
    Future<void> watch() async {
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add((
          tester.getRect(screen).width / tester.getSize(screen).width,
          tester
              .widget<StillPicture>(
                find.descendant(
                  of: screen,
                  matching: find.byType(StillPicture),
                ),
              )
              .still,
        ));
      }
      await settle(tester);
    }

    app.server.on(quotePath, [
      FakeAnswer(200, quoteFor([cartLine()])),
    ]);
    await tester.tap(find.byKey(const Key('open-cart')));
    await watch();
    app.container.read(routerProvider).pop();
    await watch();
    expect(screen, findsNothing);
    return seen;
  }

  testWidgets('out of its wide button the cart does not grow', (tester) async {
    final app = await homeApp(tester);
    await fillCart(app);
    await settle(tester);
    expect(await cartsWay(tester, app), everyElement((1.0, false)));
    await app.done(tester);
  });

  testWidgets('out of its button beside an order the cart grows', (
    tester,
  ) async {
    final app = await homeApp(tester, orders: [orderJson()]);
    await fillCart(app);
    await settle(tester);
    // Scrolled, the two share the line.
    await scrollHome(tester, 600);
    final way = await cartsWay(tester, app);
    expect(way.first.$1, lessThan(0.9));
    expect(way.last.$1, lessThan(0.9));
    expect(way.last.$2, isTrue);
    await app.done(tester);
  });

  testWidgets('a second press while it opens does nothing', (tester) async {
    final app = await _home(tester);
    final before = _pages(app);
    final at = tester.getCenter(_row);
    await tester.tapAt(at);
    await tester.tapAt(at);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    expect(_pages(app), before + 1);
    await app.done(tester);
  });

  testWidgets('the phone\'s back in the middle turns it round', (tester) async {
    final app = await _home(tester);
    final row = tester.getRect(_row);
    await tester.tap(_row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    final middle = _frame(tester).height;
    expect(middle, allOf(greaterThan(row.height), lessThan(_phone.height)));
    app.container.read(routerProvider).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    // From where it was, not from the whole screen.
    expect(_frame(tester).height, lessThanOrEqualTo(middle));
    await tester.pumpAndSettle();
    expect(_screen, findsNothing);
    expect(tester.getRect(_row), row);
    await app.done(tester);
  });

  testWidgets('the row is there in the frame in which its page goes', (
    tester,
  ) async {
    final app = await _home(tester);
    await tester.tap(_row);
    await tester.pumpAndSettle();
    app.container.read(routerProvider).pop();
    for (var i = 0; i < 100 && _screen.evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(_screen, findsNothing);
    expect(_drawn(tester), isTrue);
    await app.done(tester);
  });

  testWidgets('it goes back though the card is gone, or out of sight', (
    tester,
  ) async {
    final app = await _home(tester);
    await tester.tap(_row);
    await tester.pumpAndSettle();
    app.server.on('/v1/customer/restaurants', [
      homeAnswer([card(nourId, 'مطعم النور')]),
    ]);
    app.container.invalidate(homeProvider);
    await tester.pumpAndSettle();
    app.container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_screen, findsNothing);
    expect(_row, findsNothing);
    expect(find.text('مطعم النور'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a jump to another place leaves the row whole', (tester) async {
    final app = await _home(tester);
    await tester.tap(_row);
    await tester.pumpAndSettle();
    app.container.read(routerProvider).go('/search');
    await tester.pumpAndSettle();
    app.container.read(routerProvider).go('/');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_drawn(tester), isTrue);
    await app.done(tester);
  });

  testWidgets('with reduced motion it only fades', (tester) async {
    final app = await _home(tester, still: true);
    await tester.tap(_row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.getRect(_screen), Offset.zero & _phone);
    await tester.pumpAndSettle();
    app.container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(_drawn(tester), isTrue);
    await app.done(tester);
  });

  // D.19d, from the approved home: the logo travels from what was pressed into
  // the page's head, and back.
  group('the logo', () {
    final flight = find.byKey(const Key('logo-flight'));
    final inRow = find.descendant(
      of: _row,
      matching: find.byType(RestaurantLogo),
    );
    final inHead = find.descendant(
      of: find.byKey(const Key('restaurant-logo')),
      matching: find.byType(RestaurantLogo),
    );

    testWidgets('goes from the row into the head, once at a time', (
      tester,
    ) async {
      final app = await _home(tester);
      final from = tester.getRect(inRow);
      await tester.tap(_row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(tester.getRect(flight).center.dx, closeTo(from.center.dx, 3));
      expect(tester.getRect(flight).center.dy, closeTo(from.center.dy, 3));
      expect(_seenLogos(), hasLength(1));
      var last = tester.getRect(flight).top;
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 80));
        // Neither the row's nor the head's is seen beside it.
        expect(flight, findsOneWidget);
        final own = find
            .ancestor(of: inHead, matching: find.byType(Visibility))
            .first;
        expect(tester.widget<Visibility>(own).visible, isFalse);
        expect(_seenLogos(), hasLength(1));
        expect(
          find.descendant(
            of: flight,
            matching: find.byElementPredicate(
              (logo) => logo == _seenLogos().single,
            ),
          ),
          findsOneWidget,
        );
        expect(tester.getRect(flight).top, lessThan(last));
        last = tester.getRect(flight).top;
      }
      await tester.pumpAndSettle();
      expect(flight, findsNothing);
      expect(inHead.hitTestable(), findsOneWidget);
      final there = tester.getRect(inHead);
      expect(last, closeTo(there.top, 12));

      app.container.read(routerProvider).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      expect(tester.getRect(flight).top, closeTo(there.top, 6));
      await tester.pump(const Duration(milliseconds: 160));
      expect(tester.getRect(flight).top, greaterThan(there.top));
      await tester.pumpAndSettle();
      expect(flight, findsNothing);
      expect(tester.getRect(inRow), from);
      expect(_drawn(tester), isTrue);
      await app.done(tester);
    });

    testWidgets('turns round in the middle, from where it is', (tester) async {
      final app = await _home(tester);
      await tester.tap(_row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final middle = tester.getRect(flight).top;
      app.container.read(routerProvider).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(flight).top, closeTo(middle, 40));
      await tester.pumpAndSettle();
      expect(flight, findsNothing);
      expect(tester.takeException(), isNull);
      await app.done(tester);
    });

    testWidgets('stays when the page was scrolled away from it', (
      tester,
    ) async {
      final app = await _home(tester);
      await tester.tap(_row);
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('restaurant-page')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      app.container.read(routerProvider).pop();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(flight, findsNothing);
      }
      await tester.pumpAndSettle();
      expect(_drawn(tester), isTrue);
      await app.done(tester);
    });

    testWidgets('does not travel with reduced motion', (tester) async {
      final app = await _home(tester, still: true);
      await tester.tap(_row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(flight, findsNothing);
      await tester.pumpAndSettle();
      expect(inHead.hitTestable(), findsOneWidget);
      await app.done(tester);
    });
  });

  testWidgets('opened by its address, it is there at once', (tester) async {
    final app = await _home(tester);
    app.container.read(routerProvider).go('/restaurants/$shamId');
    await tester.pump();
    await tester.pump();
    expect(tester.getRect(_screen), Offset.zero & _phone);
    expect(GoRouter.of(tester.element(_screen)).canPop(), isTrue);
    await app.done(tester);
  });

  testWidgets('a renewal of the router keeps the page and its way back', (
    tester,
  ) async {
    final app = await _home(tester);
    final row = tester.getRect(_row);
    await tester.tap(_row);
    await tester.pumpAndSettle();
    final page = tester.state(_screen);
    // As every change of the session does.
    app.container.read(routerProvider).refresh();
    await tester.pumpAndSettle();
    expect(tester.state(_screen), same(page));
    app.container.read(routerProvider).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_frame(tester).height, lessThan(_phone.height));
    await tester.pumpAndSettle();
    expect(_drawn(tester), isTrue);
    expect(tester.getRect(_row), row);
    await app.done(tester);
  });
}
