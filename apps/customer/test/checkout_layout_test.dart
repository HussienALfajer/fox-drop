// Checkout's states under the note (the drawing of 2026-12-30, by its own names)
// on a phone as most have and on a small one, at 100% and at Android's 130%:
// nothing overflows or is cut, what is pressed is 48 high, and the page's end is
// never covered by its foot. Its address and note are looked at in
// checkout_address_layout_test.dart.
import 'dart:async';
import 'dart:math' as math;

import 'package:core_auth/testing.dart';
import 'package:core_push/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/checkout/checkout.dart';
import 'package:customer/src/checkout/quote.dart';
import 'package:customer/src/device.dart';
import 'package:customer/src/location/last_place.dart';
import 'package:customer/src/location/position.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'pictures.dart';
import 'support.dart';

const _longName = 'مطعم ومشاوي بيت العائلة الحلبية الأصيلة، فرع الكورنيش';

CartLine _line(
  int at,
  String name,
  int price, {
  int quantity = 1,
  List<String> options = const [],
  String? note,
}) => cartLine(
  item: orderId(at),
  name: name,
  unitPrice: price,
  quantity: quantity,
  note: note,
  options: {for (final (i, name) in options.indexed) orderId(500 + i): name},
);

final _tawook = _line(
  0,
  'شيش طاووق',
  17500,
  options: ['وجبة لشخص، 4 أسياخ', 'خبز صاج'],
  note: 'بدون ثوم',
);
final _main = [
  _tawook,
  _line(1, 'متبّل', 4500),
  _line(2, 'عيران', 2000, quantity: 2),
];
final _halabi = _line(3, 'كباب حلبي', 18000);
final _fattoush = _line(9, 'فتوش', 5500);
final _long = [
  _line(
    11,
    'صحن العائلة الكبير من المشاوي الحلبية المشكّلة مع الأرز والسلطة',
    275000,
    quantity: 2,
    options: [
      'مشوي على الفحم مع دبس الرمان والثوم والبهارات الحلبية الخاصة',
      'بندورة مشوية',
      'صلصة ثوم',
    ],
  ),
  _line(12, 'كباب بالكرز الحامض على الطريقة القديمة', 127500),
];

const _cash = {'USD': 650, 'SYP': 7840000};
final _codes = [
  codeJson(
    'FOX20',
    percentBp: 2000,
    maxDiscount: 6000,
    minOrder: 20000,
    saves: 5200,
  ),
  codeJson('AHLAN', kind: 'fixed_amount', amount: 2500, saves: 2500),
  codeJson(
    'AILA',
    kind: 'fixed_amount',
    amount: 10000,
    minOrder: 50000,
    hours: {'startMinute': 1080, 'endMinute': 1380},
    lacks: 24000,
  ),
  codeJson(
    'HADIYA',
    kind: 'fixed_amount',
    amount: 30000,
    personal: true,
    saves: 26000,
  ),
];

typedef _Do = Future<void> Function(WidgetTester tester, TestApp app);
typedef _Case = ({
  String name,
  List<CartLine> lines,
  FakeAnswer answer,
  String restaurant,
  String? code,
  double accuracy,
  bool signedIn,
  bool saved,
  bool place,
  void Function(TestApp app)? before,
  _Do? then,
  bool end,
});

_Case _case(
  String name, {
  List<CartLine>? lines,
  Map<int, int?> prices = const {},
  List<Map<String, Object?>> problems = const [],
  Map<String, int> equivalents = _cash,
  String? code,
  int discount = 0,
  bool applies = true,
  List<Map<String, Object?>>? codes,
  (String, int)? suggested,
  int fee = 2000,
  int? maximum = 300000,
  int? free = 40000,
  int rounding = 0,
  String state = 'open',
  String? message,
  FakeAnswer? answer,
  String restaurant = 'بيت المشاوي',
  double accuracy = 12,
  bool signedIn = true,
  bool saved = true,
  bool place = true,
  void Function(TestApp app)? before,
  _Do? then,
  bool end = false,
}) => (
  name: name,
  lines: lines ?? _main,
  answer:
      answer ??
      FakeAnswer(
        200,
        quoteFor(
          lines ?? _main,
          prices: prices,
          problems: problems,
          equivalents: equivalents,
          code: applies ? code : null,
          discount: discount,
          codeAboveItems: code == 'HADIYA',
          codes: codes ?? _codes,
          suggested: suggested,
          fee: fee,
          maximum: maximum,
          free: free,
          rounding: rounding,
          state: state,
          message: message,
          opensAt: state == 'closed' ? DateTime.utc(2027, 1, 4, 5) : null,
          until: state == 'holiday' ? DateTime.utc(2027, 1, 4, 5) : null,
        ),
      ),
  restaurant: restaurant,
  code: code,
  accuracy: accuracy,
  signedIn: signedIn,
  saved: saved,
  place: place,
  before: before,
  then: then,
  end: end,
);

