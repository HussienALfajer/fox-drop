// The cart's states (the drawing of 2026-12-29, by its own names) on a phone as
// most have and on a small one, at 100% and at Android's 130%: nothing overflows
// or is cut, what is pressed is 48 high, and the page's end is never covered.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:core_auth/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'pictures.dart';
import 'support.dart';

const _longName = 'مطعم ومشاوي بيت العائلة الحلبية الأصيلة، فرع الكورنيش';

const _names = [
  ('شيش طاووق', 17500),
  ('متبّل', 4500),
  ('عيران', 2000),
  ('كباب حلبي', 18000),
  ('كباب أورفلي', 19000),
  ('حمص بالطحينة', 4000),
  ('تبّولة', 5000),
  ('كنافة نابلسية', 9000),
  ('كولا', 2500),
  ('فتوش', 5500),
  ('صحن مشاوي مشكّلة', 32000),
  ('صحن العائلة الكبير من المشاوي الحلبية المشكّلة مع الأرز والسلطة', 275000),
  ('كباب بالكرز الحامض على الطريقة القديمة', 127500),
];

/// The menu of the drawing; the drinks and the soup have no photo.
final _page = shamPage(
  items: [
    for (final (at, (name, price)) in _names.indexed)
      menuItem(
        orderId(at),
        name,
        price,
        photoKey: at == 8 ? null : 'menu/items/$at.png',
        available: at != 9,
        reason: at == 9 ? 'tomorrow' : null,
      ),
  ],
);

CartLine _of(
  int at, {
  int quantity = 1,
  List<String> options = const [],
  String? note,
  int? known,
}) => cartLine(
  item: orderId(at),
  name: _names[at].$1,
  unitPrice: known ?? _names[at].$2,
  quantity: quantity,
  note: note,
  options: {for (final (i, name) in options.indexed) orderId(500 + i): name},
);

const _picks = ['وجبة لشخص، 4 أسياخ', 'خبز صاج', 'بندورة مشوية', 'صلصة ثوم'];
final _main = [
  _of(0, options: _picks, note: 'بدون ثوم'),
  _of(1),
  _of(2, quantity: 2),
];
final _monday = DateTime.utc(2027, 1, 4, 5);

typedef _Case = ({
  String name,
  List<CartLine> lines,
  FakeAnswer? answer,
  String restaurant,
  String? code,
  bool place,
  bool stop,
  bool waits,
  Future<void> Function(WidgetTester tester)? then,
});

_Case _case(
  String name, {
  List<CartLine>? lines,
  List<Map<String, Object?>> problems = const [],
  Map<int, int?> prices = const {},
  String state = 'open',
  String? message,
  int fee = 2000,
  int minimum = 15000,
  int? maximum = 300000,
  int? free = 40000,
  int rounding = 0,
  FakeAnswer? answer,
  String restaurant = 'بيت المشاوي',
  String? code,
  bool place = true,
  bool stop = false,
  bool waits = false,
  Future<void> Function(WidgetTester tester)? then,
}) => (
  name: name,
  lines: lines ?? _main,
  answer:
      answer ??
      FakeAnswer(
        200,
        quoteFor(
          lines ?? _main,
          problems: problems,
          prices: prices,
          state: state,
          message: message,
          opensAt: state == 'closed' ? _monday : null,
          until: state == 'holiday' ? _monday : null,
          fee: fee,
          minimum: minimum,
          maximum: maximum,
          free: free,
          rounding: rounding,
        ),
      ),
  restaurant: restaurant,
  code: code,
  place: place,
  stop: stop,
  waits: waits,
  then: then,
);

Map<String, Object?> _opens(String code) =>
    problem(code, opensAt: DateTime.utc(2027, 1, 4, 7));

/// A phone that kept a cart of the day before yesterday.
MemoryDeviceStore _old() => MemoryDeviceStore()
  ..values['cart'] = jsonEncode(
    Cart(
      restaurantId: shamId,
      restaurantName: 'بيت المشاوي',
      lines: _main,
      changedAt: DateTime.now().subtract(const Duration(days: 2)),
    ).toJson(),
  );

Future<void> _toEnd(WidgetTester tester) async {
  final list = find.descendant(
    of: find.byKey(const Key('cart-page')),
    matching: find.byType(Scrollable),
  );
  final at = tester.state<ScrollableState>(list.first).position;
  at.jumpTo(at.maxScrollExtent);
  await tester.pumpAndSettle();
}

