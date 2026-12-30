// Checkout as it is used (CU §10.3 to §10.7): the code and its sheet, the
// receipt, what is paid with, the button at the foot, and where each reason
// leads.
import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/checkout/checkout.dart';
import 'package:customer/src/checkout/quote.dart';
import 'package:customer/src/location/last_place.dart';
import 'package:customer/src/location/position.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

final _lines = [cartLine(quantity: 3)];
final _codes = [
  codeJson(
    'FOX20',
    percentBp: 2000,
    maxDiscount: 6000,
    minOrder: 15000,
    saves: 3900,
  ),
  codeJson('AHLAN', kind: 'fixed_amount', amount: 2500, saves: 2500),
  codeJson('AILA', kind: 'fixed_amount', amount: 10000, lacks: 30500),
];

Map<String, Object?> _quote({
  String? code,
  int discount = 0,
  List<Map<String, Object?>> problems = const [],
  List<Map<String, Object?>>? codes,
  (String, int)? suggested,
  Map<String, int> equivalents = const {},
  int fee = 2000,
}) => quoteFor(
  _lines,
  code: code,
  discount: discount,
  problems: problems,
  codes: codes ?? _codes,
  suggested: suggested,
  equivalents: equivalents,
  fee: fee,
);

Map<String, Object?> _refused(String refusal, {int? amount}) => _quote(
  problems: [problem('promo_code', refusal: refusal, amount: amount)],
);

Future<TestApp> _open(
  WidgetTester tester, {
  List<Map<String, Object?>>? quotes,
  bool signedIn = true,
  String? code,
  List<CartLine>? lines,
  void Function(TestApp app)? before,
  FakePositionSource? position,
}) => checkoutApp(
  tester,
  signedIn: signedIn,
  lines: lines ?? _lines,
  code: code,
  position: position,
  addresses: [if (signedIn) savedAddress(homeAddressId)],
  before: (app) {
    // The first is the cart's own; the saved address then moves the place a
    // little, so checkout and the cart under it both ask again.
    final [first, ...then] = quotes ?? [_quote()];
    app.server.on(quotePath, [
      FakeAnswer(200, _quote()),
      for (var at = 0; at < (signedIn ? 3 : 1); at++) FakeAnswer(200, first),
      for (final quote in then) FakeAnswer(200, quote),
    ]);
    before?.call(app);
  },
);

Future<void> _tap(WidgetTester tester, String key) async {
  final what = find.byKey(Key(key));
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
  await tester.tap(what);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String code) async {
  await _tap(tester, 'coupon');
  await tester.enterText(find.byKey(const Key('code-field')), code);
  await tester.pump();
  await tester.tap(find.byKey(const Key('code-apply')));
  await tester.pumpAndSettle();
}

String? _code(TestApp app) =>
    app.container.read(cartProvider).value?.cart?.code;
Finder _in(String key, String text) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.textContaining(text, findRichText: true),
);
String _path(TestApp app) => app.container.read(routerProvider).state.uri.path;