/// One problem, by itself.
_Case _stop(
  String name,
  Map<String, Object?> problem, {
  String state = 'open',
  String? message,
  void Function(TestApp app)? before,
}) => _case(
  name,
  problems: [problem],
  state: state,
  message: message,
  before: before,
);

Future<void> _press(WidgetTester tester, String key) async {
  final what = find.byKey(Key(key));
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
  await tester.tap(what);
  await tester.pumpAndSettle();
}

Future<void> _typeCode(WidgetTester tester, String code) async {
  await _press(tester, 'coupon');
  await tester.enterText(find.byKey(const Key('code-field')), code);
  await tester.pump();
  await tester.tap(find.byKey(const Key('code-apply')));
  await tester.pumpAndSettle();
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

ScrollPosition _page(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const Key('checkout-page')),
            matching: find.byType(Scrollable),
          )
          .first,
    )
    .position;

Future<void> _roll(WidgetTester tester, {required bool end}) async {
  final at = _page(tester);
  at.jumpTo(end ? at.maxScrollExtent : 0);
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, TestApp app) =>
    _press(tester, 'receipt-items');

/// What the second quote says after the first was refused at the sending.
void Function(TestApp app) _changed(Map<String, Object?> now) =>
    (app) => app.server.on(ordersPath, [
      FakeAnswer(409, {'error': 'quote_changed', 'quote': now}),
    ]);

FakeAnswer _refusedCode(String refusal) => FakeAnswer(
  200,
  quoteFor(
    _main,
    codes: _codes,
    problems: [problem('promo_code', refusal: refusal)],
  ),
);

final _many = [_halabi, _fattoush, _tawook];
final _manyProblems = [
  problem('price_changed', line: 0),
  problem('item_unavailable', line: 1),
  problem('option_unavailable', line: 2, options: [orderId(500)]),
];
final _dearer = quoteFor(_main, version: 'v2', fee: 3500, codes: _codes);

