// What checkout says, and what its one button does (CU §5.5, §10.6, Appendix
// C, the drawing of 2026-12-30): each reason alone, the order they are told in,
// several at once, and what came of the last sending.
import 'package:core_api/core_api.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/cart/cart_tells.dart';
import 'package:customer/src/checkout/checkout.dart';
import 'package:customer/src/checkout/checkout_tells.dart';
import 'package:customer/src/checkout/place_order.dart';
import 'package:customer/src/checkout/quote.dart';
import 'package:customer/src/fox/fox_head.dart';
import 'package:customer/src/location/delivery_point.dart';
import 'package:customer/src/location/last_place.dart';
import 'package:customer/src/location/position.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'fakes.dart' show azaz;

final _l10n = lookupAppLocalizations(const Locale('ar'));
final _now = DateTime.utc(2026, 12, 30, 9);

final _kebab = cartLine(name: 'كباب', unitPrice: 18000);
final _salad = cartLine(item: fulId, name: 'فتوش', unitPrice: 5500);
final _tawook = cartLine(
  item: falafelId,
  name: 'شيش طاووق',
  unitPrice: 17500,
  options: {largeId: 'كبير'},
);

Cart _cart(List<CartLine> lines, {String? code}) => Cart(
  restaurantId: shamId,
  restaurantName: 'مطعم الشام',
  lines: lines,
  changedAt: _now,
  code: code,
);

PointChecked _place({
  double? accuracy = 12,
  PointCoverage coverage = PointCoverage.served,
}) => PointChecked(
  point: azaz,
  accuracyMetres: accuracy,
  coverage: coverage,
  zoneName: 'حي المحطة',
);

CartQuote _asked(Cart cart, Map<String, Object?> answer) => CartQuote(
  cart,
  standardSerializers.deserializeWith(Quote.serializer, answer)!,
  point: azaz,
);

SentOrder _sent(Cart cart, Map<String, Object?> answer) => SentOrder(
  key: 'k',
  at: _now,
  body: CustomerPlaceOrderDto(
    (b) => b
      ..restaurantId = cart.restaurantId
      ..lines.replace(requestLines(cart))
      ..appVersion = '0.1.0'
      ..quoteVersion = 'v1',
  ),
  cart: cart,
  quote: _asked(cart, answer).quote,
  place: const LastPlace(
    point: azaz,
    accuracyMetres: 12,
    zoneName: 'حي المحطة',
  ),
  form: const CheckoutForm(),
);

/// [amounts] as `\u2066…\u2069`, which part them from the Arabic around them.
String _plain(String text) => text.replaceAll(RegExp('[\u2066\u2069]'), '');

CheckoutTells _tells({
  List<CartLine>? lines,
  String? code,
  Map<String, Object?>? answer,
  Object? error,
  DeliveryPointState? place,
  PlaceState sending = const PlaceIdle(),
  String? stop,
  bool support = true,
  bool updates = true,
}) {
  final cart = _cart(lines ?? [_kebab], code: code);
  return checkoutTells(
    _l10n,
    cart: cart,
    asked: error != null && answer == null
        ? null
        : _asked(cart, answer ?? quoteFor(cart.lines)),
    error: error,
    place: place ?? _place(),
    sending: sending,
    stop: stop,
    now: _now,
    support: support,
    updates: updates,
  );
}

CheckoutTells _of(
  List<Map<String, Object?>> problems, {
  List<CartLine>? lines,
  String? code,
  String state = 'open',
  Map<int, int?> prices = const {},
  bool support = true,
  bool updates = true,
}) => _tells(
  lines: lines,
  code: code,
  support: support,
  updates: updates,
  answer: quoteFor(
    lines ?? [_kebab],
    problems: problems,
    state: state,
    prices: prices,
  ),
);

final _offline = DioException.connectionError(
  requestOptions: RequestOptions(),
  reason: 'none',
);
final _failed = DioException.badResponse(
  statusCode: 500,
  requestOptions: RequestOptions(),
  response: Response(requestOptions: RequestOptions(), statusCode: 500),
);

/// What stands on the button with the page at its top, and what it does.
(String, CheckoutAct?) _button(CheckoutTells tells, {bool away = false}) {
  final button = tells.button(_l10n, away: away);
  return (button.word, button.act);
}