Future<void> _take(WidgetTester tester, int line) async {
  await bringIn(tester, cartStep(line, 'less'));
  await tester.tap(cartStep(line, 'less'));
  await tester.pumpAndSettle();
}

final _cases = [
  _case('main'),
  _case('one', lines: [_of(3)]),
  _case(
    'many',
    lines: [
      ..._main,
      _of(4),
      _of(5),
      _of(6, quantity: 2),
      _of(7),
      _of(8, quantity: 3),
    ],
  ),
  _case(
    'long lines',
    restaurant: _longName,
    maximum: 900000,
    lines: [
      _of(
        11,
        quantity: 2,
        options: [
          'مشوي على الفحم مع دبس الرمان والثوم والبهارات الحلبية الخاصة',
          'مطبوخ بالكرز الحامض على الطريقة الحلبية القديمة',
          ..._picks,
        ],
        note:
            'اللحم أقل دهناً من فضلكم، والسلطة والصلصة في علب منفصلة، والخبز '
            'ساخن',
      ),
      _of(12),
      _of(8, quantity: 20),
    ],
  ),
  _case('most', lines: [_of(2, quantity: 20), _of(3)]),
  _case('below', lines: [_of(5), _of(2, quantity: 2)]),
  _case(
    'near',
    lines: [
      _of(3),
      _of(0, options: _picks),
    ],
  ),
  _case('done', lines: [_of(3, quantity: 2), _of(0), _of(2, quantity: 2)]),
  _case('always free', fee: 0),
  _case(
    'no limit',
    lines: [_of(1), _of(8, quantity: 2)],
    minimum: 0,
    free: null,
    maximum: null,
  ),
  _case('above', lines: [_of(10, quantity: 10), _of(2, quantity: 4)]),
  _case('rounded', rounding: -300),
  _case(
    'gone',
    lines: [_of(3), _of(9), _of(2, quantity: 2)],
    prices: {1: null},
    problems: [problem('item_unavailable', line: 1)],
  ),
  _case(
    'price',
    lines: [_of(3, known: 16500), _of(1), _of(2, quantity: 2)],
    prices: {0: 18000},
    problems: [problem('price_changed', line: 0)],
  ),
  _case(
    'option',
    lines: [
      _of(0, options: ['كيلو كامل', 'خبز صاج']),
      _of(3),
    ],
    prices: {0: null},
    problems: [
      problem('option_unavailable', line: 0, options: [orderId(500)]),
    ],
  ),
  _case(
    'mixed',
    lines: [
      _of(3, known: 16500),
      _of(9, quantity: 2),
      _of(0, options: _picks),
      _of(2, quantity: 2),
    ],
    prices: {0: 18000, 1: null, 2: null},
    problems: [
      problem('price_changed', line: 0),
      problem('item_unavailable', line: 1),
      problem('options_invalid', line: 2),
    ],
  ),
  _case(
    'all gone',
    lines: [_of(9)],
    prices: {0: null},
    problems: [problem('item_unavailable', line: 0)],
  ),
  _case('removed', then: (tester) => _take(tester, 1)),
  _case('its end', then: _toEnd),
  _case(
    'closed, its end',
    state: 'closed',
    problems: [problem('restaurant_closed')],
    then: _toEnd,
  ),
  _case(
    'closed and gone',
    lines: [_of(9), _of(3)],
    prices: {0: null},
    state: 'closed',
    problems: [
      problem('restaurant_closed'),
      problem('item_unavailable', line: 0),
    ],
  ),
  _case(
    'paused with words',
    state: 'paused',
    message: 'انقطعت الكهرباء عن الحي، ونتابع مع المطعم.',
    problems: [problem('restaurant_closed')],
  ),
  _case('emptied', lines: [_of(3)], then: (tester) => _take(tester, 0)),
  _case('busy', state: 'busy', problems: [problem('restaurant_closed')]),
  _case('closed', state: 'closed', problems: [problem('restaurant_closed')]),
  _case(
    'holiday',
    state: 'holiday',
    message: 'كل عام وأنتم بخير. نعود إليكم بعد العطلة بقائمة جديدة.',
    problems: [problem('restaurant_closed')],
  ),
  _case('not here', problems: [problem('not_covered')]),
  _case('gone restaurant', answer: const FakeAnswer(404)),
  _case('stop', stop: true, problems: [problem('emergency_stop')]),
  _case('platform', problems: [_opens('platform_closed')]),
  _case('pressure', problems: [problem('no_captain_nearby')]),
  _case('unpriced', problems: [problem('captain_pay_unset')]),
  _case('rates', problems: [problem('rates_unavailable')]),
  _case(
    'gone, scrolled',
    lines: [_of(3), _of(9), ..._main],
    prices: {1: null},
    problems: [problem('item_unavailable', line: 1)],
    then: _toEnd,
  ),
  _case('empty', lines: const []),
  _case('expired', lines: const []),
  _case('counting', waits: true),
  _case('no connection', answer: const FakeAnswer.none()),
  _case('failed', answer: const FakeAnswer(500)),
  _case('no place', place: false),
  _case('code', code: 'FOX20'),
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
  for (final text in find.byType(RichText).evaluate()) {
    final paragraph = text.renderObject! as RenderParagraph;
    expect(paragraph.didExceedMaxLines, isFalse, reason: '${text.widget}');
    // No word is cut in two, nor an amount.
    expect(
      paragraph.size.width + 0.5,
      greaterThanOrEqualTo(
        math.min(paragraph.getMinIntrinsicWidth(double.infinity), size.width),
      ),
      reason: '${text.widget}',
    );
  }
}