final _cases = [
  _case('main1', end: true),
  _case('pSug', suggested: ('FOX20', 5200)),
  _case('pCode', code: 'FOX20', discount: 5200, end: true),
  _case('pUsd', then: (tester, app) => _press(tester, 'pay-in-USD'), end: true),
  _case(
    'pHave',
    then: (tester, app) async {
      await _press(tester, 'pay-in-TRY');
      await _press(tester, 'pay-have-30000');
    },
    end: true,
  ),
  _case(
    'pHaveSyp',
    then: (tester, app) async {
      await _press(tester, 'pay-in-SYP');
      await _press(tester, 'pay-have-exact');
    },
    end: true,
  ),
  _case('pItems', then: _open, end: true),
  _case(
    'pLong',
    lines: _long,
    restaurant: _longName,
    maximum: 900000,
    fee: 12500,
    free: null,
    equivalents: {'USD': 162050, 'SYP': 1947800000},
    code: 'FOX20',
    discount: 6000,
    then: (tester, app) async {
      await _open(tester, app);
      await _press(tester, 'pay-in-SYP');
      await _press(tester, 'pay-have-exact');
    },
    end: true,
  ),
  _case(
    'pFree',
    lines: [
      _halabi,
      _line(3, 'كباب حلبي', 18000, note: 'حار'),
      _tawook,
    ],
    end: true,
  ),
  _case('pOneCash', equivalents: const {}, end: true),
  _case('pTwoCash', equivalents: const {'USD': 650}, end: true),
  _case('rounded', rounding: -300, end: true),
  _case('guest', signedIn: false, saved: false),
  _case('pBell', then: (tester, app) => confirmOrder(tester)),
  _case('pCodes', then: (tester, app) => _press(tester, 'coupon')),
  _case(
    'pCodesBad',
    then: (tester, app) async {
      app.server.on(quotePath, [_refusedCode('unknown_code')]);
      await _typeCode(tester, 'FOX99');
    },
  ),
  _case(
    'pCodesNone',
    codes: const [],
    then: (tester, app) => _press(tester, 'coupon'),
  ),
  _case(
    'pSwap',
    code: 'AHLAN',
    discount: 2500,
    then: (tester, app) async {
      await _press(tester, 'coupon');
      await _press(tester, 'code-apply-FOX20');
    },
  ),
  _case(
    'pRefused',
    code: 'FOX20',
    applies: false,
    problems: [problem('promo_code', refusal: 'budget_reached')],
  ),
  _case(
    'pShort',
    lines: [_halabi],
    code: 'FOX20',
    applies: false,
    problems: [problem('promo_code', refusal: 'below_minimum', amount: 2000)],
  ),
  _case(
    'pAll',
    code: 'HADIYA',
    discount: 26000,
    equivalents: const {},
    end: true,
  ),
  _case(
    'pNothing',
    code: 'HADIYA',
    discount: 26000,
    fee: 0,
    equivalents: const {},
    end: true,
  ),
  _case('pFew', lines: [_line(5, 'حمص بالطحينة', 4000)]),
  _case('pMuch', lines: [_line(10, 'صحن مشاوي مشكّلة', 32000, quantity: 10)]),
  _case(
    'pPrice',
    lines: [_halabi, _main[1]],
    prices: {0: 19500},
    problems: [problem('price_changed', line: 0)],
  ),
  _case(
    'pOption',
    prices: {0: null},
    problems: [problem('options_invalid', line: 0)],
  ),
  _case(
    'pGone',
    lines: [_halabi, _fattoush],
    prices: {1: null},
    problems: [problem('item_unavailable', line: 1)],
    end: true,
  ),
  _case(
    'pUndo',
    lines: [_halabi, _fattoush],
    prices: {1: null},
    problems: [problem('item_unavailable', line: 1)],
    then: (tester, app) async {
      app.server.on(quotePath, [
        FakeAnswer(200, quoteFor([_halabi], codes: _codes)),
      ]);
      await tester.tap(checkoutNext);
      await settle(tester);
    },
  ),
  _case(
    'pMany',
    lines: _many,
    prices: {0: 19500, 1: null, 2: null},
    problems: _manyProblems,
    end: true,
  ),
  _stop('pClosed', problem('restaurant_closed'), state: 'closed'),
  _stop('pBusy', problem('restaurant_closed'), state: 'busy'),
  _stop('pPaused', problem('restaurant_closed'), state: 'paused'),
  _stop('pHoliday', problem('restaurant_closed'), state: 'holiday'),
  _stop(
    'pStop',
    problem(
      'emergency_stop',
      message: 'توقفنا مؤقتاً بسبب العاصفة. تصفّح الآن، واطلب حين نعود.',
    ),
  ),
  _stop(
    'pHours',
    problem('platform_closed', opensAt: DateTime.utc(2027, 1, 4, 7)),
  ),
  _stop('pPressure', problem('no_captain_nearby')),
  _stop('pNotHere', problem('not_covered')),
  _stop('pUnpriced', problem('delivery_unpriced')),
  _stop('a-details', problem('details_missing')),
  _stop('a-terms', problem('terms_pending')),
  _stop('a-limitNew', problem('one_order_at_a_time')),
  _stop('a-limitOld', problem('active_order_limit')),
  _stop('a-dues', problem('dues_unpaid', amount: 12000)),
  _stop(
    'a-blocked',
    problem(
      'account_blocked',
      message: 'مخالفة شروط الاستخدام',
      until: DateTime.utc(2027, 1, 5, 9),
    ),
  ),
  _stop(
    'a-blockedOpen',
    problem('account_blocked', message: 'مخالفة شروط الاستخدام'),
  ),
  _stop('a-update', problem('update_required')),
  _stop('a-care', problem('maintenance')),
  _stop('a-review', problem('review_stop')),
  _stop('a-rates', problem('rates_unavailable')),
  _case('loose', accuracy: 180, saved: false),
  _case(
    'loose, among others',
    accuracy: 180,
    saved: false,
    problems: [problem('terms_pending')],
    end: true,
  ),
  _case('pNet', answer: const FakeAnswer.none(), end: true),
  _case('pBad', answer: const FakeAnswer(500)),
  _case(
    'pChanged',
    before: _changed(_dearer),
    then: (tester, app) async {
      app.server.on(quotePath, [FakeAnswer(200, _dearer)]);
      await confirmOrder(tester);
    },
    end: true,
  ),
  _case(
    'pPrices',
    before: (app) => app.server.on(ordersPath, [
      FakeAnswer(409, {
        'error': 'order_blocked',
        'quote': quoteFor(
          _main,
          prices: {0: 19000},
          problems: [problem('price_changed', line: 0)],
        ),
      }),
    ]),
    then: (tester, app) async {
      app.server.on(quotePath, [
        FakeAnswer(
          200,
          quoteFor(
            [_tawook.copyWith(unitPrice: '19000'), ..._main.skip(1)],
            version: 'v2',
            codes: _codes,
          ),
        ),
      ]);
      await confirmOrder(tester);
    },
  ),
  _case('pLost', then: (tester, app) => confirmOrder(tester), end: true),
  _case(
    'pSave',
    saved: false,
    before: (app) =>
        app.server.on('POST /v1/customer/addresses', [const FakeAnswer.none()]),
    then: (tester, app) async {
      await fillAddress(tester);
      app.container
          .read(checkoutFormProvider.notifier)
          .update((form) => form.copyWith(save: true));
      await tester.pumpAndSettle();
      await confirmOrder(tester);
    },
  ),
  _case(
    'pInvalid',
    saved: false,
    before: (app) => app.server.on(ordersPath, [
      const FakeAnswer(400, {
        'statusCode': 400,
        'message': 'Validation failed',
        'errors': [
          {
            'path': ['unsavedAddress', 'landmark'],
            'message': 'x',
          },
        ],
      }),
    ]),
    then: (tester, app) async {
      await fillAddress(tester);
      await confirmOrder(tester);
    },
  ),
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
    // No word is cut in two, nor an amount. The tests' letters are squares,
    // and the longest word of a sheet's title is wider in them than its row.
    expect(
      paragraph.size.width + 0.5,
      greaterThanOrEqualTo(
        math.min(
          paragraph.getMinIntrinsicWidth(double.infinity),
          size.width * 0.75,
        ),
      ),
      reason: '${text.widget}',
    );
  }
}