void _expectOne(
  CheckoutTells tells, {
  required String text,
  String? line,
  required CartTone tone,
  FoxFace? face,
  required String word,
  required CheckoutAct? act,
  (String, CheckoutAct)? second,
}) {
  final one = tells.reasons.single;
  expect(_plain(one.text), text);
  expect(one.line == null ? null : _plain(one.line!), line);
  expect(one.tone, tone);
  if (face != null) expect(one.face, face);
  expect(_button(tells), (word, act));
  // Away or not, one reason keeps its own word.
  expect(_button(tells, away: true), (word, act));
  expect(
    one.second == null ? null : (one.second!.word, one.second!.act),
    second,
  );
}

void main() {
  test('nothing stops it: the order is confirmed', () {
    final tells = _tells();
    expect(tells.reasons, isEmpty);
    expect(_button(tells), ('تأكيد الطلب', CheckoutAct.confirm));
  });

  group('the sum', () {
    test('without a connection', () {
      _expectOne(
        _tells(error: _offline),
        text: 'لا يوجد اتصال بالإنترنت',
        line: 'ما كتبته محفوظ. نحسب المجموع حين يعود الاتصال.',
        tone: CartTone.calm,
        face: FoxFace.sorry,
        word: 'إعادة المحاولة',
        act: CheckoutAct.retry,
      );
    });

    test('that failed', () {
      _expectOne(
        _tells(error: _failed),
        text: 'تعذّر حساب المجموع',
        line: 'ما كتبته محفوظ. حاول مرة أخرى.',
        tone: CartTone.bad,
        word: 'إعادة المحاولة',
        act: CheckoutAct.retry,
      );
    });
  });

  group('the whole order is stopped', () {
    for (final (code, state, text, line, tone, word, act) in [
      (
        'platform_closed',
        'open',
        'FOX DROP لا يستقبل الطلبات الآن',
        null,
        CartTone.calm,
        'تأكيد الطلب',
        null,
      ),
      (
        'not_covered',
        'open',
        'هذا المطعم لا يوصل إلى هذا العنوان',
        null,
        CartTone.warn,
        'تغيير العنوان',
        CheckoutAct.place,
      ),
      (
        'outside_zones',
        'open',
        'هذا المطعم لا يوصل إلى هذا العنوان',
        null,
        CartTone.warn,
        'تغيير العنوان',
        CheckoutAct.place,
      ),
      for (final unpriced in [
        'delivery_unpriced',
        'captain_pay_unset',
        'minimum_not_in_base_currency',
        'price_not_in_base_currency',
      ])
        (
          unpriced,
          'open',
          'لا يمكن الطلب من مطعم الشام الآن',
          'نعمل على إصلاح ذلك. جرّب مطعماً آخر أو عُد بعد قليل.',
          CartTone.warn,
          'مطاعم أخرى',
          CheckoutAct.browse,
        ),
      (
        'rates_unavailable',
        'open',
        'تعذّر حساب المبلغ بالعملات الأخرى الآن',
        'سنحاول مرة أخرى بعد قليل.',
        CartTone.warn,
        'إعادة المحاولة',
        CheckoutAct.retry,
      ),
      (
        'no_captain_nearby',
        'open',
        'الضغط عالٍ الآن، جرّب بعد دقائق',
        null,
        CartTone.warn,
        'إعادة المحاولة',
        CheckoutAct.retry,
      ),
    ]) {
      test(code, () {
        _expectOne(
          _of([problem(code)], state: state),
          text: text,
          line: line,
          tone: tone,
          word: word,
          act: act,
        );
      });
    }

    for (final (state, tone) in [
      ('closed', CartTone.calm),
      ('holiday', CartTone.calm),
      ('busy', CartTone.warn),
      ('paused', CartTone.warn),
    ]) {
      test('the restaurant is $state', () {
        final tells = _of([problem('restaurant_closed')], state: state);
        expect(tells.reasons.single.tone, tone);
        expect(_button(tells), ('تأكيد الطلب', null));
      });
    }

    test('an emergency stop says its own words', () {
      for (final tells in [
        _tells(stop: 'نتوقف قليلاً ونعود قريباً'),
        _of([problem('emergency_stop', message: 'نتوقف قليلاً ونعود قريباً')]),
      ]) {
        _expectOne(
          tells,
          text: 'لا يمكن استقبال الطلبات الآن',
          line: 'نتوقف قليلاً ونعود قريباً',
          tone: CartTone.warn,
          word: 'تأكيد الطلب',
          act: null,
        );
      }
    });

    test('an update, and without its address no button for it', () {
      _expectOne(
        _of([problem('update_required')]),
        text: 'حدّث التطبيق لتتمكن من الطلب',
        tone: CartTone.calm,
        face: FoxFace.smile,
        word: 'تحديث التطبيق',
        act: CheckoutAct.update,
      );
      expect(_button(_of([problem('update_required')], updates: false)), (
        'تأكيد الطلب',
        null,
      ));
    });

    test('maintenance is asked about again', () {
      _expectOne(
        _of([problem('maintenance')]),
        text: 'FOX DROP في صيانة الآن، حاول بعد قليل',
        tone: CartTone.calm,
        face: FoxFace.asleep,
        word: 'إعادة المحاولة',
        act: CheckoutAct.retry,
      );
    });
  });

  group('the account', () {
    for (final (code, text, tone, face, word, act) in [
      (
        'details_missing',
        'أكمل بياناتك لتتمكن من الطلب',
        CartTone.calm,
        FoxFace.smile,
        'إكمال البيانات',
        CheckoutAct.details,
      ),
      (
        'terms_pending',
        'وافق على الشروط الجديدة لتتمكن من الطلب',
        CartTone.calm,
        FoxFace.smile,
        'عرض الشروط',
        CheckoutAct.terms,
      ),
      (
        'one_order_at_a_time',
        'يمكنك طلب واحد في كل مرة حتى يكتمل طلبك الحالي',
        CartTone.warn,
        FoxFace.cooking,
        'طلباتي',
        CheckoutAct.orders,
      ),
      (
        'active_order_limit',
        'وصلت إلى الحد الأقصى للطلبات الجارية',
        CartTone.warn,
        FoxFace.cooking,
        'طلباتي',
        CheckoutAct.orders,
      ),
      (
        'review_stop',
        'حسابك موقوف حتى مراجعة فريق الدعم',
        CartTone.bad,
        FoxFace.sorry,
        'تواصل مع الدعم',
        CheckoutAct.support,
      ),
    ]) {
      test(code, () {
        _expectOne(
          _of([problem(code)]),
          text: text,
          tone: tone,
          face: face,
          word: word,
          act: act,
        );
      });
    }

    test('dues lead to the office, and to the support', () {
      _expectOne(
        _of([problem('dues_unpaid', amount: 12000)]),
        text: 'عليك 120 ₺ لـ FOX DROP. ادفعه في المكتب ليُفك الحظر تلقائياً.',
        tone: CartTone.bad,
        word: 'موقع المكتب',
        act: CheckoutAct.office,
        second: ('تواصل مع الدعم', CheckoutAct.support),
      );
    });

    test('a block says until when, or until further notice', () {
      final until = _of([
        problem(
          'account_blocked',
          message: 'مخالفة شروط الاستخدام',
          until: DateTime.utc(2027, 1, 5, 9),
        ),
      ]);
      expect(until.reasons.single.text, contains('حسابك محظور حتى'));
      expect(_button(until), ('تواصل مع الدعم', CheckoutAct.support));
      final open = _of([
        problem('account_blocked', message: 'مخالفة شروط الاستخدام'),
      ]);
      expect(
        open.reasons.single.text,
        'حسابك محظور: مخالفة شروط الاستخدام. تواصل مع الدعم.',
      );
    });

    test('without a number there is no way to the support', () {
      final block = _of([
        problem('account_blocked', message: 'س'),
      ], support: false);
      expect(_button(block), ('تأكيد الطلب', null));
      final dues = _of([problem('dues_unpaid', amount: 12000)], support: false);
      expect(_button(dues), ('موقع المكتب', CheckoutAct.office));
      expect(dues.reasons.single.second, isNull);
    });
  });

  group('the place', () {
    test('a position worse than 100 m', () {
      _expectOne(
        _tells(place: _place(accuracy: 180)),
        text: 'دقة موقعك 180 م',
        line: 'عدّل الدبوس على الخريطة ليكون العنوان دقيقاً.',
        tone: CartTone.warn,
        face: FoxFace.smile,
        word: 'عدّل الدبوس',
        act: CheckoutAct.adjustPin,
      );
    });

    test('a position that is not found', () {
      _expectOne(
        checkoutTells(
          _l10n,
          cart: _cart([_kebab]),
          asked: null,
          error: null,
          place: const PointUnavailable(PositionFailure.failed),
          sending: const PlaceIdle(),
          stop: null,
          now: _now,
          support: true,
          updates: true,
        ),
        text: 'تعذّر تحديد موقعك الآن',
        line: 'حاول مرة أخرى، أو اختر عنواناً آخر.',
        tone: CartTone.warn,
        word: 'إعادة المحاولة',
        act: CheckoutAct.locate,
        second: ('تغيير العنوان', CheckoutAct.place),
      );
    });

    test('a place the server was not reached about', () {
      final tells = checkoutTells(
        _l10n,
        cart: _cart([_kebab]),
        asked: null,
        error: null,
        place: const PointUnavailable(null),
        sending: const PlaceIdle(),
        stop: null,
        now: _now,
        support: true,
        updates: true,
      );
      expect(tells.reasons.single.text, 'تعذّر الاتصال بالخادم');
      expect(_button(tells), ('إعادة المحاولة', CheckoutAct.locate));
    });
  });

  group('a line that waits', () {
    test('its price', () {
      final tells = _of(
        [problem('price_changed', line: 0)],
        prices: {0: 19000},
      );
      _expectOne(
        tells,
        text: 'تغيّر سعر كباب من 180 ₺ إلى 190 ₺',
        tone: CartTone.warn,
        word: 'موافق على السعر',
        act: CheckoutAct.accept,
      );
      expect(tells.reasons.single.word, 'موافق');
      expect(tells.reasons.single.price, '19000');
      expect(tells.reasons.single.lineKey, _kebab.key);
    });

    test('an item that is gone', () {
      final tells = _of(
        [problem('item_unavailable', line: 1)],
        lines: [_kebab, _salad],
        prices: {1: null},
      );
      _expectOne(
        tells,
        text: 'فتوش لم يعد متوفراً',
        tone: CartTone.bad,
        word: 'حذف الصنف',
        act: CheckoutAct.remove,
      );
      expect(tells.reasons.single.word, 'حذف');
      expect(tells.reasons.single.lineKey, _salad.key);
    });

    test('the only one is not deleted here', () {
      expect(
        _button(_of([problem('item_not_found', line: 0)], prices: {0: null})),
        ('تعديل السلة', CheckoutAct.cart),
      );
    });

    test('a choice that is gone, and choices that changed', () {
      final gone = _of(
        [
          problem('option_unavailable', line: 1, options: [largeId]),
          problem('option_not_found', line: 1, options: [cheeseId]),
        ],
        lines: [_kebab, _tawook],
        prices: {1: null},
      );
      expect(gone.reasons.single.text, '«كبير» لم يعد متوفراً');
      expect(_button(gone), ('تعديل السلة', CheckoutAct.cart));
      final changed = _of(
        [problem('options_invalid', line: 1)],
        lines: [_kebab, _tawook],
        prices: {1: null},
      );
      expect(changed.reasons.single.text, 'تغيّرت خيارات شيش طاووق');
      expect(_button(changed), ('تعديل السلة', CheckoutAct.cart));
    });
  });

  group('the limits', () {
    test('the maximum', () {
      _expectOne(
        _tells(lines: [cartLine(unitPrice: 200000, quantity: 2)]),
        text: 'الحد الأعلى للطلب 3000 ₺. احذف أصنافاً بقيمة 1000 ₺.',
        tone: CartTone.bad,
        word: 'تعديل السلة',
        act: CheckoutAct.cart,
      );
    });

    test('the minimum is the cart\'s own card, with its bar', () {
      final tells = _tells(lines: [cartLine(unitPrice: 6500)]);
      final goal = tells.reasons.single.goal!;
      expect(goal.bar, isNotNull);
      expect(goal.tone, CartTone.goal);
      expect(_button(tells), ('أضف أصنافاً', CheckoutAct.menu));
    });

    test('are not told beside anything before them', () {
      final tells = _of(
        [problem('item_unavailable', line: 1)],
        lines: [cartLine(unitPrice: 6500), _salad],
        prices: {1: null},
      );
      expect(tells.reasons.single.text, 'فتوش لم يعد متوفراً');
    });
  });

  group('the code', () {
    for (final (refusal, text) in [
      ('unknown_code', 'الكود غير صحيح'),
      ('not_valid_now', 'الكود غير صالح الآن'),
      ('not_for_restaurant', 'هذا الكود لا يعمل مع هذا المطعم'),
      ('first_order_only', 'هذا الكود للطلب الأول فقط'),
      ('used_before', 'استخدمت هذا الكود من قبل'),
      ('uses_ended', 'انتهت استخدامات هذا الكود'),
      ('budget_reached', 'الكود غير متاح اليوم'),
    ]) {
      test(refusal, () {
        _expectOne(
          _of([problem('promo_code', refusal: refusal)], code: 'FOX20'),
          text: '$text: FOX20',
          line: 'أزله لترسل الطلب من دونه، أو اختر كوداً آخر.',
          tone: CartTone.bad,
          face: FoxFace.sorry,
          word: 'إزالة الكود',
          act: CheckoutAct.dropCode,
        );
      });
    }

    test('below its minimum', () {
      _expectOne(
        _of([
          problem('promo_code', refusal: 'below_minimum', amount: 2000),
        ], code: 'FOX20'),
        text: 'أضف 20 ₺ لاستخدام الكود FOX20',
        tone: CartTone.warn,
        face: FoxFace.smile,
        word: 'إزالة الكود',
        act: CheckoutAct.dropCode,
        second: ('أضف أصنافاً', CheckoutAct.menu),
      );
    });
  });

  test('a problem without a word of its own is never silent', () {
    // One about a line this cart does not have.
    final tells = _of([problem('item_not_found', line: 7)]);
    expect(tells.reasons, hasLength(1));
    expect(_button(tells), ('إعادة المحاولة', CheckoutAct.retry));
  });

  group('the order they are told in', () {
    final two = [_kebab, _salad];
    CheckoutTells of(
      List<Map<String, Object?>> problems, {
      double accuracy = 12,
      List<CartLine>? lines,
      Map<int, int?> prices = const {},
      Object? error,
    }) => _tells(
      lines: lines ?? two,
      code: 'FOX20',
      place: _place(accuracy: accuracy),
      error: error,
      answer: quoteFor(lines ?? two, problems: problems, prices: prices),
    );
    List<CheckoutAct?> acts(CheckoutTells tells) => [
      for (final reason in tells.reasons) reason.act,
    ];
    final code = problem('promo_code', refusal: 'used_before');

    test('a failed sum stands alone', () {
      expect(acts(of([problem('maintenance')], error: _failed)), [
        CheckoutAct.retry,
      ]);
      expect(
        of([problem('maintenance')], error: _failed).reasons.single.text,
        'تعذّر حساب المجموع',
      );
    });

    test('a stop of the whole order stands alone', () {
      expect(
        acts(of([code, problem('details_missing'), problem('not_covered')])),
        [CheckoutAct.place],
      );
    });

    test('the account, then the position', () {
      expect(acts(of([problem('terms_pending')], accuracy: 180)), [
        CheckoutAct.terms,
        CheckoutAct.adjustPin,
      ]);
    });

    test('the position, then the lines', () {
      expect(
        acts(
          of(
            [problem('price_changed', line: 0)],
            accuracy: 180,
            prices: {0: 19000},
          ),
        ),
        [CheckoutAct.adjustPin, CheckoutAct.accept],
      );
    });

    test('the lines in their own order, then the code', () {
      expect(
        acts(
          of(
            [
              code,
              problem('item_unavailable', line: 1),
              problem('price_changed', line: 0),
            ],
            prices: {0: 19000, 1: null},
          ),
        ),
        [CheckoutAct.accept, CheckoutAct.remove, CheckoutAct.dropCode],
      );
    });

    test('the minimum, then the code', () {
      expect(acts(of([code], lines: [cartLine(unitPrice: 6500)])), [
        CheckoutAct.menu,
        CheckoutAct.dropCode,
      ]);
    });

    test('the last sending comes after all of it', () {
      final cart = _cart(two, code: 'FOX20');
      final tells = _tells(
        lines: two,
        code: 'FOX20',
        answer: quoteFor(two, problems: [code]),
        sending: PlaceRefused(
          PlaceRefusal.other,
          sent: _sent(cart, quoteFor(two)),
        ),
      );
      expect(acts(tells), [CheckoutAct.dropCode]);
    });
  });

  group('several at once', () {
    test('two are counted, with the first on the button', () {
      final tells = _of([problem('terms_pending'), problem('review_stop')]);
      expect(tells.text(_l10n), 'أمران يحتاجان إلى قرارك');
      expect(tells.tone, CartTone.bad);
      expect(tells.face, FoxFace.sorry);
      expect(_button(tells), ('عرض الشروط', CheckoutAct.terms));
      expect(_button(tells, away: true), ('راجعها', CheckoutAct.review));
    });

    test('three, none of them bad', () {
      final tells = _of([
        problem('terms_pending'),
        problem('details_missing'),
        problem('one_order_at_a_time'),
      ]);
      expect(tells.text(_l10n), '3 أمور تحتاج إلى قرارك');
      expect(tells.tone, CartTone.warn);
    });

    test('ten', () {
      final lines = [
        for (var at = 0; at < 10; at++)
          cartLine(item: orderId(at), name: 'صنف $at', unitPrice: 9000),
      ];
      final tells = _tells(
        lines: lines,
        answer: quoteFor(
          lines,
          prices: {for (var at = 0; at < 10; at++) at: 9100},
          problems: [
            for (var at = 0; at < 10; at++) problem('price_changed', line: at),
          ],
        ),
      );
      expect(tells.reasons, hasLength(10));
      expect(tells.text(_l10n), '10 أمور تحتاج إلى قرارك');
      final button = tells.button(_l10n, away: false);
      expect(button.act, CheckoutAct.accept);
      expect(button.reason?.lineKey, lines.first.key);
    });

    test('the button is never that of one without a way out', () {
      final tells = _of([
        problem('review_stop'),
        problem('terms_pending'),
      ], support: false);
      expect(_button(tells), ('عرض الشروط', CheckoutAct.terms));
    });
  });

  group('what came of the last sending', () {
    final lines = [_kebab, _tawook];
    final cart = _cart(lines);
    CheckoutTells after(
      PlaceRefusal why, {
      Map<String, Object?>? before,
      Map<String, Object?>? now,
      List<CartLine>? sentLines,
      List<CartLine>? nowLines,
      FormProblem? field,
    }) => _tells(
      lines: nowLines ?? lines,
      answer: now ?? quoteFor(nowLines ?? lines),
      sending: PlaceRefused(
        why,
        field: field,
        sent: _sent(
          _cart(sentLines ?? lines),
          before ?? quoteFor(sentLines ?? lines),
        ),
      ),
    );

    test('no answer: it may have arrived, and is sent as it was', () {
      _expectOne(
        // Whatever the quote has become since.
        _tells(
          lines: lines,
          answer: quoteFor(lines, problems: [problem('terms_pending')]),
          sending: PlaceLost(_sent(cart, quoteFor(lines))),
        ),
        text: 'لم يصلنا رد، وربما وصل طلبك',
        line: 'أعد المحاولة كما هو، ولن يُرسل مرتين.',
        tone: CartTone.warn,
        word: 'إعادة المحاولة',
        act: CheckoutAct.again,
        second: ('طلباتي', CheckoutAct.orders),
      );
      // Also without a connection.
      expect(
        _button(
          _tells(
            error: _offline,
            sending: PlaceLost(_sent(cart, quoteFor(lines))),
          ),
        ),
        ('إعادة المحاولة', CheckoutAct.again),
      );
    });

    test('while it is sent nothing else is said', () {
      final tells = _tells(
        lines: lines,
        answer: quoteFor(lines, problems: [problem('terms_pending')]),
        sending: PlaceSending(_sent(cart, quoteFor(lines))),
      );
      expect(tells.reasons, isEmpty);
      expect(_button(tells), ('جارٍ إرسال طلبك…', null));
    });

    test('the address was not saved', () {
      _expectOne(
        after(PlaceRefusal.save),
        text: 'تعذّر حفظ العنوان، ولم يُرسل الطلب',
        line: 'أعد المحاولة، أو أرسل الطلب من دون حفظ العنوان.',
        tone: CartTone.bad,
        word: 'إعادة المحاولة',
        act: CheckoutAct.confirm,
        second: ('أرسل من دون حفظ', CheckoutAct.sendUnsaved),
      );
    });

    test('a field of the address was refused', () {
      _expectOne(
        after(PlaceRefusal.field, field: FormProblem.landmark),
        text: 'لم يُرسل الطلب، لأن العنوان ناقص',
        line: 'أضف علامة قريبة يعرفها الكابتن.',
        tone: CartTone.bad,
        word: 'إكمال العنوان',
        act: CheckoutAct.address,
      );
      expect(
        after(
          PlaceRefusal.field,
          field: FormProblem.street,
        ).reasons.single.line,
        isNot('أضف علامة قريبة يعرفها الكابتن.'),
      );
    });

    test('the place is outside now, or its address was deleted', () {
      final outside = after(PlaceRefusal.outside);
      expect(outside.reasons.single.text, 'العنوان خارج منطقة التوصيل');
      expect(_button(outside), ('تغيير العنوان', CheckoutAct.place));
      final deleted = after(PlaceRefusal.addressGone);
      expect(deleted.reasons.single.text, 'لم يعد هذا العنوان محفوظاً');
      expect(_button(deleted), ('تغيير العنوان', CheckoutAct.place));
    });

    test('any other refusal has the general text', () {
      _expectOne(
        after(PlaceRefusal.other),
        text: 'لم يُرسل الطلب',
        line: 'سلتك وما كتبته كما هي. حاول مرة أخرى.',
        tone: CartTone.bad,
        word: 'إعادة المحاولة',
        act: CheckoutAct.confirm,
      );
    });

    test('the fee changed', () {
      final tells = after(
        PlaceRefusal.changed,
        now: quoteFor(lines, fee: 3500),
      );
      _expectOne(
        tells,
        text: 'تغيّرت رسوم التوصيل من 20 ₺ إلى 35 ₺',
        line: 'لم يُرسل الطلب. راجع المجموع الجديد، ثم أكّد.',
        tone: CartTone.warn,
        word: 'تأكيد الطلب',
        act: CheckoutAct.confirm,
      );
      expect(tells.oldFee, BigInt.from(2000));
    });

    test('a price alone: it is in the cart, and named', () {
      final now = [_kebab, _tawook.copyWith(unitPrice: '18000')];
      final tells = after(PlaceRefusal.changed, nowLines: now);
      _expectOne(
        tells,
        text: 'تغيّر المجموع من 375 ₺ إلى 380 ₺',
        line:
            'لم يُرسل الطلب. تغيّر سعر شيش طاووق من 175 ₺ إلى 180 ₺. '
            'راجع المجموع الجديد، ثم أكّد.',
        tone: CartTone.warn,
        word: 'تأكيد الطلب',
        act: CheckoutAct.confirm,
      );
      expect(tells.oldFee, isNull);
    });

    test('a price and the fee together are both named', () {
      final now = [_kebab, _tawook.copyWith(unitPrice: '18000')];
      final tells = after(
        PlaceRefusal.changed,
        nowLines: now,
        now: quoteFor(now, fee: 3500),
      );
      final line = _plain(tells.reasons.single.line!);
      expect(line, contains('تغيّر سعر شيش طاووق من 175 ₺ إلى 180 ₺.'));
      expect(line, contains('تغيّرت رسوم التوصيل من 20 ₺ إلى 35 ₺.'));
      expect(tells.oldFee, BigInt.from(2000));
    });

    test('the rates, with the same total', () {
      _expectOne(
        after(
          PlaceRefusal.changed,
          before: quoteFor(lines, equivalents: {'USD': 850}),
          now: quoteFor(lines, equivalents: {'USD': 900}),
        ),
        text: 'تغيّرت المبالغ بالعملات الأخرى',
        line: 'لم يُرسل الطلب. المجموع 375 ₺ كما هو. راجعها، ثم أكّد.',
        tone: CartTone.warn,
        word: 'تأكيد الطلب',
        act: CheckoutAct.confirm,
      );
    });

    test('something else', () {
      expect(
        after(PlaceRefusal.changed).reasons.single.text,
        'تغيّر شيء في طلبك',
      );
    });

    test('once the cart or the place is another, it is not told', () {
      expect(
        after(
          PlaceRefusal.changed,
          nowLines: [_kebab],
          now: quoteFor([_kebab], fee: 3500),
        ).reasons,
        isEmpty,
      );
      expect(
        _tells(
          lines: lines,
          place: PointChecked(
            point: const GeoPoint(36.6, 37.1),
            accuracyMetres: 12,
            coverage: PointCoverage.served,
            zoneName: 'حي السوق',
          ),
          sending: PlaceRefused(
            PlaceRefusal.outside,
            sent: _sent(cart, quoteFor(lines)),
          ),
        ).reasons,
        isEmpty,
      );
    });
  });
}