void main() {
  group('a typed code', () {
    for (final (refusal, amount, text) in [
      ('unknown_code', null, 'الكود غير صحيح'),
      ('not_valid_now', null, 'الكود غير صالح الآن'),
      ('below_minimum', 2000, 'لاستخدام هذا الكود'),
      ('not_for_restaurant', null, 'هذا الكود لا يعمل مع هذا المطعم'),
      ('first_order_only', null, 'هذا الكود للطلب الأول فقط'),
      ('used_before', null, 'استخدمت هذا الكود من قبل'),
      ('uses_ended', null, 'انتهت استخدامات هذا الكود'),
      ('budget_reached', null, 'الكود غير متاح اليوم'),
    ]) {
      testWidgets('$refusal: said under the field, the cart untouched', (
        tester,
      ) async {
        final app = await _open(
          tester,
          quotes: [
            _quote(),
            _refused(refusal, amount: amount),
          ],
        );
        await _type(tester, 'FOX99');
        expect(_in('code-error', text), findsOneWidget);
        expect(find.byKey(const Key('code-field')), findsOneWidget);
        expect(_code(app), isNull);
        await app.done(tester);
      });
    }

    testWidgets('that is accepted goes into the cart, tidied', (tester) async {
      final app = await _open(
        tester,
        quotes: [
          _quote(),
          _quote(code: 'FOX20', discount: 3900),
        ],
      );
      await _type(tester, ' fox٢٠ ');
      expect(find.byKey(const Key('code-field')), findsNothing);
      expect(_code(app), 'FOX20');
      expect(app.bodyOf(quotePath, index: 4)['code'], 'FOX20');
      expect(_in('coupon', 'وفّرت'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('without an answer is not refused', (tester) async {
      final app = await _open(
        tester,
        before: (app) => app.server.on(quotePath, [
          FakeAnswer(200, _quote()),
          FakeAnswer(200, _quote()),
          const FakeAnswer.none(),
        ]),
      );
      await _type(tester, 'FOX20');
      expect(
        _in('code-error', 'تعذّر التحقق من الكود. حاول مرة أخرى.'),
        findsOneWidget,
      );
      expect(_code(app), isNull);
      await app.done(tester);
    });

    testWidgets('nothing typed asks nothing', (tester) async {
      final app = await _open(tester);
      final asked = app.server.to(quotePath).length;
      await _type(tester, '  ');
      expect(_in('code-error', 'اكتب الكود أولاً'), findsOneWidget);
      expect(app.server.to(quotePath), hasLength(asked));
      await app.done(tester);
    });

    testWidgets('the applied one again only closes the sheet', (tester) async {
      final app = await _open(
        tester,
        code: 'FOX20',
        quotes: [_quote(code: 'FOX20', discount: 3900)],
      );
      final asked = app.server.to(quotePath).length;
      await _type(tester, 'fox20');
      expect(find.byKey(const Key('code-field')), findsNothing);
      expect(app.server.to(quotePath), hasLength(asked));
      expect(_code(app), 'FOX20');
      await app.done(tester);
    });
  });

  group('another code in its place', () {
    for (final replaces in [true, false]) {
      testWidgets(replaces ? 'is asked about, and replaces it' : 'or not', (
        tester,
      ) async {
        final app = await _open(
          tester,
          code: 'AHLAN',
          quotes: [_quote(code: 'AHLAN', discount: 2500)],
        );
        await _tap(tester, 'coupon');
        await _tap(tester, 'code-apply-FOX20');
        expect(
          find.textContaining('هل تستبدله بالكود', findRichText: true),
          findsOneWidget,
        );
        expect(_code(app), 'AHLAN');
        await _tap(tester, replaces ? 'code-replace' : 'code-keep');
        expect(_code(app), replaces ? 'FOX20' : 'AHLAN');
        await app.done(tester);
      });
    }
  });

  testWidgets('a suggestion waits for «تطبيق»', (tester) async {
    final app = await _open(
      tester,
      quotes: [
        _quote(suggested: ('FOX20', 3900)),
        _quote(code: 'FOX20', discount: 3900),
      ],
    );
    expect(_in('coupon', 'لديك كود يوفر عليك'), findsOneWidget);
    expect(_code(app), isNull);
    await _tap(tester, 'coupon-act');
    expect(_code(app), 'FOX20');
    await app.done(tester);
  });

  testWidgets('the codes of the customer, and those that lack a little', (
    tester,
  ) async {
    final app = await _open(tester);
    expect(_in('coupon', 'لديك كودان متاحان'), findsOneWidget);
    await _tap(tester, 'coupon');
    expect(_in('code-available-FOX20', 'يوفر عليك'), findsOneWidget);
    expect(_in('code-available-AILA', 'لاستخدام هذا الكود'), findsOneWidget);
    expect(find.byKey(const Key('code-apply-AILA')), findsNothing);
    await app.done(tester);
  });

  testWidgets('without codes the sheet says when there are', (tester) async {
    final app = await _open(tester, quotes: [_quote(codes: const [])]);
    expect(_in('coupon', 'أدخل الكود إن كان لديك'), findsOneWidget);
    await _tap(tester, 'coupon');
    expect(find.text('حين يصلك كود من FOX DROP ستجده هنا.'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a refused code is removed from the button', (tester) async {
    final app = await _open(
      tester,
      code: 'FOX20',
      quotes: [_refused('budget_reached'), _quote()],
    );
    expect(find.text('إزالة الكود'), findsOneWidget);
    await confirmOrder(tester);
    expect(_code(app), isNull);
    expect(app.server.to(ordersPath), isEmpty);
    await app.done(tester);
  });

  testWidgets('one that stopped at the confirmation blocks until removed', (
    tester,
  ) async {
    final app = await _open(
      tester,
      code: 'FOX20',
      quotes: [
        _quote(code: 'FOX20', discount: 3900),
        _refused('uses_ended'),
        _quote(),
      ],
      before: (app) => app.server.on(ordersPath, [
        FakeAnswer(409, {
          'error': 'order_blocked',
          'quote': _refused('uses_ended'),
        }),
      ]),
    );
    await confirmOrder(tester);
    expect(_in('checkout-card', 'انتهت استخدامات هذا الكود'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a guest signs in for a code and comes back', (tester) async {
    final app = await _open(tester, signedIn: false);
    app.signInAnswers();
    expect(_in('coupon', 'سجّل الدخول لاستخدام الأكواد'), findsOneWidget);
    await _tap(tester, 'coupon');
    expect(_path(app), '/sign-in');
    await app.signIn(tester);
    await app.leaveSignIn(tester);
    expect(_path(app), '/checkout');
    await app.done(tester);
  });

  group('the receipt', () {
    testWidgets('has its lines behind its head', (tester) async {
      final app = await _open(
        tester,
        lines: [
          cartLine(quantity: 3, note: 'بدون بصل', options: {largeId: 'كبير'}),
        ],
      );
      expect(find.text('طلبك من مطعم الشام'), findsOneWidget);
      expect(find.text('3 قطع'), findsOneWidget);
      expect(find.text('كبير'), findsNothing);
      await _tap(tester, 'receipt-items');
      expect(find.text('كبير'), findsOneWidget);
      expect(find.text('ملاحظة: بدون بصل'), findsOneWidget);
      await _tap(tester, 'receipt-edit');
      expect(_path(app), '/cart');
      await app.done(tester);
    });

    testWidgets('has each amount, the discount and the rounding with a sign', (
      tester,
    ) async {
      final app = await _open(
        tester,
        code: 'FOX20',
        quotes: [
          quoteFor(_lines, code: 'FOX20', discount: 3900, rounding: -100),
        ],
      );
      expect(rolling('195 ₺'), findsWidgets);
      expect(rolling('−39 ₺'), findsOneWidget);
      // One under the other, at the end of the paper.
      final receipt = find.byKey(const Key('checkout-receipt'));
      final ends = {
        for (final amount in ['195 ₺', '20 ₺', '−39 ₺', '−1 ₺', '175 ₺'])
          tester
              .getRect(
                find.descendant(of: receipt, matching: rolling(amount)).first,
              )
              .left
              .round(),
      };
      expect(ends, hasLength(1));
      expect(rolling('−1 ₺'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('warns of a code larger than the items', (tester) async {
      final app = await _open(
        tester,
        code: 'HADIYA',
        quotes: [
          quoteFor(
            _lines,
            code: 'HADIYA',
            discount: 19500,
            codeAboveItems: true,
          ),
        ],
      );
      expect(
        find.text('قيمة الكود أكبر من قيمة الأصناف، ولا يُستعاد الفرق'),
        findsOneWidget,
      );
      await app.done(tester);
    });
  });

  group('what is paid with', () {
    final quote = _quote(equivalents: {'USD': 500, 'SYP': 6000000});

    testWidgets('a row for each currency, remembered, without a new quote', (
      tester,
    ) async {
      final app = await _open(tester, quotes: [quote]);
      final asked = app.server.to(quotePath).length;
      expect(
        find.text('اختر العملة ليجهّز الكابتن الباقي. اختيارك لا يُلزمك.'),
        findsOneWidget,
      );
      await _tap(tester, 'pay-in-USD');
      expect(app.device.values['checkout.pay_in'], 'USD');
      expect(app.server.to(quotePath), hasLength(asked));
      await _tap(tester, 'pay-have-1000');
      expect(
        find.textContaining('نطلب من الكابتن تجهيز الباقي', findRichText: true),
        findsOneWidget,
      );
      await confirmOrder(tester);
      final body = app.bodyOf(ordersPath);
      expect((body['payIn'], body['payWith']), ('USD', '1000'));
      await app.done(tester);
    });

    testWidgets('another currency lets the amount go', (tester) async {
      final app = await _open(tester, quotes: [quote]);
      await _tap(tester, 'pay-in-USD');
      await _tap(tester, 'pay-have-1000');
      await _tap(tester, 'pay-in-TRY');
      expect(app.container.read(checkoutFormProvider).have, isNull);
      await _tap(tester, 'pay-in-none');
      expect(app.device.values['checkout.pay_in'], isNull);
      await app.done(tester);
    });

    testWidgets('a total that passes the amount lets it go for good', (
      tester,
    ) async {
      final app = await _open(
        tester,
        quotes: [_quote(), _quote(fee: 9000), _quote()],
      );
      await _tap(tester, 'pay-have-25000');
      expect(app.container.read(checkoutFormProvider).have, isNotNull);
      app.container.invalidate(quoteProvider);
      await tester.pumpAndSettle();
      expect(app.container.read(checkoutFormProvider).have, isNull);
      app.container.invalidate(quoteProvider);
      await tester.pumpAndSettle();
      expect(app.container.read(checkoutFormProvider).have, isNull);
      await app.done(tester);
    });

    testWidgets('with one currency only the amount is asked', (tester) async {
      final app = await _open(tester);
      expect(find.byKey(const Key('pay-in-TRY')), findsNothing);
      expect(find.byKey(const Key('pay-have-exact')), findsOneWidget);
      await _tap(tester, 'pay-have-exact');
      expect(
        find.textContaining('لن تحتاج إلى باقٍ', findRichText: true),
        findsOneWidget,
      );
      await app.done(tester);
    });

    testWidgets('nothing due asks nothing', (tester) async {
      final app = await _open(
        tester,
        code: 'ALL',
        quotes: [_quote(code: 'ALL', discount: 21500)],
      );
      expect(find.text('لن تدفع شيئاً'), findsOneWidget);
      expect(find.byKey(const Key('pay-have-exact')), findsNothing);
      await app.done(tester);
    });
  });

  group('the foot', () {
    testWidgets('says how it is paid, and further down where it goes', (
      tester,
    ) async {
      final app = await _open(tester);
      expect(_in('checkout-foot', 'تدفع نقداً عند الاستلام'), findsOneWidget);
      await tester.drag(
        find.byKey(const Key('checkout-page')),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      expect(_in('checkout-foot', 'البيت، حي المحطة'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('tells a guest that their number comes next', (tester) async {
      final app = await _open(tester, signedIn: false);
      expect(
        _in('checkout-foot', 'نطلب رقمك بعد هذا، ثم تعود إلى هنا لتؤكد'),
        findsOneWidget,
      );
      await app.done(tester);
    });

    testWidgets('does not send while the total is on its way', (tester) async {
      final app = await _open(tester);
      app.server.gate = Completer();
      app.container.invalidate(quoteProvider);
      await settle(tester);
      expect(checkoutNextOn(tester), isFalse);
      app.server.gate!.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(checkoutNextOn(tester), isTrue);
      await app.done(tester);
    });

    testWidgets('scrolled away it tells the reasons, and leads to them', (
      tester,
    ) async {
      final app = await _open(
        tester,
        quotes: [
          _quote(problems: [problem('terms_pending'), problem('review_stop')]),
        ],
      );
      expect(find.byKey(const Key('checkout-foot-card')), findsNothing);
      await tester.drag(
        find.byKey(const Key('checkout-page')),
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      expect(
        _in('checkout-foot-card', 'أمران يحتاجان إلى قرارك'),
        findsOneWidget,
      );
      await confirmOrder(tester);
      expect(_path(app), '/checkout');
      expect(find.byKey(const Key('checkout-foot-card')), findsNothing);
      expect(
        tester.getTopLeft(find.byKey(const Key('checkout-card'))).dy,
        greaterThan(0),
      );
      await app.done(tester);
    });

    testWidgets('slow, it says that leaving does not cancel', (tester) async {
      final app = await _open(tester);
      app.server.gate = Completer();
      await tester.tap(checkoutNext);
      await settle(tester);
      expect(find.text('جارٍ إرسال طلبك…'), findsOneWidget);
      expect(find.textContaining('خروجك من هنا لا يلغي الطلب'), findsNothing);
      await tester.pump(const Duration(seconds: 8));
      await settle(tester);
      expect(find.textContaining('خروجك من هنا لا يلغي الطلب'), findsOneWidget);
      app.server.gate!.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      await app.done(tester);
    });
  });

  group('while it is sent, or has no answer', () {
    testWidgets('nothing of it can be changed', (tester) async {
      final app = await _open(tester);
      await confirmOrder(tester);
      for (final key in ['address-card', 'note-do_not_knock', 'coupon']) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(key)), warnIfMissed: false);
        await tester.pumpAndSettle();
        // It leads to the card that says why.
        expect(
          tester.getTopLeft(find.byKey(const Key('checkout-card'))).dy,
          greaterThan(0),
          reason: key,
        );
      }
      expect(app.container.read(checkoutFormProvider).readyNotes, isEmpty);
      expect(find.byKey(const Key('code-field')), findsNothing);
      // What it is made of can still be read.
      await _tap(tester, 'receipt-items');
      expect(find.text('شاورما دجاج'), findsOneWidget);
      expect(find.byKey(const Key('receipt-edit')), findsNothing);
      await app.done(tester);
    });
  });

  group('the lines that wait', () {
    final two = [
      cartLine(quantity: 3),
      cartLine(item: fulId, name: 'فتوش', unitPrice: 5500),
    ];
    final asked = quoteFor(
      two,
      prices: {0: 7000, 1: null},
      problems: [
        problem('price_changed', line: 0),
        problem('item_unavailable', line: 1),
      ],
    );

    testWidgets('each has its own small button, and a delete is undone', (
      tester,
    ) async {
      final app = await _open(tester, lines: two, quotes: [asked]);
      await _tap(tester, 'checkout-reason-1');
      expect(app.container.read(cartProvider).value!.cart!.lines, hasLength(1));
      expect(_in('checkout-undo', 'حذفت فتوش'), findsOneWidget);
      await tester.ensureVisible(find.text('تراجع'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تراجع'));
      await tester.pumpAndSettle();
      expect(app.container.read(cartProvider).value!.cart!.lines, hasLength(2));
      await _tap(tester, 'checkout-reason-0');
      expect(
        app.container.read(cartProvider).value!.cart!.lines.first.unitPrice,
        '7000',
      );
      await app.done(tester);
    });
  });

  group('where a reason leads', () {
    testWidgets('the dues to the office, with what is owed', (tester) async {
      final app = await _open(
        tester,
        quotes: [
          _quote(problems: [problem('dues_unpaid', amount: 12000)]),
        ],
        before: (app) => app.accountState(
          office: {
            'latitude': 36.58,
            'longitude': 37.04,
            'hours': <Object>[],
            'timeZone': 'Asia/Damascus',
            'open': false,
            'closesAt': null,
            'opensAt': null,
          },
        ),
      );
      await confirmOrder(tester);
      expect(find.text('المكتب'), findsOneWidget);
      expect(find.byKey(const Key('office-map')), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('an order that runs to «طلباتي»', (tester) async {
      final app = await _open(
        tester,
        quotes: [
          _quote(problems: [problem('one_order_at_a_time')]),
        ],
        before: (app) => app.server.on('GET /v1/customer/orders', [
          const FakeAnswer(200, {'orders': <Object>[], 'next': null}),
        ]),
      );
      await confirmOrder(tester);
      expect(_path(app), '/orders');
      await app.done(tester);
    });

    testWidgets('a position that was not found is looked for again', (
      tester,
    ) async {
      final position = FakePositionSource((
        fix: null,
        failure: PositionFailure.failed,
      ));
      final app = await _open(
        tester,
        position: position,
        signedIn: false,
        before: (app) => app.device.values.remove(lastPlaceKey),
      );
      expect(find.text('تعذّر تحديد موقعك الآن'), findsOneWidget);
      position.result = (fix: const PositionFix(azaz, 12), failure: null);
      await confirmOrder(tester);
      expect(find.text('تعذّر تحديد موقعك الآن'), findsNothing);
      await app.done(tester);
    });
  });

  testWidgets('a restaurant that is gone has the cart\'s own page', (
    tester,
  ) async {
    final app = await _open(
      tester,
      before: (app) => app.server.on(quotePath, [
        FakeAnswer(200, _quote()),
        const FakeAnswer(404, {'error': 'unknown_restaurant'}),
      ]),
    );
    expect(find.byKey(const Key('cart-browse')), findsOneWidget);
    expect(find.byType(FoxButton), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('the form never shows for a place that is saved', (tester) async {
    final app = await itemApp(
      tester,
      open: null,
      signedIn: true,
      before: (app) {
        app.addresses([savedAddress(homeAddressId)]);
        app.server.on(quotePath, [FakeAnswer(200, _quote())]);
      },
      cart: (app) => fillCart(app, lines: _lines),
    );
    await tester.tap(find.byKey(const Key('open-cart')));
    await tester.pumpAndSettle();
    await tester.tap(cartNext);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byKey(const Key('address-street')), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('address-card')), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('what stops the order takes the place of its button\'s word, '
      'which goes first', (tester) async {
    final app = await _open(
      tester,
      quotes: [
        _quote(),
        _quote(problems: [problem('terms_pending')]),
      ],
    );
    Finder word(String text) =>
        find.descendant(of: checkoutNext, matching: find.text(text));
    expect(word('تأكيد الطلب'), findsOneWidget);
    await app.container.read(cartProvider.notifier).setCode('AHLAN');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    var both = 0;
    while (tester.binding.hasScheduledFrame && both < 60) {
      if (word('تأكيد الطلب').evaluate().isNotEmpty &&
          word('عرض الشروط').evaluate().isNotEmpty) {
        both++;
      }
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(both, greaterThan(3));
    expect(word('تأكيد الطلب'), findsNothing);
    expect(word('عرض الشروط'), findsOneWidget);
    await app.done(tester);
  });
}