/// The receipt's end stands over what floats at the foot.
void _clear(WidgetTester tester) {
  expect(
    tester.getRect(find.byKey(const Key('checkout-receipt'))).bottom,
    lessThanOrEqualTo(
      tester.getRect(find.byKey(const Key('checkout-foot'))).top,
    ),
  );
}

/// Each state on each phone and at each size of text.
void _on(
  String name,
  Future<void> Function(WidgetTester tester, Size size, double scale) body,
) {
  for (final size in const [Size(390, 844), Size(360, 640)]) {
    for (final large in [false, true]) {
      testWidgets(
        '$name, ${size.width.round()} × ${size.height.round()}'
        '${large ? ' with large text' : ''}',
        (tester) => body(tester, size, large ? 1.3 : 1),
      );
    }
  }
}

Future<TestApp> _start(
  WidgetTester tester,
  _Case each,
  Size size,
  double scale, {
  DateTime Function()? clock,
}) => checkoutApp(
  tester,
  signedIn: each.signedIn,
  lines: each.lines,
  restaurant: each.restaurant,
  code: each.code,
  addresses: [if (each.saved) savedAddress(homeAddressId)],
  accuracy: each.accuracy,
  size: size,
  textScale: scale,
  permission: each.name == 'pBell' ? FakeNotificationPermission() : null,
  overrides: [if (clock != null) clockProvider.overrideWithValue(clock)],
  before: (app) {
    app.server
      ..on(quotePath, [each.answer])
      ..on('/v1/customer/contact', [
        const FakeAnswer(200, {'phone': '+963944000000', 'whatsapp': null}),
      ]);
    each.before?.call(app);
  },
);

