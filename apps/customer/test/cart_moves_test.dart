// The cart's movements (D.20c, `MOVES` of the drawing of 2026-12-29): the page
// opens out of its bar with the fox on his way to his card, and every change
// moves from where it was instead of jumping.
import 'package:core_auth/testing.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/cart/cart_screen.dart';
import 'package:customer/src/fox/fox_head.dart';
import 'package:customer/src/home/rolling_digits.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

final _shish = cartLine(name: 'شيش طاووق', unitPrice: 17500);
final _dip = cartLine(item: fulId, name: 'متبّل', unitPrice: 4500);
final _ayran = cartLine(
  item: falafelId,
  name: 'عيران',
  unitPrice: 2000,
  quantity: 2,
);

/// 260, and 280 with the delivery: past the minimum of 150, 140 under the free
/// delivery from 400.
final _main = [_shish, _dip, _ayran];

/// 350: one more of it is a free delivery.
final _near = [_shish.copyWith(quantity: 2)];

/// Enough of them to be scrolled.
final _long = [
  ..._main,
  for (final note in ['أ', 'ب', 'ج', 'د'])
    cartLine(name: 'شيش طاووق', unitPrice: 17500, note: note),
];

final _page = shamPage(
  items: [
    menuItem(shawarmaId, 'شيش طاووق', 17500, photoKey: 'menu/items/1.png'),
    menuItem(fulId, 'متبّل', 4500, photoKey: 'menu/items/2.png'),
    menuItem(falafelId, 'عيران', 2000, photoKey: 'menu/items/3.png'),
  ],
  more: {'minimumOrder': try_(15000), 'freeDeliveryFrom': try_(40000)},
);

Finder _key(String key) => find.byKey(Key(key));
final _dock = _key('cart-dock');
final _bar = _key('open-cart');
final _back = _key('page-back');
final _card = _key('cart-card');
final _flight = _key('fox-flight');
final _screen = find.byType(CartScreen);
final _amount = _key('cart-next-amount');

/// The restaurant's page with the cart in its bar.
Future<TestApp> _shop(
  WidgetTester tester,
  List<CartLine> lines, {
  bool still = false,
}) => itemApp(
  tester,
  open: null,
  still: still,
  page: _page,
  before: (app) => app.server.on(quotePath, [FakeAnswer(200, quoteFor(lines))]),
  cart: (app) => fillCart(app, lines: lines),
);

/// The restaurant's page, and the cart opened from its bar.
Future<TestApp> _opened(
  WidgetTester tester,
  List<CartLine> lines, {
  bool still = false,
}) async {
  final app = await _shop(tester, lines, still: still);
  await tester.tap(_bar);
  await tester.pumpAndSettle();
  return app;
}

/// What the server says of the cart from now on.
void _answers(TestApp app, List<CartLine> lines) =>
    app.server.on(quotePath, [FakeAnswer(200, quoteFor(lines))]);

/// The first frame after a press.
Future<void> _first(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
}

/// What [read] gives at 0, 35 and 70% of a movement of [ms], and at its end.
Future<List<T>> _stops<T>(
  WidgetTester tester,
  int ms,
  T Function() read,
) async {
  await _first(tester);
  final read0 = read();
  final stops = [read0];
  for (var i = 0; i < 2; i++) {
    await tester.pump(Duration(milliseconds: (ms * 0.35).round()));
    stops.add(read());
  }
  await tester.pumpAndSettle();
  return stops..add(read());
}

/// How much of the screen the page's frame takes now.
Rect _frame(WidgetTester tester) => tester
    .widget<ClipRRect>(
      find.ancestor(of: _screen, matching: find.byType(ClipRRect)).first,
    )
    .clipper!
    .getClip(homePhone)
    .outerRect;

/// The fox's heads that nothing hides.
int _foxes() => find
    .byType(FoxHead)
    .evaluate()
    .where(
      (fox) => find
          .ancestor(
            of: find.byElementPredicate((element) => element == fox),
            matching: find.byWidgetPredicate(
              (widget) => widget is Visibility && !widget.visible,
            ),
          )
          .evaluate()
          .isEmpty,
    )
    .length;

FoxFace _face(WidgetTester tester, Finder where) => tester
    .widget<FoxHead>(find.descendant(of: where, matching: find.byType(FoxHead)))
    .face;

Offset _headOf(WidgetTester tester, Finder where) => tester.getCenter(
  find.descendant(of: where, matching: find.byType(FoxHead)),
);

