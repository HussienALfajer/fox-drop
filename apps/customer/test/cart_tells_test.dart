// What the cart says, and what its one button does (CU §10.1, §10.2, §10.6 and
// Appendix C): the first that holds.
import 'package:core_api/core_api.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/cart/cart_sum.dart';
import 'package:customer/src/cart/cart_tells.dart';
import 'package:customer/src/checkout/quote.dart';
import 'package:customer/src/fox/fox_head.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

final _l10n = lookupAppLocalizations(const Locale('ar'));
final _now = DateTime.utc(2026, 12, 29, 9);

final _kebab = cartLine(name: 'كباب', unitPrice: 18000);
final _tea = cartLine(item: fulId, name: 'شاي', unitPrice: 100, quantity: 2);

Cart _cart(List<CartLine> lines) => Cart(
  restaurantId: shamId,
  restaurantName: 'مطعم الشام',
  lines: lines,
  changedAt: _now,
);

/// [amounts] as `\u2066…\u2069`, which part them from the Arabic around them.
String _plain(String text) => text.replaceAll(RegExp('[\u2066\u2069]'), '');

CartTells _tells({
  List<CartLine>? lines,
  Map<String, Object?>? answer,
  Object? error,
  bool place = true,
  String? stop,
}) {
  final cart = _cart(lines ?? [_kebab]);
  final asked = error != null && answer == null
      ? null
      : CartQuote(
          cart,
          standardSerializers.deserializeWith(
            Quote.serializer,
            answer ?? quoteFor(cart.lines),
          )!,
        );
  return tellsOf(
    _l10n,
    cart: cart,
    sum: sumOf(cart, asked: asked),
    asked: asked,
    error: error,
    placed: place,
    stop: stop,
    now: _now,
  );
}

final _offline = DioException.connectionError(
  requestOptions: RequestOptions(),
  reason: 'none',
);
final _failed = DioException.badResponse(
  statusCode: 500,
  requestOptions: RequestOptions(),
  response: Response(requestOptions: RequestOptions(), statusCode: 500),
);

/// What an answer over [lines] with [problems] says.
CartTells _of(List<Map<String, Object?>> problems, {String state = 'open'}) =>
    _tells(
      answer: quoteFor([_kebab], problems: problems, state: state),
    );