void main() {
  for (final each in _cases) {
    _on(each.name, (tester, size, scale) async {
      final app = await _start(tester, each, size, scale);
      _check(tester, size);
      await each.then?.call(tester, app);
      _check(tester, size);
      // A sheet is looked at as it stands, a page from its top.
      final sheet = const [
        'pBell',
        'pCodes',
        'pCodesBad',
        'pCodesNone',
        'pSwap',
      ].contains(each.name);
      if (!sheet && each.name != 'pUndo') await _roll(tester, end: false);
      _check(tester, size);
      await picture(tester, each.name);
      if (!sheet && each.name != 'pUndo') {
        await _roll(tester, end: true);
        _check(tester, size);
        _clear(tester);
        if (each.end) await picture(tester, '${each.name}, below');
      }
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await app.done(tester);
    });
  }

  _on('pCount', (tester, size, scale) async {
    final app = await _start(tester, _case('pCount'), size, scale);
    final gate = app.server.gate = Completer<void>();
    app.container.invalidate(quoteProvider);
    await app.container.read(cartProvider.notifier).setCode('AHLAN');
    await settle(tester);
    _check(tester, size);
    await picture(tester, 'pCount');
    final at = _page(tester);
    at.jumpTo(at.maxScrollExtent);
    await settle(tester);
    _check(tester, size);
    await picture(tester, 'pCount, below');
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    await app.done(tester);
  });

  _on('pSend', (tester, size, scale) async {
    final app = await _start(tester, _case('pSend'), size, scale);
    final gate = app.server.gate = Completer<void>();
    await tester.tap(checkoutNext);
    await settle(tester);
    _check(tester, size);
    await picture(tester, 'pSend');
    await tester.pump(const Duration(seconds: 8));
    await settle(tester);
    _check(tester, size);
    await picture(tester, 'pSlow');
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    await app.done(tester);
  });

  _on('lost place', (tester, size, scale) async {
    final app = await checkoutApp(
      tester,
      lines: _main,
      size: size,
      textScale: scale,
      position: FakePositionSource((
        fix: null,
        failure: PositionFailure.failed,
      )),
      before: (app) {
        app.device.values.remove(lastPlaceKey);
        app.server.on(quotePath, [FakeAnswer(200, quoteFor(_main))]);
      },
    );
    expect(find.text('تعذّر تحديد موقعك الآن'), findsOneWidget);
    _check(tester, size);
    await picture(tester, 'place lost');
    await _roll(tester, end: true);
    _check(tester, size);
    await app.done(tester);
  });

  _on('pExpired', (tester, size, scale) async {
    var now = DateTime.now();
    final app = await _start(
      tester,
      _case('pExpired'),
      size,
      scale,
      clock: () => now,
    );
    now = now.add(const Duration(hours: 25));
    await confirmOrder(tester);
    _check(tester, size);
    await picture(tester, 'pExpired');
    await app.done(tester);
  });

  testWidgets('a screen reader hears each part once, in order', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _start(
      tester,
      _case('read', code: 'FOX20', discount: 5200, equivalents: const {}),
      const Size(390, 844),
      1,
    );
    expect(
      tester.getSemantics(checkoutNext),
      isSemantics(
        label: 'تأكيد الطلب، \u2066228 ₺\u2069',
        isButton: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    await tester.ensureVisible(find.byKey(const Key('receipt-items')));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byKey(const Key('receipt-items'))),
      isSemantics(isButton: true, hasExpandedState: true, isExpanded: false),
    );
    await tester.ensureVisible(find.byKey(const Key('pay-have-exact')));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byKey(const Key('pay-have-exact'))),
      isSemantics(
        isInMutuallyExclusiveGroup: true,
        hasCheckedState: true,
        isChecked: false,
      ),
    );
    handle.dispose();
    await app.done(tester);
  });

  testWidgets('a card that comes is read out', (tester) async {
    final app = await _start(tester, _case('live'), const Size(390, 844), 1);
    await confirmOrder(tester);
    final card = tester.getSemantics(find.byKey(const Key('checkout-card')));
    expect(card, isSemantics(isLiveRegion: true));
    await app.done(tester);
  });

  // The movements (`MOVES` of the drawing), by their names in it.

  /// Over the restaurant's page; [open] when checkout is there already.
  void moves(
    String name,
    Future<void> Function(
      WidgetTester tester,
      TestApp app,
      Future<void> Function() frame,
    )
    does, {
    bool open = true,
    bool saved = true,
    Map<String, Object?>? quote,
    Future<void> Function(WidgetTester tester, TestApp app)? first,
    Duration lasts = const Duration(milliseconds: 700),
    int every = 1,
  }) => testWidgets('film: $name', (tester) async {
    final app = await itemApp(
      tester,
      open: null,
      signedIn: true,
      overrides: [
        positionSourceProvider.overrideWithValue(FakePositionSource()),
      ],
      before: (app) {
        app
          ..addresses([if (saved) savedAddress(homeAddressId)])
          ..readyNotes(readyNotes);
        app.server
          ..on(quotePath, [
            FakeAnswer(
              200,
              quote ?? quoteFor(_main, equivalents: _cash, codes: _codes),
            ),
          ])
          ..on(ordersPath, [
            FakeAnswer(200, {'order': orderJson()}),
          ])
          ..on('/v1/customer/orders/$runningId', [
            FakeAnswer(200, {'order': orderJson()}),
          ])
          ..on('/v1/customer/orders/active', [
            const FakeAnswer(200, {'orders': <Object>[]}),
          ]);
      },
      cart: (app) => fillCart(app, restaurant: 'بيت المشاوي', lines: _main),
    );
    await tester.tap(find.byKey(const Key('open-cart')));
    await tester.pumpAndSettle();
    if (open) {
      await tester.tap(cartNext);
      await tester.pumpAndSettle();
    }
    await first?.call(tester, app);
    await film(
      tester,
      name,
      (frame) => does(tester, app, frame),
      lasts: lasts,
      every: every,
    );
    await app.done(tester);
  });

  Future<void> tap(WidgetTester tester, String key) =>
      tester.tap(find.byKey(Key(key)));
  Future<void> show(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  moves('opens', open: false, (tester, _, _) => tester.tap(cartNext));
  moves('closes', (tester, _, _) => tap(tester, 'page-back'));
  moves('back midway', open: false, (tester, app, frame) async {
    await tester.tap(cartNext);
    for (var i = 0; i < 9; i++) {
      await frame();
    }
    app.container.read(routerProvider).pop();
  });
  moves(
    'the code',
    quote: quoteFor(
      _main,
      equivalents: _cash,
      codes: _codes,
      suggested: ('FOX20', 5200),
    ),
    first: (tester, app) async {
      app.server.on(quotePath, [
        FakeAnswer(
          200,
          quoteFor(
            _main,
            equivalents: _cash,
            codes: _codes,
            code: 'FOX20',
            discount: 5200,
          ),
        ),
      ]);
      await show(tester, 'coupon-act');
    },
    (tester, _, _) => tap(tester, 'coupon-act'),
  );
  moves(
    'another receives it',
    saved: false,
    first: (tester, _) => show(tester, 'add-recipient'),
    (tester, _, _) => tap(tester, 'add-recipient'),
  );
  moves(
    'the items open',
    first: (tester, _) => show(tester, 'receipt-items'),
    (tester, _, _) => tap(tester, 'receipt-items'),
  );
  moves(
    'a currency',
    first: (tester, _) => show(tester, 'pay-in-USD'),
    (tester, _, _) => tap(tester, 'pay-in-USD'),
  );
  moves(
    'what stops it',
    first: (_, app) async => app.server.on(quotePath, [
      FakeAnswer(
        200,
        quoteFor(_main, codes: _codes, problems: [problem('terms_pending')]),
      ),
    ]),
    (_, app, _) => app.container.read(cartProvider.notifier).setCode('X'),
  );
  moves(
    'what is missing',
    saved: false,
    lasts: const Duration(milliseconds: 1300),
    every: 2,
    first: (tester, _) => _roll(tester, end: true),
    (tester, _, _) => tester.tap(checkoutNext),
  );
  moves(
    'sent',
    lasts: const Duration(milliseconds: 1500),
    every: 2,
    first: (tester, _) => _roll(tester, end: true),
    (tester, _, _) => tester.tap(checkoutNext),
  );
}