/// What is last on the page stands over what floats at its foot.
void _clear(WidgetTester tester) {
  final dock = find.byKey(const Key('cart-foot'));
  final receipt = find.byKey(const Key('cart-receipt'));
  final last = receipt.evaluate().isEmpty
      ? find.byKey(const Key('cart-lines'))
      : receipt;
  expect(
    tester.getRect(last).bottom,
    lessThanOrEqualTo(tester.getRect(dock).top),
  );
}

void main() {
  for (final each in _cases) {
    for (final size in const [Size(390, 844), Size(360, 640)]) {
      for (final large in [false, true]) {
        testWidgets('${each.name}, ${size.width.round()} × '
            '${size.height.round()}${large ? ' with large text' : ''}', (
          tester,
        ) async {
          final app = await cartApp(
            tester,
            each.lines,
            quotes: [each.answer!],
            page: _page,
            restaurant: each.restaurant,
            code: each.code,
            place: each.place,
            device: each.name == 'expired' ? _old() : null,
            size: size,
            textScale: large ? 1.3 : 1,
            textScaler: large ? const AndroidTextCurve() : null,
            before: (app) {
              if (each.stop) {
                app.emergencyStop(
                  active: true,
                  browseMessage:
                      'توقفنا مؤقتاً بسبب العاصفة. تصفّح الآن، واطلب حين نعود.',
                );
              }
            },
          );
          Completer<void>? gate;
          if (each.waits) {
            // The page is here, and the first sum is on its way.
            await tester.tap(find.byKey(const Key('page-back')));
            await tester.pumpAndSettle();
            gate = app.server.gate = Completer<void>();
            await tester.tap(find.byKey(const Key('open-cart')));
            await settle(tester);
          }
          _check(tester, size);
          await each.then?.call(tester);
          _check(tester, size);
          await picture(tester, each.name);
          final page = find.byKey(const Key('cart-page'));
          if (page.evaluate().isNotEmpty && gate == null) {
            await _toEnd(tester);
            _check(tester, size);
            _clear(tester);
            if (['long lines', 'code', 'rounded'].contains(each.name)) {
              await picture(tester, '${each.name}, below');
            }
          }
          gate?.complete();
          app.server.gate = null;
          await tester.pumpAndSettle();
          await app.done(tester);
        });
      }
    }
  }

  // Every movement of the drawing (`MOVES`), and what the slice adds to them.
  final free = [_of(3), _of(0, options: _picks), _of(2, quantity: 2)];
  final long = [..._main, _of(4), _of(5), _of(6, quantity: 2), _of(7)];

  /// Over the restaurant's page, with its cart in the bar.
  void fromBar(
    String name,
    Future<void> Function(
      WidgetTester tester,
      TestApp app,
      Future<void> Function() frame,
    )
    does, {
    bool open = true,
  }) => testWidgets('film: $name', (tester) async {
    final app = await itemApp(
      tester,
      open: null,
      page: {
        ..._page,
        'minimumOrder': try_(15000),
        'freeDeliveryFrom': try_(40000),
      },
      before: (app) =>
          app.server.on(quotePath, [FakeAnswer(200, quoteFor(_main))]),
      cart: (app) => fillCart(app, restaurant: 'بيت المشاوي', lines: _main),
    );
    if (open) {
      await tester.tap(find.byKey(const Key('open-cart')));
      await tester.pumpAndSettle();
    }
    await film(tester, name, (frame) => does(tester, app, frame));
    await app.done(tester);
  });

  Future<void> tap(WidgetTester tester, String key) =>
      tester.tap(find.byKey(Key(key)));

  fromBar('opens', open: false, (tester, _, _) => tap(tester, 'open-cart'));
  fromBar('closes', (tester, _, _) => tap(tester, 'page-back'));
  fromBar('back midway', open: false, (tester, app, frame) async {
    await tap(tester, 'open-cart');
    for (var i = 0; i < 9; i++) {
      await frame();
    }
    app.container.read(routerProvider).pop();
  });
  fromBar('the sum comes', open: false, (tester, app, frame) async {
    final gate = app.server.gate = Completer<void>();
    await tap(tester, 'open-cart');
    for (var i = 0; i < 56; i++) {
      await frame();
    }
    gate.complete();
    app.server.gate = null;
  });

  /// On the cart itself, opened from the home.
  void onCart(
    String name,
    List<CartLine> lines,
    Future<void> Function(WidgetTester tester) does, {
    Future<void> Function(WidgetTester tester)? first,
    Map<String, Object?>? quote,

    /// What is in it after [first], and after the movement.
    List<CartLine>? firstLeaves,
    List<CartLine>? leaves,
  }) => testWidgets('film: $name', (tester) async {
    final app = await cartApp(
      tester,
      lines,
      page: _page,
      restaurant: 'بيت المشاوي',
      quotes: [FakeAnswer(200, quote ?? quoteFor(lines))],
    );
    void answers(List<CartLine>? lines) {
      if (lines == null) return;
      app.server.on(quotePath, [FakeAnswer(200, quoteFor(lines))]);
    }

    answers(firstLeaves);
    await first?.call(tester);
    answers(leaves);
    await film(tester, name, (_) => does(tester));
    await asked(tester);
    await app.done(tester);
  });

  Future<void> down(WidgetTester tester) async {
    await tester.drag(
      find.byKey(const Key('cart-page')),
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();
  }

  Future<void> home(WidgetTester tester) async {
    await tap(tester, 'page-back');
    await tester.pumpAndSettle();
  }

  onCart(
    'opens from the home',
    _main,
    first: home,
    (tester) => tap(tester, 'open-cart'),
  );
  onCart(
    'closes to the home',
    _main,
    first: (tester) async {
      await home(tester);
      await tap(tester, 'open-cart');
      await tester.pumpAndSettle();
    },
    (tester) => tap(tester, 'page-back'),
  );
  onCart(
    'one more',
    _main,
    leaves: [_main[0], _main[1].copyWith(quantity: 2), _main[2]],
    (tester) => tester.tap(cartStep(1, 'more')),
  );
  onCart(
    'past free delivery',
    free,
    leaves: [free[0].copyWith(quantity: 2), ...free.skip(1)],
    (tester) => tester.tap(cartStep(0, 'more')),
  );
  onCart(
    'removes',
    _main,
    leaves: _main.sublist(1),
    (tester) => tester.tap(cartStep(0, 'less')),
  );
  onCart(
    'gives back',
    _main,
    firstLeaves: _main.sublist(1),
    leaves: _main,
    first: (tester) => _take(tester, 0),
    (tester) => tap(tester, 'cart-undo'),
  );
  onCart(
    'leaves for good',
    _main,
    firstLeaves: _main.sublist(1),
    first: (tester) => _take(tester, 0),
    // Until its time is over, and it begins to close.
    (tester) async {
      while (!tester.binding.hasScheduledFrame) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    },
  );
  onCart('removes the last', [
    _of(3),
  ], (tester) => tester.tap(cartStep(0, 'less')));
  onCart(
    'to what waits',
    [_of(9), ...long],
    first: down,
    quote: quoteFor(
      [_of(9), ...long],
      prices: {0: null},
      problems: [problem('item_unavailable', line: 0)],
    ),
    (tester) => tester.tap(cartNext),
  );
  onCart(
    'to the counters',
    [_of(10, quantity: 10), ...long],
    first: down,
    (tester) => tester.tap(cartNext),
  );
  onCart(
    'the card comes down',
    long,
    (tester) =>
        tester.drag(find.byKey(const Key('cart-page')), const Offset(0, -300)),
  );
}
