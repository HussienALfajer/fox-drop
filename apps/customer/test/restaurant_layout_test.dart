import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/browsing/browse_cache.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/restaurant/category_tabs.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'pictures.dart';
import 'support.dart';

const _path = '/v1/customer/restaurants/$shamId';
const _longName =
    'مطعم ومشاوي بيت العائلة الحلبية الأصيلة للمأكولات الشرقية والغربية';
const _longWords =
    'صحن العائلة الكبير من المشاوي الحلبية المشكّلة مع الأرز والسلطة والخبز '
    'الساخن';

Map<String, Object?> _state(
  String state, {
  bool busyMode = false,
  String? message,
}) => {
  'state': {
    'state': state,
    'busyMode': busyMode,
    'until': null,
    'opensAt': DateTime.utc(2026, 11, 8, 6).toIso8601String(),
    'message': message,
  },
};

final _long = <String, Object?>{
  'nameAr': _longName,
  'rating': 4.6,
  'ratingCount': 12845,
  'coverKey': 'restaurants/covers/a.png',
  'categories': [shawarma, grills, juices],
  'testMode': true,
  'estimate': {'fromMin': 105, 'toMin': 120},
  'deliveryFee': {'fee': try_(12500000), 'free': false},
  'minimumOrder': try_(125000000),
  'freeDeliveryFrom': try_(500000000),
  'menu': [
    menuCategory(
      0,
      'المشاوي الحلبية على الفحم الطبيعي',
      [
        menuItem(
          shawarmaId,
          _longWords,
          145000000,
          description: List.filled(4, 'كباب حلبي وشيش طاووق مع أرز.').join(' '),
          photoKey: 'menu/items/one.png',
          badge: 'most_ordered',
          fromPrice: try_(145000000),
        ),
        menuItem(
          falafelId,
          _longWords,
          145000000,
          available: false,
          reason: 'window',
          photoKey: 'menu/items/two.png',
        ),
      ],
      window: (360, 720),
    ),
    menuCategory(1, 'مقبلات', [menuItem(fulId, 'حمص', 4000)]),
  ],
};

typedef _Case = ({
  String name,
  Map<String, Object?> more,
  bool here,
  FakeAnswer? answer,
  bool kept,
  bool stop,
  bool cart,
  List<CartLine>? lines,
  String? from,
  Future<void> Function(WidgetTester tester)? then,
});

_Case _case(
  String name, {
  Map<String, Object?> more = const {},
  bool here = true,
  FakeAnswer? answer,
  bool kept = false,
  bool stop = false,
  bool cart = false,
  List<CartLine>? lines,

  /// Whose cart it is, when it is another restaurant's.
  String? from,
  Future<void> Function(WidgetTester tester)? then,
}) => (
  name: name,
  more: more,
  here: here,
  answer: answer,
  kept: kept,
  stop: stop,
  cart: cart,
  lines: lines,
  from: from,
  then: then,
);

Future<void> Function(WidgetTester tester) _press(String key) =>
    (tester) async {
      await bringIn(tester, find.byKey(Key(key), skipOffstage: false));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    };

Future<void> Function(WidgetTester tester) _search(String text) =>
    (tester) async {
      await tester.tap(find.byKey(const Key('menu-search-open')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('menu-search')), text);
      await tester.pumpAndSettle();
    };

/// Down the page by [distance], as far as its message is away.
Future<void> Function(WidgetTester tester) _down(double distance) =>
    (tester) async {
      await tester.drag(
        find.byKey(const Key('restaurant-page')),
        Offset(0, -distance),
      );
      await tester.pumpAndSettle();
    };

/// A menu without a required choice, at four digits.
final _dear = <String, Object?>{
  'minimumOrder': try_(120000),
  'freeDeliveryFrom': try_(250000),
  'menu': [
    menuCategory(0, 'مشاوي', [
      menuItem(shawarmaId, _longWords, 127500, photoKey: 'menu/items/one.png'),
      menuItem(falafelId, _longWords, 145000, badge: 'spicy'),
      menuItem(fulId, 'حمص', 4000),
    ]),
  ],
};

CartLine _of(int value, {String item = shawarmaId, int quantity = 1}) =>
    CartLine(
      itemId: item,
      name: _longWords,
      optionIds: const [],
      optionNames: const [],
      quantity: quantity,
      note: null,
      unitPrice: '$value',
      currency: 'TRY',
    );