void main() {
  group('the whole order is stopped', () {
    for (final (code, face, tone, text, word, act) in [
      (
        'emergency_stop',
        FoxFace.sorry,
        CartTone.warn,
        'لا يمكن استقبال الطلبات الآن',
        'متابعة',
        null,
      ),
      (
        'platform_closed',
        FoxFace.asleep,
        CartTone.calm,
        'FOX DROP يستقبل الطلبات من الساعة 10:00 ص',
        'متابعة',
        null,
      ),
      (
        'not_covered',
        FoxFace.sorry,
        CartTone.warn,
        'هذا المطعم لا يوصل إلى هذا العنوان',
        'تغيير العنوان',
        CartAct.place,
      ),
      (
        'outside_zones',
        FoxFace.sorry,
        CartTone.warn,
        'هذا المطعم لا يوصل إلى هذا العنوان',
        'تغيير العنوان',
        CartAct.place,
      ),
      for (final code in [
        'delivery_unpriced',
        'captain_pay_unset',
        'minimum_not_in_base_currency',
        'price_not_in_base_currency',
      ])
        (
          code,
          FoxFace.sorry,
          CartTone.warn,
          'لا يمكن الطلب من مطعم الشام الآن',
          'مطاعم أخرى',
          CartAct.browse,
        ),
      (
        'rates_unavailable',
        FoxFace.sorry,
        CartTone.warn,
        'تعذّر حساب المبلغ بالعملات الأخرى الآن',
        'إعادة المحاولة',
        CartAct.retry,
      ),
      (
        'no_captain_nearby',
        FoxFace.sorry,
        CartTone.warn,
        'الضغط عالٍ الآن، جرّب بعد دقائق',
        'إعادة المحاولة',
        CartAct.retry,
      ),
    ]) {
      test(code, () {
        final tells = _of([
          problem(code, opensAt: DateTime.utc(2026, 12, 29, 7)),
        ]);
        expect(tells.blocked, isTrue);
        expect((tells.card!.face, tells.card!.tone), (face, tone));
        expect(tells.card!.text, text);
        expect((tells.word, tells.act), (word, act));
        expect(tells.card!.bar, isNull);
      });
    }

    for (final (state, face, tone) in [
      ('busy', FoxFace.cooking, CartTone.warn),
      ('paused', FoxFace.sorry, CartTone.warn),
      ('closed', FoxFace.asleep, CartTone.calm),
      ('holiday', FoxFace.asleep, CartTone.calm),
    ]) {
      test('the restaurant is $state', () {
        final tells = _of([problem('restaurant_closed')], state: state);
        expect((tells.card!.face, tells.card!.tone), (face, tone));
        expect((tells.word, tells.act), ('متابعة', null));
        expect(tells.blocked, isTrue);
      });
    }

    test('the restaurant’s own words stand under its state', () {
      final tells = _tells(
        answer: quoteFor(
          [_kebab],
          state: 'paused',
          message: 'انقطعت الكهرباء',
          problems: [problem('restaurant_closed')],
        ),
      );
      expect(tells.card!.text, 'المطعم متوقف مؤقتاً، يعود قريباً');
      expect(tells.card!.line, 'انقطعت الكهرباء');
    });

    test('the city’s stop holds before any answer', () {
      final tells = _tells(error: _offline, stop: 'نتوقف قليلاً');
      expect(tells.blocked, isTrue);
      expect(tells.card!.text, 'لا يمكن استقبال الطلبات الآن');
    });
  });

  test('no connection, a failure, and no place', () {
    var tells = _tells(error: _offline);
    expect(tells.card!.text, 'لا يوجد اتصال بالإنترنت، ولم نحسب المجموع بعد');
    expect((tells.card!.tone, tells.act), (CartTone.calm, CartAct.retry));
    tells = _tells(error: _failed);
    expect(tells.card!.text, 'تعذّر حساب المجموع، وسلتك كما هي');
    expect((tells.card!.tone, tells.act), (CartTone.bad, CartAct.retry));
    expect(tells.blocked, isFalse);
    tells = _tells(place: false);
    expect(tells.card!.text, 'أين نوصل طلبك؟ حدّد المكان لنحسب التوصيل');
    expect((tells.word, tells.act), ('تحديد المكان', CartAct.place));
  });

  group('lines that wait', () {
    CartTells waits(List<Map<String, Object?>> problems) {
      final lines = [
        _kebab,
        _tea,
        cartLine(item: falafelId, name: 'فتوش', unitPrice: 20000),
      ];
      return _tells(
        lines: lines,
        answer: quoteFor(
          lines,
          prices: {
            for (final each in problems)
              each['line']! as int: each['code'] == 'price_changed'
                  ? 21000
                  : null,
          },
          problems: problems,
        ),
      );
    }

    for (final (problems, tone, text, word) in [
      (
        [problem('item_unavailable', line: 0)],
        CartTone.bad,
        'صنف في سلتك يحتاج إلى قرارك',
        'راجع الصنف',
      ),
      (
        [
          problem('option_unavailable', line: 0),
          problem('price_changed', line: 2),
        ],
        CartTone.warn,
        'صنفان في سلتك يحتاجان إلى قرارك',
        'راجع صنفين',
      ),
      (
        [
          problem('options_invalid', line: 0),
          problem('item_not_found', line: 1),
          problem('price_changed', line: 2),
        ],
        CartTone.bad,
        '3 أصناف في سلتك تحتاج إلى قرارك',
        'راجع 3 أصناف',
      ),
      (
        [problem('price_changed', line: 0)],
        CartTone.warn,
        'تغيّر سعر صنف في سلتك',
        'راجع الصنف',
      ),
      (
        [problem('price_changed', line: 0), problem('price_changed', line: 2)],
        CartTone.warn,
        'تغيّرت أسعار صنفين في سلتك',
        'راجع صنفين',
      ),
      // One line, however many of its choices are gone.
      (
        [
          problem('option_not_found', line: 0),
          problem('option_unavailable', line: 0),
        ],
        CartTone.warn,
        'صنف في سلتك يحتاج إلى قرارك',
        'راجع الصنف',
      ),
    ]) {
      test(text, () {
        final tells = waits(problems);
        expect((tells.card!.text, tells.card!.tone), (text, tone));
        expect((tells.word, tells.act), (word, CartAct.review));
        expect(tells.blocked, isFalse);
      });
    }
  });

  group('the limits, one unit under, at and over', () {
    CartTells at(int value, {int minimum = 15000, int? free = 40000}) {
      final lines = [cartLine(unitPrice: value)];
      return _tells(
        lines: lines,
        answer: quoteFor(lines, minimum: minimum, free: free),
      );
    }

    test('the minimum', () {
      final under = at(14999);
      expect(
        _plain(under.card!.text),
        'أضف 0.01 ₺ لتصل إلى الحد الأدنى (150 ₺)',
      );
      expect(_plain(under.card!.short), 'بقي 0.01 ₺ للحد الأدنى');
      expect(under.card!.face, FoxFace.smile);
      expect((under.word, under.act), ('أضف أصنافاً', CartAct.add));
      expect(under.card!.bar!.share, closeTo(0.45, 0.001));
      for (final value in [15000, 15001]) {
        expect(at(value).act, CartAct.next);
        expect(at(value).card!.bar!.marks.map((mark) => mark.reached), [
          true,
          false,
        ]);
      }
    });

    test('the free delivery', () {
      expect(_plain(at(15000).card!.text), 'أضف 250 ₺ لتحصل على توصيل مجاني');
      expect(_plain(at(15000).card!.short), 'بقي 250 ₺ للتوصيل المجاني');
      expect(at(30000).card!.face, FoxFace.happy);
      expect(at(30001).card!.face, FoxFace.wink);
      expect(_plain(at(39999).card!.text), contains('0.01 ₺'));
      for (final value in [40000, 40001]) {
        final card = at(value).card!;
        expect((card.text, card.face), ('توصيلك مجاني', FoxFace.celebrate));
        expect(card.bar!.share, 1);
        expect(card.bar!.marks.every((mark) => mark.reached), isTrue);
        expect(card.adds, isFalse);
      }
      expect(at(15000).card!.adds, isTrue);
    });

    test('the maximum', () {
      for (final value in [299999, 300000]) {
        expect(at(value).act, CartAct.next);
      }
      final over = at(300001);
      expect(
        _plain(over.card!.text),
        'الحد الأعلى للطلب 3000 ₺. احذف أصنافاً بقيمة 0.01 ₺.',
      );
      expect((over.word, over.act), ('تعديل السلة', CartAct.trim));
      expect(over.card!.tone, CartTone.bad);
    });

    test('one of the two alone', () {
      final minimum = at(7500, free: null).card!.bar!;
      expect(minimum.share, 0.5);
      expect(minimum.marks.single.glyph, FoxGlyph.bag);
      final free = at(10000, minimum: 0).card!.bar!;
      expect(free.share, 0.25);
      expect(free.marks.single.glyph, FoxGlyph.gift);
    });

    test('nothing left to say is no card', () {
      expect(at(20000, free: null).card, isNull);
      expect(at(20000, minimum: 0, free: null).card, isNull);
      expect(at(20000, free: null).act, CartAct.next);
    });

    test('a delivery that is free always asks for nothing more', () {
      final lines = [_kebab];
      final tells = _tells(lines: lines, answer: quoteFor(lines, fee: 0));
      expect((tells.card, tells.act), (null, CartAct.next));
    });
  });

  test('the account and a refused code are checkout’s', () {
    for (final code in [
      'details_missing',
      'terms_pending',
      'dues_unpaid',
      'account_blocked',
      'review_stop',
      'active_order_limit',
      'one_order_at_a_time',
      'promo_code',
    ]) {
      final tells = _of([problem(code)]);
      expect((tells.act, tells.blocked), (CartAct.next, false), reason: code);
      expect(_plain(tells.card!.text), startsWith('أضف 220 ₺'), reason: code);
    }
  });

  // Each stands over the one after it.
  test('the stronger first', () {
    final under = cartLine(unitPrice: 100);
    final over = cartLine(unitPrice: 400000);
    final blocks = [
      ('emergency_stop', 'لا يمكن استقبال الطلبات الآن'),
      ('platform_closed', 'FOX DROP يستقبل الطلبات من الساعة 10:00 ص'),
      ('restaurant_closed', 'المطعم مشغول حالياً، جرّب بعد قليل'),
      ('not_covered', 'هذا المطعم لا يوصل إلى هذا العنوان'),
      ('delivery_unpriced', 'لا يمكن الطلب من مطعم الشام الآن'),
      ('no_captain_nearby', 'الضغط عالٍ الآن، جرّب بعد دقائق'),
    ];
    for (var at = 0; at < blocks.length; at++) {
      final tells = _of([
        // The other way round: their order in the answer says nothing.
        for (final (code, _) in blocks.skip(at).toList().reversed)
          problem(code, opensAt: DateTime.utc(2026, 12, 29, 7)),
      ], state: 'busy');
      expect(tells.card!.text, blocks[at].$2);
    }
    final closed = quoteFor(
      [_kebab],
      state: 'busy',
      problems: [problem('restaurant_closed')],
    );
    expect(_tells(answer: closed, error: _offline).blocked, isTrue);
    expect(_tells(error: _offline, place: false).act, CartAct.retry);
    final gone = quoteFor(
      [_kebab],
      prices: {0: null},
      problems: [problem('item_unavailable', line: 0)],
    );
    expect(_tells(answer: gone, place: false).act, CartAct.place);
    // A line that waits, then the maximum, then the minimum.
    final two = [over, _tea];
    expect(
      _tells(
        lines: two,
        answer: quoteFor(
          two,
          prices: {1: null},
          problems: [problem('item_unavailable', line: 1)],
        ),
      ).act,
      CartAct.review,
    );
    expect(_tells(lines: [over]).act, CartAct.trim);
    expect(_tells(lines: [under]).act, CartAct.add);
  });
}