/// The digits that are seen in [where]: more than its amount while they roll.
String _read(WidgetTester tester, Finder where) => tester
    .widgetList<Text>(find.descendant(of: where, matching: find.byType(Text)))
    .map((text) => text.data)
    .join();

/// How large [what] is drawn, of what it is laid out at.
double _scale(WidgetTester tester, Finder what) =>
    tester.getRect(what).width / tester.getSize(what).width;

/// The least [read] gives until everything rests.
Future<double> _least(WidgetTester tester, double Function() read) async {
  var least = double.infinity;
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    final now = read();
    if (now < least) least = now;
  }
  await tester.pumpAndSettle();
  return least;
}

double _filled(WidgetTester tester) =>
    tester.getSize(_key('cart-bar-fill')).width;

ScrollPosition _scroll(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(of: _key('cart-page'), matching: find.byType(Scrollable))
          .first,
    )
    .position;

double _topOf(WidgetTester tester, String key) => tester.getRect(_key(key)).top;

Matcher _between(double a, double b) =>
    allOf(greaterThan((a < b ? a : b) + 0.5), lessThan((a < b ? b : a) - 0.5));

void _pop(TestApp app) => app.container.read(routerProvider).pop();

void main() {
  group('opening from the restaurant’s bar', () {
    testWidgets('its frame grows out of the whole bar, and the page stands', (
      tester,
    ) async {
      final app = await _shop(tester, _main);
      final bar = tester.getRect(_dock);
      await tester.tap(_bar);
      final next = <Offset>[];
      final frames = await _stops(tester, 520, () {
        next.add(tester.getTopLeft(cartNext));
        return _frame(tester);
      });
      expect(frames[0].top, closeTo(bar.top, 4));
      expect(frames[0].left, closeTo(bar.left, 2));
      expect(frames[0].bottom, closeTo(bar.bottom, 2));
      for (var i = 1; i < 3; i++) {
        expect(frames[i].top, lessThan(frames[i - 1].top));
        expect(frames[i].top, greaterThan(0));
      }
      expect(frames[3], Offset.zero & homePhone);
      // The button stays under the finger.
      expect(next.toSet(), hasLength(1));
      await app.done(tester);
    });

    testWidgets('the fox goes from the bar to his card, one of him', (
      tester,
    ) async {
      final app = await _shop(tester, _main);
      final from = _headOf(tester, _dock);
      await tester.tap(_bar);
      await _first(tester);
      final tops = <double>[];
      for (var i = 0; i < 3; i++) {
        expect(_flight, findsOneWidget);
        expect(_foxes(), 1);
        tops.add(tester.getCenter(_flight).dy);
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tops[0], closeTo(from.dy, 4));
      expect(tops[1], lessThan(tops[0]));
      expect(tops[2], lessThan(tops[1]));
      final last = tester.getCenter(_flight);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_foxes(), 1);
      }
      await tester.pumpAndSettle();
      expect(_flight, findsNothing);
      final there = _headOf(tester, _card);
      expect(there.dx, closeTo(from.dx, 8));
      expect(last.dy, greaterThan(there.dy));
      await app.done(tester);
    });

    testWidgets('its button goes from the value to the total', (tester) async {
      final app = await _shop(tester, _main);
      expect(_read(tester, _bar), contains('260 ₺'));
      await tester.tap(_bar);
      await _first(tester);
      expect(_read(tester, _amount), '260 ₺');
      expect(
        find.descendant(of: cartNext, matching: find.text('السلة')),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(_read(tester, _amount), '280 ₺');
      expect(
        find.descendant(of: cartNext, matching: find.text('السلة')),
        findsNothing,
      );
      expect(
        find.descendant(of: cartNext, matching: find.text('متابعة')),
        findsOneWidget,
      );
      await app.done(tester);
    });

    testWidgets('without a card on the page the fox stays with the bar', (
      tester,
    ) async {
      final app = await _shop(tester, _main);
      app.server.on(quotePath, [const FakeAnswer(404)]);
      await tester.tap(_bar);
      await _first(tester);
      await tester.pumpAndSettle();
      expect(_flight, findsNothing);
      expect(find.text('المطعم غير متاح حالياً'), findsOneWidget);
      _pop(app);
      await tester.pumpAndSettle();
      expect(_dock.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await app.done(tester);
    });
  });

  group('going back', () {
    testWidgets('into the bar, with the fox and the amount', (tester) async {
      final app = await _shop(tester, _main);
      final bar = tester.getRect(_dock);
      final face = _headOf(tester, _dock);
      await tester.tap(_bar);
      await tester.pumpAndSettle();
      final card = _headOf(tester, _card);
      await tester.tap(_back);
      await _first(tester);
      expect(_frame(tester).top, lessThan(30));
      expect(tester.getCenter(_flight).dy, closeTo(card.dy, 6));
      final tops = [_frame(tester).top];
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_foxes(), 1);
        tops.add(_frame(tester).top);
      }
      expect(tops, [...tops]..sort());
      expect(tester.getCenter(_flight).dy, _between(card.dy, face.dy));
      // The word is the bar's before the page is in it.
      expect(
        find.descendant(of: cartNext, matching: find.text('السلة')),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(_screen, findsNothing);
      expect(_flight, findsNothing);
      expect(tester.getRect(_dock), bar);
      expect(_headOf(tester, _dock), face);
      expect(_read(tester, _bar), contains('260 ₺'));
      await app.done(tester);
    });

    testWidgets('midway it turns round, one fox all the way', (tester) async {
      final app = await _shop(tester, _main);
      await tester.tap(_bar);
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 140));
      final top = _frame(tester).top;
      final fox = tester.getCenter(_flight).dy;
      expect(top, _between(0, tester.getRect(_dock.first).top));
      _pop(app);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(_frame(tester).top, closeTo(top, 40));
      expect(tester.getCenter(_flight).dy, closeTo(fox, 40));
      while (_screen.evaluate().isNotEmpty) {
        expect(_foxes(), 1);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(_foxes(), 1);
      await tester.pumpAndSettle();
      expect(_dock.hitTestable(), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('it takes the bar as it is now', (tester) async {
      final app = await _opened(tester, _near);
      _answers(app, [_shish.copyWith(quantity: 3)]);
      await tester.tap(cartStep(0, 'more'));
      await asked(tester);
      expect(_face(tester, _card), FoxFace.celebrate);
      await tester.tap(_back);
      await _first(tester);
      expect(_face(tester, _flight), FoxFace.celebrate);
      var frames = 0;
      while (_screen.evaluate().isNotEmpty) {
        // Of every bar that is seen: the one that comes back, and then its own.
        if (_dock.evaluate().isNotEmpty) {
          frames++;
          expect(
            tester
                .widgetList<RollingDigits>(
                  find.descendant(
                    of: _bar,
                    matching: find.byType(RollingDigits),
                  ),
                )
                .map((digits) => digits.text)
                .toSet(),
            {'3', '525 ₺'},
          );
        }
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(frames, greaterThan(0));
      // There, and at rest: nothing in it moves once it is back.
      expect(_face(tester, _dock), FoxFace.celebrate);
      expect(_scale(tester, find.byType(FoxHead)), closeTo(1, 0.001));
      expect(_read(tester, _bar), contains('525 ₺'));
      await tester.pumpAndSettle();
      await app.done(tester);
    });

    testWidgets('scrolled away from his card, the fox does not fly', (
      tester,
    ) async {
      final app = await _opened(tester, _long);
      _scroll(tester).jumpTo(_scroll(tester).maxScrollExtent);
      await tester.pumpAndSettle();
      _pop(app);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(_flight, findsNothing);
      }
      await tester.pumpAndSettle();
      expect(_foxes(), 1);
      await app.done(tester);
    });

    testWidgets('with the bar gone meanwhile, the page fades', (tester) async {
      final app = await _opened(tester, [_shish]);
      await tester.tap(cartStep(0, 'less'));
      await tester.pumpAndSettle();
      _pop(app);
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 80));
      expect(_flight, findsNothing);
      final fade = tester.widget<FadeTransition>(
        find.ancestor(of: _screen, matching: find.byType(FadeTransition)).first,
      );
      expect(fade.opacity.value, _between(-0.5, 1.5));
      expect(fade.opacity.value, lessThan(1));
      expect(tester.getRect(_screen), Offset.zero & homePhone);
      await tester.pumpAndSettle();
      expect(_screen, findsNothing);
      expect(_dock, findsNothing);
      expect(tester.takeException(), isNull);
      await app.done(tester);
    });
  });

  testWidgets('from the home’s button the page and the amount move, no fox', (
    tester,
  ) async {
    final app = await cartApp(tester, _main, page: _page);
    _pop(app);
    await tester.pumpAndSettle();
    final button = tester.getRect(_bar);
    await tester.tap(_bar);
    await _first(tester);
    expect(_read(tester, _amount), '260 ₺');
    expect(_frame(tester).top, closeTo(button.top, 4));
    expect(_flight, findsNothing);
    await tester.pumpAndSettle();
    expect(_read(tester, _amount), '280 ₺');
    _pop(app);
    await tester.pumpAndSettle();
    expect(tester.getRect(_bar), button);
    expect(_read(tester, _bar), contains('260 ₺'));
    await app.done(tester);
  });

  group('what is left', () {
    testWidgets('the bar goes on from where it was, also to its end', (
      tester,
    ) async {
      final app = await cartApp(tester, _near, page: _page);
      final before = _filled(tester);
      _answers(app, [_shish.copyWith(quantity: 3)]);
      await tester.tap(cartStep(0, 'more'));
      final fills = await _stops(tester, 520, () => _filled(tester));
      expect(fills[0], closeTo(before, 3));
      expect(fills[1], _between(before, fills[3]));
      expect(fills[2], greaterThan(fills[1]));
      expect(fills[3], greaterThan(before));
      await asked(tester);
      // And back from where it is.
      _answers(app, _near);
      await tester.tap(cartStep(0, 'less'));
      final again = await _stops(tester, 520, () => _filled(tester));
      expect(again[0], closeTo(fills[3], 3));
      expect(again[3], closeTo(before, 0.5));
      await asked(tester);
      await app.done(tester);
    });

    testWidgets('a mark just reached, «مجاني» and a new face answer once', (
      tester,
    ) async {
      final app = await cartApp(tester, _near, page: _page);
      double mark() => _scale(tester, _key('cart-mark-1'));
      double first() => _scale(tester, _key('cart-mark-0'));
      double head() => _scale(
        tester,
        find.descendant(of: _card, matching: find.byType(FoxHead)),
      );
      _answers(app, [_shish.copyWith(quantity: 3)]);
      await tester.tap(cartStep(0, 'more'));
      var (free, face, old) = (1.0, 1.0, 1.0);
      final least = await _least(tester, () {
        final word = _scale(tester, _key('cart-free'));
        if (word < free) free = word;
        if (head() < face) face = head();
        if (first() < old) old = first();
        return mark();
      });
      expect(least, lessThan(0.9));
      expect(free, lessThan(0.95));
      expect(face, lessThan(0.9));
      expect(old, closeTo(1, 0.001));
      await asked(tester);
      // One more changes nothing of it.
      _answers(app, [_shish.copyWith(quantity: 4)]);
      await tester.tap(cartStep(0, 'more'));
      expect(await _least(tester, () => mark() * head()), closeTo(1, 0.001));
      await asked(tester);
      await app.done(tester);
    });
  });

  group('the lines', () {
    testWidgets('a removed one closes to «تراجع», which opens it again', (
      tester,
    ) async {
      final app = await cartApp(tester, _main, page: _page);
      final before = _topOf(tester, 'cart-line-1');
      _answers(app, [_dip, _ayran]);
      await tester.tap(cartStep(0, 'less'));
      final closing = await _stops(
        tester,
        420,
        () => _topOf(tester, 'cart-line-0'),
      );
      expect(find.text('حذفت شيش طاووق'), findsOneWidget);
      expect(closing[0], closeTo(before, 4));
      expect(closing[1], _between(before, closing[3]));
      expect(closing[3], lessThan(before - 20));

      _answers(app, _main);
      await tester.tap(_key('cart-undo'));
      final opening = await _stops(
        tester,
        420,
        () => _topOf(tester, 'cart-line-1'),
      );
      expect(opening[0], closeTo(closing[3], 4));
      expect(opening[1], _between(closing[3], before));
      expect(opening[3], closeTo(before, 0.5));
      await asked(tester);
      await app.done(tester);
    });

    testWidgets('one that leaves for good closes under it', (tester) async {
      final app = await cartApp(tester, _main, page: _page);
      // Under the card, which grows a line as the cart goes under the minimum.
      double under() => tester.getRect(_card).bottom;
      expect(_topOf(tester, 'cart-line-0'), closeTo(under(), 1.5));
      _answers(app, [_dip, _ayran]);
      await tester.tap(cartStep(0, 'less'));
      await tester.pumpAndSettle();
      final open = _topOf(tester, 'cart-line-0');
      await tester.pump(const Duration(milliseconds: 5200));
      // From here its six seconds end.
      var last = open;
      var steps = 0;
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = _topOf(tester, 'cart-line-0');
        if (now < last - 0.5 && now > under() + 4) steps++;
        last = now;
      }
      expect(steps, greaterThan(4));
      await tester.pumpAndSettle();
      expect(_key('cart-undo'), findsNothing);
      expect(_topOf(tester, 'cart-line-0'), closeTo(under(), 1.5));
      await app.done(tester);
    });

    testWidgets('«تراجع» while it still closes', (tester) async {
      final app = await cartApp(tester, _main, page: _page);
      final before = _topOf(tester, 'cart-line-1');
      await tester.tap(cartStep(0, 'less'));
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 120));
      final middle = _topOf(tester, 'cart-line-0');
      expect(middle, lessThan(before - 4));
      await tester.tap(_key('cart-undo'));
      await _first(tester);
      expect(_topOf(tester, 'cart-line-1'), closeTo(middle, 8));
      await tester.pumpAndSettle();
      expect(_topOf(tester, 'cart-line-1'), closeTo(before, 0.5));
      expect(find.byKey(const Key('cart-undo')), findsNothing);
      await asked(tester);
      await app.done(tester);
    });

    testWidgets('a second one removed while the first still closes', (
      tester,
    ) async {
      final app = await cartApp(tester, _main, page: _page);
      await tester.tap(cartStep(0, 'less'));
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(cartStep(0, 'less'));
      await _first(tester);
      final now = _topOf(tester, 'cart-line-0');
      await tester.pump(const Duration(milliseconds: 60));
      expect(_topOf(tester, 'cart-line-0'), lessThan(now));
      await tester.pumpAndSettle();
      expect(find.text('حذفت شيش طاووق'), findsNothing);
      expect(find.text('حذفت متبّل'), findsOneWidget);
      expect(_key('cart-undo'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await asked(tester);
      await app.done(tester);
    });

    testWidgets('the amounts roll, and rest on the new ones', (tester) async {
      final app = await cartApp(tester, _main, page: _page);
      expect(_read(tester, _key('cart-amount-1')), '45 ₺');
      expect(_read(tester, _key('cart-total')), '280 ₺');
      await tester.tap(cartStep(1, 'more'));
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 60));
      for (final each in ['cart-amount-1', 'cart-total', 'cart-next-amount']) {
        expect(_read(tester, _key(each)).length, greaterThan(5), reason: each);
      }
      // Another change while they roll.
      _answers(app, [_shish, _dip.copyWith(quantity: 3), _ayran]);
      await tester.tap(cartStep(1, 'more'));
      await asked(tester);
      expect(_read(tester, _key('cart-amount-1')), '135 ₺');
      expect(_read(tester, _key('cart-value')), '350 ₺');
      expect(_read(tester, _key('cart-total')), '370 ₺');
      expect(_read(tester, _amount), '370 ₺');
      expect(_read(tester, _key('cart-next-count')), '6');
      await app.done(tester);
    });
  });

  group('where the button leads on the page', () {
    /// Six lines, and a seventh that is gone.
    Future<TestApp> waiting(WidgetTester tester, {bool still = false}) {
      final lines = [
        for (final note in ['أ', 'ب', 'ج', 'د', 'هـ', 'و'])
          cartLine(unitPrice: 5000, note: note),
        _ayran,
      ];
      return cartApp(
        tester,
        lines,
        page: _page,
        still: still,
        quotes: [
          FakeAnswer(
            200,
            quoteFor(
              lines,
              prices: {6: null},
              problems: [problem('item_unavailable', line: 6)],
            ),
          ),
        ],
      );
    }

    /// Over the maximum of 3000.
    Future<TestApp> above(WidgetTester tester) => cartApp(tester, [
      for (final note in ['أ', 'ب', 'ج', 'د', 'هـ', 'و'])
        cartLine(unitPrice: 60000, note: note),
    ], page: _page);

    /// How far to the sides [what] goes until everything rests, and how often
    /// it begins.
    Future<double> shaken(WidgetTester tester, Finder what) async {
      final at = tester.getCenter(what).dx;
      var most = 0.0;
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (what.evaluate().isEmpty) continue;
        final away = (tester.getCenter(what).dx - at).abs();
        if (away > most) most = away;
      }
      await tester.pumpAndSettle();
      expect(tester.getCenter(what).dx, closeTo(at, 0.01));
      return most;
    }

    testWidgets('«راجع» glides to the first line that waits, which answers', (
      tester,
    ) async {
      final app = await waiting(tester);
      await tester.tap(cartNext);
      await _first(tester);
      expect(_scroll(tester).pixels, lessThan(20));
      await tester.pump(const Duration(milliseconds: 180));
      final middle = _scroll(tester).pixels;
      expect(middle, greaterThan(20));
      expect(await shaken(tester, _key('cart-notice-6')), greaterThan(3));
      expect(_scroll(tester).pixels, greaterThan(middle));
      expect(_key('cart-fix-6').hitTestable(), findsOneWidget);
      // Pressed again with it in sight: the page stays, and it answers.
      final at = _scroll(tester).pixels;
      await tester.tap(cartNext);
      expect(await shaken(tester, _key('cart-notice-6')), greaterThan(3));
      expect(_scroll(tester).pixels, at);
      await app.done(tester);
    });

    testWidgets('«تعديل السلة» glides to the counters, which answer', (
      tester,
    ) async {
      final app = await above(tester);
      final end = _scroll(tester).maxScrollExtent;
      _scroll(tester).jumpTo(end);
      await tester.pumpAndSettle();
      await tester.tap(cartNext);
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 120));
      expect(_scroll(tester).pixels, _between(0, end));
      await tester.pumpAndSettle();
      expect(cartStep(0, 'more').hitTestable(), findsOneWidget);
      // In sight already, they still answer.
      await tester.tap(cartNext);
      expect(await shaken(tester, _key('cart-count-0')), greaterThan(2));
      await app.done(tester);
    });

    testWidgets('a finger on the page takes it from the glide', (tester) async {
      final app = await waiting(tester);
      await tester.tap(cartNext);
      await _first(tester);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.drag(_key('cart-page'), const Offset(0, 60));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await app.done(tester);
    });

    testWidgets('with reduced motion it is there at once', (tester) async {
      final app = await waiting(tester, still: true);
      await tester.tap(cartNext);
      await tester.pump();
      expect(_key('cart-fix-6').hitTestable(), findsOneWidget);
      expect(await shaken(tester, _key('cart-notice-6')), 0);
      await app.done(tester);
    });
  });

  testWidgets('the card comes down over the button, and the end stays', (
    tester,
  ) async {
    final app = await cartApp(tester, _long, page: _page);
    final foot = _key('cart-foot');
    final end = _scroll(tester).maxScrollExtent;
    final button = tester.getRect(cartNext);
    final before = tester.getRect(foot).top;
    _scroll(tester).jumpTo(200);
    await tester.pump();
    final tops = await _stops(tester, 420, () => tester.getRect(foot).top);
    expect(_key('cart-foot-card'), findsOneWidget);
    expect(tops[0], closeTo(before, 4));
    expect(tops[1], _between(before, tops[3]));
    expect(tops[3], lessThan(before));
    expect(tester.getRect(cartNext), button);
    expect(_scroll(tester).maxScrollExtent, end);
    _scroll(tester).jumpTo(0);
    await tester.pumpAndSettle();
    expect(tester.getRect(foot).top, closeTo(before, 0.5));
    expect(_key('cart-foot-card'), findsNothing);
    await app.done(tester);
  });

  testWidgets('with reduced motion every end is there at once', (tester) async {
    final app = await _opened(tester, _near, still: true);
    expect(_flight, findsNothing);
    expect(_read(tester, _amount), '370 ₺');
    _answers(app, [_shish.copyWith(quantity: 3)]);
    await tester.tap(cartStep(0, 'more'));
    await tester.pump();
    await tester.pump();
    expect(_read(tester, _amount), '525 ₺');
    expect(_scale(tester, _key('cart-mark-1')), 1);
    expect(_scale(tester, _key('cart-free')), 1);
    final fill = _filled(tester);
    await asked(tester);
    expect(_filled(tester), fill);
    await tester.tap(_back);
    await _first(tester);
    expect(_flight, findsNothing);
    expect(tester.getRect(_screen), Offset.zero & homePhone);
    await tester.pumpAndSettle();
    expect(_foxes(), 1);
    await app.done(tester);
  });

  testWidgets('with reduced motion a removed line is gone at once', (
    tester,
  ) async {
    final app = await cartApp(tester, _main, page: _page, still: true);
    await tester.tap(cartStep(0, 'less'));
    await tester.pump();
    await tester.pump();
    final top = _topOf(tester, 'cart-line-0');
    await tester.pump(const Duration(milliseconds: 200));
    expect(_topOf(tester, 'cart-line-0'), top);
    expect(find.text('حذفت شيش طاووق'), findsOneWidget);
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(_key('cart-undo'), findsNothing);
    await app.done(tester);
  });
}