/// The drawing's states, by its own names.
final _cases = [
  _case('below', more: _dear, lines: [_of(1000, quantity: 20)]),
  _case(
    'belowBare',
    more: _dear,
    lines: [_of(1000, item: falafelId, quantity: 20)],
  ),
  _case('toFree', more: _dear, lines: [_of(127500)]),
  _case(
    'nearFree',
    more: _dear,
    lines: [
      _of(127500),
      _of(100000, item: fulId),
    ],
  ),
  _case('reached', more: _dear, lines: [_of(127500, quantity: 20)]),
  _case('other', more: _dear, from: _longName, lines: [_of(127500)]),
  _case(
    'ask',
    more: _dear,
    from: _longName,
    lines: [_of(127500, quantity: 3)],
    then: (tester) async {
      await bringIn(tester, itemRow(shawarmaId, anywhere: true));
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('add-$shawarmaId')),
          matching: find.byKey(const Key('stepper-more')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('replace-cart')), findsOneWidget);
    },
  ),
  _case('held', more: {..._dear, ..._state('busy')}, then: _down(400)),
  _case(
    'shutCart',
    more: {..._dear, ..._state('closed')},
    lines: [_of(127500, quantity: 3)],
  ),
  _case(
    'shutCartHeld',
    more: {
      ..._dear,
      ..._state('holiday', message: _longWords),
    },
    from: _longName,
    lines: [_of(127500, quantity: 3)],
    then: _down(600),
  ),
  _case('open'),
  _case('long', more: _long, cart: true),
  _case(
    'freeFee',
    more: {
      'deliveryFee': {'fee': try_(0), 'free': true},
    },
  ),
  _case('busyMode', more: _state('open', busyMode: true)),
  _case('paused', more: _state('paused', message: _longWords)),
  _case('closed', more: {..._long, ..._state('closed')}),
  _case('holiday', more: _state('holiday', message: _longWords)),
  _case('notHere', here: false, more: _long),
  _case('offline', answer: const FakeAnswer.none(), kept: true),
  _case('stop', stop: true),
  _case('failed', answer: const FakeAnswer.none()),
  _case('gone', answer: const FakeAnswer(404)),
  _case('search', more: _long, cart: true, then: _search('مشاوي')),
  _case('searchNone', then: _search('بيتزا كبيرة بالجبن والزيتون')),
  _case(
    'hours',
    more: {'description': _longWords},
    then: _press('opening-hours'),
  ),
  _case('parity', then: _press('same-prices')),
];

void _check(WidgetTester tester, Size size) {
  expect(tester.takeException(), isNull);
  for (final target in find.byType(FoxPress).evaluate()) {
    final box = target.renderObject! as RenderBox;
    expect(
      box.size.shortestSide,
      greaterThanOrEqualTo(FoxSize.touch),
      reason: '${target.widget}',
    );
  }
  // What tells the customer something is whole; a description may be cut, and
  // the name in the top bar.
  for (final text in find.byType(RichText).evaluate()) {
    final paragraph = text.renderObject! as RenderParagraph;
    if (paragraph.overflow == TextOverflow.ellipsis) continue;
    expect(paragraph.didExceedMaxLines, isFalse, reason: '${text.widget}');
  }
}

