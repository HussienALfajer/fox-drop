import 'package:core_auth/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/browsing/browse_cache.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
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
  Future<void> Function(WidgetTester tester)? then,
}) => (
  name: name,
  more: more,
  here: here,
  answer: answer,
  kept: kept,
  stop: stop,
  cart: cart,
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

/// The drawing's states, by its own names.
final _cases = [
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
            cart: each.cart
                ? (app) => fillCart(
                    app,
                    lines: [cartLine(quantity: 20, unitPrice: 145000000)],
                  )
                : null,
          );
          _check(tester, size);
          await each.then?.call(tester);
          _check(tester, size);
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
          }
          await app.done(tester);
        });
      }
    }
  }
}