void main() {
  for (final each in _cases) {
    for (final size in const [Size(390, 844), Size(360, 640)]) {
      for (final large in [false, true]) {
        testWidgets('${each.name}, ${size.width.round()} × '
            '${size.height.round()}${large ? ' with large text' : ''}', (
          tester,
        ) async {
          final page = shamPage(deliversHere: each.here, more: each.more);
          final app = await itemApp(
            tester,
            open: null,
            page: page,
            size: size,
            textScale: large ? 1.3 : 1,
            textScaler: large ? const AndroidTextCurve() : null,
            device: each.kept
                ? (MemoryDeviceStore()
                    ..values[browsePageKey(shamId)] = BrowseEntry(
                      savedAt: DateTime.now(),
                      accountId: null,
                      point: azaz,
                      body: page,
                    ).encode())
                : null,
            before: (app) {
              if (each.answer case final answer?) {
                app.server.on(_path, [answer]);
              }
              if (each.stop) {
                app.emergencyStop(active: true, browseMessage: _longWords);
              }
            },
            cart: switch (each.lines) {
              final lines? => (app) => fillCart(
                app,
                restaurantId: each.from == null ? shamId : nourId,
                restaurant: each.from ?? 'مطعم الشام',
                lines: lines,
              ),
              null when each.cart => (app) => fillCart(
                app,
                lines: [cartLine(quantity: 20, unitPrice: 145000000)],
              ),
              null => null,
            },
          );
          _check(tester, size);
          await each.then?.call(tester);
          _check(tester, size);
          await picture(tester, each.name);
          final list = find.descendant(
            of: find.byKey(const Key('restaurant-page')),
            matching: find.byType(Scrollable),
          );
          if (each.then == null && list.evaluate().isNotEmpty) {
            final scroll = tester.state<ScrollableState>(list.first).position;
            for (var at = 0.0; ; at += size.height / 2) {
              scroll.jumpTo(at.clamp(0, scroll.maxScrollExtent));
              await tester.pumpAndSettle();
              _check(tester, size);
              if (at >= scroll.maxScrollExtent) break;
            }
            if (['open', 'long'].contains(each.name)) {
              await picture(tester, '${each.name}, its end');
            }
          }
          await app.done(tester);
        });
      }
    }
  }

  for (final (size, large) in const [
    (Size(390, 844), false),
    (Size(360, 640), true),
  ]) {
    testWidgets('loading, ${size.width.round()} × ${size.height.round()}', (
      tester,
    ) async {
      final app = await homeApp(tester, size: size, textScale: large ? 1.3 : 1);
      final gate = app.server.gate = Completer<void>();
      unawaited(
        app.container.read(routerProvider).push('/restaurants/$shamId'),
      );
      await settle(tester);
      expect(find.byKey(const Key('bone-logo')), findsOneWidget);
      _check(tester, size);
      await picture(tester, 'loading');
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      await app.done(tester);
    });
  }

  final back = find.byKey(const Key('page-back'));
  final add = find.byKey(const Key('add-$shawarmaId'));
  Finder on(String key) =>
      find.descendant(of: add, matching: find.byKey(Key(key)));

  testWidgets('film: opens, and closes', (tester) async {
    final app = await homeApp(
      tester,
      before: (app) =>
          app.server.on(_path, [FakeAnswer(200, shamPage(more: _dear))]),
    );
    final row = find.text('مطعم الشام');
    await tester.ensureVisible(row);
    await settle(tester);
    await film(tester, 'opens', (_) => tester.tap(row));
    await settle(tester);
    await film(tester, 'closes', (_) => tester.tap(back));
    await app.done(tester);
  });

  // A card is narrower than the page, which grows with it; a row is as wide.
  testWidgets('film: opens from a card, and closes', (tester) async {
    final app = await homeApp(
      tester,
      home: homeAnswer(
        [card(shamId, 'مطعم الشام'), card(nourId, 'مطعم النور')],
        sections: [
          section('nearest', ids: [shamId, nourId]),
        ],
      ),
      before: (app) =>
          app.server.on(_path, [FakeAnswer(200, shamPage(more: _dear))]),
    );
    await film(
      tester,
      'opens from a card',
      (_) => tester.tap(find.byKey(const Key('card-$shamId'))),
    );
    await settle(tester);
    await film(tester, 'closes to a card', (_) => tester.tap(back));
    await app.done(tester);
  });

  /// A movement on the page itself.
  void onPage(
    String name,
    Future<void> Function(WidgetTester tester) does, {
    Map<String, Object?>? more,
    List<CartLine>? lines,
    Future<void> Function(WidgetTester tester)? first,
  }) => testWidgets('film: $name', (tester) async {
    final app = await itemApp(
      tester,
      open: null,
      page: shamPage(more: more ?? _dear),
      cart: lines == null ? null : (app) => fillCart(app, lines: lines),
    );
    await first?.call(tester);
    await film(tester, name, (_) => does(tester));
    await app.done(tester);
  });

  Future<void> toAdd(WidgetTester tester) => bringIn(tester, add);
  onPage(
    'a category',
    more: _long,
    (tester) => tester.tap(
      find.descendant(
        of: find.byType(CategoryTabs),
        matching: find.text('مقبلات'),
      ),
    ),
  );
  onPage(
    'the search opens',
    (tester) => tester.tap(find.byKey(const Key('menu-search-open'))),
  );
  onPage(
    'the search closes',
    first: _press('menu-search-open'),
    (tester) => tester.tap(find.byKey(const Key('menu-search-close'))),
  );
  onPage(
    'the first item',
    first: _press('item-$shawarmaId'),
    (tester) => tester.tap(itemAdd),
  );
  onPage(
    'the first plus',
    first: toAdd,
    (tester) => tester.tap(on('stepper-more')),
  );
  onPage(
    'reaches the free delivery',
    lines: [_of(127500)],
    first: toAdd,
    (tester) => tester.tap(on('stepper-more')),
  );
  onPage(
    'the last one off',
    lines: [_of(127500)],
    first: toAdd,
    (tester) => tester.tap(on('stepper-less')),
  );
}
