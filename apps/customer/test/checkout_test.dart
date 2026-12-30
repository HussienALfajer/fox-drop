import 'package:core_auth/testing.dart';
import 'package:customer/src/home/parts.dart' show fromLeft;
import 'package:customer/src/location/position.dart';
import 'package:customer/src/checkout/quote.dart';
import 'package:customer/src/profile/profile.dart';
import 'package:customer/src/router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

const _orderId = '00000000-0000-4000-8000-000000000101';
const _addressId = '00000000-0000-4000-8000-000000000201';

Map<String, Object?> _quote({
  String version = 'v1',
  List<Map<String, Object?>> problems = const [],
  String unitPrice = '6500',
  bool minimumReached = true,
  Map<String, Object?>? maximumOrder,
  String? payIn,
  Map<String, Object?>? promoCode,
  List<Map<String, Object?>> availableCodes = const [],
  Map<String, Object?>? suggestedCode,
  String discount = '0',
  String total = '14000',
}) => {
  'version': version,
  'restaurant': {
    'id': shamId,
    'state': 'open',
    'busyMode': false,
    'until': null,
    'opensAt': null,
    'message': null,
  },
  'lines': [
    {
      'itemId': shawarmaId,
      'name': 'شاورما دجاج',
      'quantity': 2,
      'note': null,
      'options': <Object>[],
      'unitPrice': unitPrice,
      'lineTotal': '${int.parse(unitPrice) * 2}',
    },
  ],
  'currency': 'TRY',
  'money': {
    'itemsValue': '13000',
    'deliveryFee': '1000',
    'fullDeliveryFee': '1000',
    'deliveryFree': false,
    'discount': discount,
    'rounding': '0',
    'total': total,
  },
  'promoCode': promoCode,
  'availableCodes': availableCodes,
  'suggestedCode': suggestedCode,
  'equivalents': [
    {'amount': '350', 'currency': 'USD'},
  ],
  'payIn': payIn == null ? null : {'amount': '350', 'currency': payIn},
  'estimate': {'fromMin': 30, 'toMin': 40},
  'minimumOrder': {
    'amount': minimumReached ? '10000' : '16000',
    'currency': 'TRY',
    'reached': minimumReached,
    'missing': minimumReached ? '0' : '3000',
  },
  'maximumOrder': maximumOrder,
  'freeDelivery': {'threshold': '30000', 'reached': false, 'missing': '17000'},
  'rates': [
    {'currency': 'USD', 'rateVersionId': null},
  ],
  'problems': [
    for (final problem in problems) {'optionIds': <String>[], ...problem},
  ],
};

/// The cart's 130 ₺ of items over a maximum of 100 ₺ (AP D29, CU §10.2).
Map<String, Object?> _aboveMaximum() => _quote(
  maximumOrder: {
    'amount': '10000',
    'currency': 'TRY',
    'exceeded': true,
    'excess': '3000',
  },
  problems: [
    {'code': 'above_maximum_order', 'line': null, 'opensAt': null},
  ],
);

Map<String, Object?> _order() => {
  'order': {
    'id': _orderId,
    'number': '10423',
    'status': 'placed',
    'version': 1,
    'placedAt': DateTime.now().toUtc().toIso8601String(),
    'promisedAt': null,
    'cancellation': null,
    'delivery': null,
    'restaurant': {'id': shamId, 'nameAr': 'مطعم الشام', 'nameEn': null},
    'captain': null,
    'currency': 'TRY',
    'money': {
      'itemsValue': '13000',
      'deliveryFee': '1000',
      'deliveryFree': false,
      'discount': '0',
      'rounding': '0',
      'total': '14000',
    },
    'equivalents': <Object>[],
    'lines': [
      {
        'position': 0,
        'itemId': shawarmaId,
        'name': 'شاورما دجاج',
        'quantity': 2,
        'note': null,
        'options': <Object>[],
        'unitPrice': '6500',
        'lineTotal': '13000',
        'added': false,
        'quantityBefore': null,
      },
    ],
    'removedLines': <Object>[],
    'timeline': <Object>[],
    'orderAgain': false,
    'edited': false,
    'payIn': null,
    'note': null,
    'estimate': {'fromMin': 30, 'toMin': 40},
    'address': {
      'location': {'latitude': azaz.latitude, 'longitude': azaz.longitude},
      'neighbourhood': 'الحي الشمالي',
      'label': null,
      'customLabel': null,
      'street': 'شارع القلعة، بناء 4',
      'floor': null,
      'landmark': 'قرب جامع النور',
      'recipientName': null,
      'directions': null,
    },
  },
};

/// A saved address at the phone's point, so checkout preselects it.
const _nearAddress = {
  'location': {'latitude': 36.5866, 'longitude': 37.0463},
  'label': 'home',
  'customLabel': null,
  'street': 'شارع القلعة، بناء 4',
  'floor': null,
  'landmark': 'قرب جامع النور',
  'contactPhone': null,
  'recipientName': null,
  'directions': null,
  'id': _addressId,
  'isDefault': true,
  'neighbourhood': 'الحي الشمالي',
};

/// A customer with two large shawarmas in the cart, on checkout.
Future<TestApp> _checkout(
  WidgetTester tester, {
  bool signedIn = true,
  List<FakeAnswer>? quotes,
  List<Map<String, Object?>> addresses = const [],
  void Function(TestApp app)? before,
  FakePositionSource? position,
}) async {
  final app = await browsingApp(
    tester,
    signedIn: signedIn,
    position: position,
    before: (app) {
      app.server.on(
        '/v1/customer/quote',
        quotes ?? [FakeAnswer(200, _quote())],
      );
      app.server.on('/v1/customer/addresses', [
        FakeAnswer(200, {'addresses': addresses}),
      ]);
      app.server.on('/v1/customer/orders/$_orderId', [
        FakeAnswer(200, _order()),
      ]);
      before?.call(app);
    },
  );
  await openSham(tester);
  await addShawarma(tester);
  app.container.read(routerProvider).go('/checkout');
  await tester.pumpAndSettle();
  return app;
}

Future<void> _fillAddress(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('address-street')),
    'شارع القلعة، بناء 4',
  );
  await tester.enterText(
    find.byKey(const Key('address-landmark')),
    'قرب جامع النور',
  );
  await tester.pump();
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('confirm-order')));
  await tester.tap(find.byKey(const Key('confirm-order')));
  await tester.pumpAndSettle();
}

/// Lira as the card says them: no line parts them from their sign.
String _whole(String lira) => fromLeft('$lira\u00a0₺');

/// The total on the button that confirms.
Finder _onButton(String money) =>
    find.descendant(of: checkoutNext, matching: find.text(fromLeft(money)));

void main() {
  testWidgets('checkout shows the quote of the cart at the point', (
    tester,
  ) async {
    final app = await _checkout(tester);

    final quote = app.bodyOf('/v1/customer/quote');
    expect(quote['restaurantId'], shamId);
    expect(quote['location'], {
      'latitude': azaz.latitude,
      'longitude': azaz.longitude,
    });
    expect(quote['lines'], [
      {
        'itemId': shawarmaId,
        'optionIds': [largeId, cheeseId],
        'quantity': 2,
        'note': null,
        'knownUnitPrice': '6500',
      },
    ]);
    expect(quote['payIn'], isNull);
    expect(quote['appVersion'], '0.1.0');

    expect(find.text('يصل خلال 30–40 د'), findsOneWidget);
    expect(find.text(fromLeft('130 ₺')), findsOneWidget);
    expect(find.text(fromLeft('10 ₺')), findsOneWidget);
    expect(find.text(fromLeft('3.50 \$')), findsOneWidget);
    expect(find.text('الخصم'), findsNothing);
    expect(find.text('تقريب'), findsNothing);
    expect(find.text('الحي الشمالي'), findsWidgets);
    expect(_onButton('140 ₺'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('places the order with an unsaved address and opens it', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      before: (app) => app.server.on('POST /v1/customer/orders', [
        FakeAnswer(201, _order()),
      ]),
    );
    await _fillAddress(tester);
    await _confirm(tester);

    final request = app.server.to('POST /v1/customer/orders').single;
    expect(request.headers['Idempotency-Key'], isA<String>());
    final body = app.bodyOf('POST /v1/customer/orders');
    expect(body['quoteVersion'], 'v1');
    expect(body['addressId'], isNull);
    expect(body['unsavedAddress'], {
      'location': {'latitude': azaz.latitude, 'longitude': azaz.longitude},
      'street': 'شارع القلعة، بناء 4',
      'floor': null,
      'landmark': 'قرب جامع النور',
      'contactPhone': null,
      'recipientName': null,
      'directions': null,
    });
    expect(body['note'], isNull);
    expect(body['payIn'], isNull);
    expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
    expect(find.text('#10423'), findsOneWidget);
    expect(find.text('بانتظار تأكيد المطعم'), findsOneWidget);
    expect(app.device.values['cart'], isNull);
    await app.done(tester);
  });

  testWidgets('a preset note from Content goes into the note (CU §10.3)', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      before: (app) => app.server.on('POST /v1/customer/orders', [
        FakeAnswer(201, _order()),
      ]),
    );
    await _fillAddress(tester);
    await tester.ensureVisible(find.text('اتصل بي عند الوصول'));
    await tester.tap(find.text('اتصل بي عند الوصول'));
    await tester.pump();
    await _confirm(tester);
    expect(
      app.bodyOf('POST /v1/customer/orders')['note'],
      'اتصل بي عند الوصول',
    );
    await app.done(tester);
  });

  // CU-1 (CU §5.1): «تأكيد الطلب» asks a guest to sign in and brings them back
  // with the cart and the address; the quote is the account's, and only a
  // second tap orders.
  testWidgets('a guest at «تأكيد الطلب» signs in, returns, then orders', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      signedIn: false,
      before: (app) {
        app.signInAnswers();
        app.server.on('POST /v1/customer/orders', [FakeAnswer(201, _order())]);
      },
    );
    await _fillAddress(tester);
    await _confirm(tester);
    expect(find.text('أكّد رقمك وبياناتك ليكتمل طلبك'), findsOneWidget);
    // The order that waits: the restaurant and the total.
    expect(find.text('مطعم الشام'), findsOneWidget);
    expect(find.text('140 ₺'), findsOneWidget);

    final quotes = app.server.to('/v1/customer/quote').length;
    await app.signIn(tester);
    expect(find.text('تم التحقق من رقمك'), findsOneWidget);
    expect(find.text('سنعيدك إلى طلبك فوراً'), findsOneWidget);
    await app.leaveSignIn(tester);

    expect(find.text('شارع القلعة، بناء 4'), findsOneWidget);
    expect(find.text('قرب جامع النور'), findsOneWidget);
    expect(app.server.to('/v1/customer/quote').length, greaterThan(quotes));
    expect(
      app.server.to('/v1/customer/quote').last.headers['Authorization'],
      'Bearer access-1',
    );
    expect(app.server.to('POST /v1/customer/orders'), isEmpty);

    await _confirm(tester);
    final body = app.bodyOf('POST /v1/customer/orders');
    expect((body['unsavedAddress'] as Map)['landmark'], 'قرب جامع النور');
    expect((body['lines'] as List).single['quantity'], 2);
    await app.done(tester);
  });

  testWidgets('a new account at checkout goes through its details', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      signedIn: false,
      before: (app) => app.signInAnswers(fresh: true),
    );
    await _fillAddress(tester);
    await _confirm(tester);
    await app.signIn(tester);
    expect(find.text('بقيت بياناتك، ثم نعيدك إلى طلبك'), findsOneWidget);
    await app.leaveSignIn(tester);

    final at = app.container.read(routerProvider).state.uri;
    expect(at.path, '/complete-profile');
    expect(at.queryParameters['from'], '/checkout');
    expect(app.server.to('POST /v1/customer/orders'), isEmpty);
    await app.done(tester);
  });

  testWidgets('closing the sign-in keeps the cart and the address', (
    tester,
  ) async {
    final app = await _checkout(tester, signedIn: false);
    await _fillAddress(tester);
    await _confirm(tester);
    await tester.tap(find.bySemanticsLabel('إغلاق'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('confirm-order')), findsOneWidget);
    expect(find.text('قرب جامع النور'), findsOneWidget);
    expect(app.device.values['cart'], isNotNull);
    expect(app.server.to('POST /v1/customer/orders'), isEmpty);
    await app.done(tester);
  });

  testWidgets('a new price is accepted before ordering', (tester) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            version: 'v2',
            unitPrice: '7000',
            problems: [
              {'code': 'price_changed', 'line': 0, 'opensAt': null},
            ],
          ),
        ),
        FakeAnswer(200, _quote(version: 'v3', unitPrice: '7000')),
      ],
    );
    final said = find.text(
      'تغيّر سعر شاورما دجاج من ${_whole('65')} إلى ${_whole('70')}',
    );
    expect(said, findsOneWidget);
    expect(find.text('تأكيد الطلب'), findsNothing);

    await tester.tap(find.text('موافق على السعر'));
    await tester.pumpAndSettle();
    final again = app.bodyOf('/v1/customer/quote', index: 1);
    expect((again['lines'] as List).single['knownUnitPrice'], '7000');
    expect(said, findsNothing);
    expect(find.text('تأكيد الطلب'), findsOneWidget);
    await app.done(tester);
  });

  // A place kept from the last opening shows before its zone check answers.
  testWidgets('a place no longer served is refused by the quote', (
    tester,
  ) async {
    await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            problems: [
              {'code': 'outside_zones', 'line': null, 'opensAt': null},
            ],
          ),
        ),
      ],
    );
    expect(find.text('هذا المطعم لا يوصل إلى هذا العنوان'), findsOneWidget);
    expect(find.text('تأكيد الطلب'), findsNothing);
  });

  testWidgets('below the minimum order the order waits', (tester) async {
    await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            minimumReached: false,
            problems: [
              {'code': 'below_minimum_order', 'line': null, 'opensAt': null},
            ],
          ),
        ),
      ],
    );

    expect(
      find.text(
        'أضف ${fromLeft('30 ₺')} لتصل إلى الحد الأدنى '
        '(${fromLeft('160 ₺')})',
      ),
      findsOneWidget,
    );
    expect(find.text('أضف أصنافاً'), findsOneWidget);
    expect(find.text('تأكيد الطلب'), findsNothing);
  });

  testWidgets('a changed quote is shown, then confirmed with a new key', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(200, _quote()),
        FakeAnswer(200, _quote(version: 'v2')),
      ],
      before: (app) => app.server.on('POST /v1/customer/orders', [
        const FakeAnswer.none(),
        const FakeAnswer(409, {'error': 'quote_changed'}),
        FakeAnswer(201, _order()),
      ]),
    );
    await _fillAddress(tester);
    await _confirm(tester);
    expect(find.text('لم يصلنا رد، وربما وصل طلبك'), findsWidgets);
    await _confirm(tester);
    expect(find.text('تغيّر شيء في طلبك'), findsWidgets);
    await _confirm(tester);

    final sends = app.server.to('POST /v1/customer/orders');
    final keys = [for (final s in sends) s.headers['Idempotency-Key']];
    // A lost answer is retried with the same key; a refused command is not.
    expect(keys[0], keys[1]);
    expect(keys[2], isNot(keys[1]));
    expect(
      app.bodyOf('POST /v1/customer/orders', index: 2)['quoteVersion'],
      'v2',
    );
    expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a pin far from the phone is confirmed first (CU §7.5)', (
    tester,
  ) async {
    final position = FakePositionSource();
    final app = await _checkout(
      tester,
      position: position,
      before: (app) => app.server.on('POST /v1/customer/orders', [
        FakeAnswer(201, _order()),
      ]),
    );
    // The phone has moved 2 km north since the point was taken.
    position.result = (
      fix: const PositionFix(GeoPoint(36.6042, 37.0463), 20),
      failure: null,
    );
    await _fillAddress(tester);
    await _confirm(tester);

    expect(position.calls.last.ask, isFalse);
    expect(find.text('النقطة تبعد 2.0 كم عن موقعك الحالي.'), findsOneWidget);
    await tester.tap(find.text('تغيير العنوان'));
    await tester.pumpAndSettle();
    expect(app.server.to('POST /v1/customer/orders'), isEmpty);
    // The panel it opened is closed again.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await _confirm(tester);
    await tester.tap(find.text('نعم، أرسل إلى هذا العنوان'));
    await tester.pumpAndSettle();
    expect(app.server.to('POST /v1/customer/orders'), hasLength(1));
    await app.done(tester);
  });

  testWidgets('an inaccurate phone position skips the check', (tester) async {
    final position = FakePositionSource();
    final app = await _checkout(
      tester,
      position: position,
      before: (app) => app.server.on('POST /v1/customer/orders', [
        FakeAnswer(201, _order()),
      ]),
    );
    position.result = (
      fix: const PositionFix(GeoPoint(36.6042, 37.0463), 150),
      failure: null,
    );
    await _fillAddress(tester);
    await _confirm(tester);

    expect(find.text('هل أنت متأكد من العنوان؟'), findsNothing);
    expect(app.server.to('POST /v1/customer/orders'), hasLength(1));
    await app.done(tester);
  });

  testWidgets('a saved address near the point is preselected', (tester) async {
    final app = await _checkout(
      tester,
      addresses: [_nearAddress],
      before: (app) => app.server.on('POST /v1/customer/orders', [
        FakeAnswer(201, _order()),
      ]),
    );
    expect(find.byKey(const Key('address-street')), findsNothing);
    await _confirm(tester);

    final body = app.bodyOf('POST /v1/customer/orders');
    expect(body['addressId'], _addressId);
    expect(body['unsavedAddress'], isNull);
    final quote = app.bodyOf('/v1/customer/quote', index: 1);
    expect(quote['location'], {'latitude': 36.5866, 'longitude': 37.0463});
    await app.done(tester);
  });

  // CU §10.3 item 1: the addresses answer 5 s late, after what the customer
  // did meanwhile; only a choice of the address keeps theirs.
  for (final (did, act, preselected) in [
    ('nothing', (WidgetTester tester) async {}, true),
    (
      'a note typed',
      (WidgetTester tester) async {
        await tester.tap(find.byKey(const Key('write-note')));
        await tester.pump();
        await tester.enterText(
          find.byKey(const Key('order-note')),
          'بدون مخلل',
        );
      },
      true,
    ),
    ('an address typed', _fillAddress, false),
    (
      'the pin moved',
      (WidgetTester tester) async {
        // The phone's position is not exact enough: the press opens the map.
        await _confirm(tester);
        await tester.tap(find.byKey(const Key('confirm-pin')));
        await tester.pumpAndSettle();
      },
      false,
    ),
  ]) {
    testWidgets('a saved address read late, after $did: '
        '${preselected ? 'preselected' : 'the customer’s choice stays'}', (
      tester,
    ) async {
      final app = await _checkout(
        tester,
        position: FakePositionSource((
          fix: const PositionFix(azaz, 250),
          failure: null,
        )),
        before: (app) =>
            app.server.on('/v1/customer/addresses', [const FakeAnswer.none()]),
      );
      final street = find.byKey(const Key('address-street'));
      expect(street, findsOneWidget);
      final before = app.server.to('/v1/customer/addresses').length;
      app.server.on('/v1/customer/addresses', [
        FakeAnswer(200, {
          'addresses': [_nearAddress],
        }),
      ]);
      await act(tester);
      expect(app.server.to('/v1/customer/addresses'), hasLength(before));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(app.server.to('/v1/customer/addresses'), hasLength(before + 1));
      expect(street, preselected ? findsNothing : findsOneWidget);
      await app.done(tester);
    });
  }

  testWidgets('a quote that failed is asked again from the cart', (
    tester,
  ) async {
    final app = await _checkout(tester, quotes: [const FakeAnswer.none()]);
    app.container.read(routerProvider).go('/cart');
    await tester.pumpAndSettle();
    app.server.on('/v1/customer/quote', [
      FakeAnswer(200, _quote(minimumReached: false)),
    ]);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    await tester.tap(cartNext);
    await asked(tester);
    expect(find.text('إعادة المحاولة'), findsNothing);
    expect(find.text('أضف أصنافاً'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('the preset notes come once Content answers (CU §10.3)', (
    tester,
  ) async {
    late final List<FakeAnswer> content;
    final app = await _checkout(
      tester,
      before: (app) {
        content = app.server.routes['/v1/customer/content']!;
        app.server.on('/v1/customer/content', [const FakeAnswer.none()]);
      },
    );
    expect(find.text('اتصل بي عند الوصول'), findsNothing);
    app.server.on('/v1/customer/content', content);
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('اتصل بي عند الوصول'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('below the minimum the cart leads back to the menu', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            minimumReached: false,
            problems: [
              {'code': 'below_minimum_order', 'line': null, 'opensAt': null},
            ],
          ),
        ),
      ],
    );
    app.container.read(routerProvider).go('/cart');
    await tester.pumpAndSettle();

    expect(
      find.text(
        'أضف ${fromLeft('30 ₺')} لتصل إلى الحد الأدنى '
        '(${fromLeft('160 ₺')})',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('متابعة'), findsNothing);
    await tester.tap(cartNext);
    await tester.pumpAndSettle();
    expect(
      placeOnTop(app.container.read(routerProvider)),
      '/restaurants/$shamId',
    );
    await app.done(tester);
  });

  testWidgets('above the maximum order checkout sends back to the cart', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      quotes: [FakeAnswer(200, _aboveMaximum())],
    );
    // The cart says it too, and goes no further.
    expect(
      find.text(
        'الحد الأعلى للطلب ${_whole('100')}. '
        'احذف أصنافاً بقيمة ${_whole('30')}.',
      ),
      findsOneWidget,
    );
    final said = find.text(
      'الحد الأعلى للطلب ${fromLeft('100 ₺')}. '
      'احذف أصنافاً بقيمة ${fromLeft('30 ₺')}.',
    );
    expect(find.text('تأكيد الطلب'), findsNothing);
    await tester.tap(find.text('تعديل السلة'));
    await tester.pumpAndSettle();
    expect(app.container.read(routerProvider).state.uri.path, '/cart');

    expect(said, findsOneWidget);
    expect(find.text('متابعة'), findsNothing);
    // Fewer items bring it back, and the server says so of the new cart.
    app.server.on('/v1/customer/quote', [
      FakeAnswer(200, quoteFor([cartLine()], minimum: 5000, maximum: 10000)),
    ]);
    await tester.tap(cartStep(0, 'less'));
    await tester.pumpAndSettle();
    expect(said, findsNothing);
    await app.done(tester);
  });

  // After «أكمل بياناتك» checkout stands alone: no cart is under it.
  testWidgets('«تعديل السلة» opens the cart after the details too', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      before: (app) => app.server.on('/v1/customer/profile', [
        const FakeAnswer(503, {'error': 'unavailable'}),
      ]),
      quotes: [
        FakeAnswer(
          200,
          _quote(
            problems: [
              {'code': 'details_missing', 'line': null, 'opensAt': null},
            ],
          ),
        ),
      ],
    );
    app.server.on('/v1/customer/profile', [
      const FakeAnswer(200, {
        'completed': false,
        'profile': null,
        'phone': '+963944123456',
      }),
    ]);
    await tester.tap(find.text('إكمال البيانات'));
    await tester.pumpAndSettle();
    app.server.on('/v1/customer/quote', [FakeAnswer(200, _aboveMaximum())]);
    app.completedProfile();
    await tester.enterText(find.byKey(const Key('profile-first-name')), 'سارة');
    await tester.tap(find.text('أنثى'));
    await tester.tap(find.byKey(const Key('profile-terms')));
    await tester.pump();
    await tester.tap(find.text('حفظ والعودة إلى الطلب'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-order')), findsOneWidget);

    await tester.tap(find.text('تعديل السلة'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cart-continue')), findsOneWidget);
    await app.done(tester);
  });

  // CU §10.6: one line, one tile, though a choice is gone and another is off.
  testWidgets('two choice problems of a line show once', (tester) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            problems: [
              for (final (code, id) in [
                ('option_not_found', largeId),
                ('option_unavailable', cheeseId),
              ])
                {
                  'code': code,
                  'line': 0,
                  'opensAt': null,
                  'optionIds': [id],
                },
            ],
          ),
        ),
      ],
    );
    expect(find.text('«كبير» لم يعد متوفراً'), findsOneWidget);
    expect(find.textContaining('لم يعد متوفراً'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('«احفظ هذا العنوان» saves it once, then orders with it', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      before: (app) {
        app.server.on('/v1/customer/addresses', [
          const FakeAnswer(200, {'addresses': <Object>[]}),
        ]);
        app.server.on('POST /v1/customer/orders', [
          const FakeAnswer.none(),
          FakeAnswer(201, _order()),
        ]);
      },
    );
    // POST /addresses answers with the saved address (same path as the list).
    app.server.on('/v1/customer/addresses', [
      FakeAnswer(201, {
        'location': {'latitude': azaz.latitude, 'longitude': azaz.longitude},
        'label': 'work',
        'customLabel': null,
        'street': 'شارع القلعة، بناء 4',
        'floor': null,
        'landmark': 'قرب جامع النور',
        'contactPhone': null,
        'recipientName': null,
        'directions': null,
        'id': _addressId,
        'isDefault': false,
        'neighbourhood': 'الحي الشمالي',
      }),
      const FakeAnswer(200, {'addresses': <Object>[]}),
    ]);
    await _fillAddress(tester);
    await tester.ensureVisible(find.byKey(const Key('address-save')));
    await tester.tap(find.byKey(const Key('address-save')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العمل'));
    await tester.pump();
    await _confirm(tester);
    expect(find.text('لم يصلنا رد، وربما وصل طلبك'), findsWidgets);
    await _confirm(tester);

    final saves = app.server
        .to('/v1/customer/addresses')
        .where((r) => r.method == 'POST')
        .toList();
    expect(saves, hasLength(1));
    final saved = saves.single.data as Map;
    expect(saved['label'], 'work');
    expect(saved['isDefault'], false);
    final sends = app.server.to('POST /v1/customer/orders');
    expect(sends, hasLength(2));
    for (var i = 0; i < 2; i++) {
      final body = app.bodyOf('POST /v1/customer/orders', index: i);
      expect(body['addressId'], _addressId);
      expect(body['unsavedAddress'], isNull);
    }
    expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('«احفظ هذا العنوان» retried after a lost answer sends the same '
      'key, so the server saves it once (CU §19 item 28)', (tester) async {
    final app = await _checkout(
      tester,
      before: (app) {
        app.server.on('/v1/customer/addresses', [
          const FakeAnswer(200, {'addresses': <Object>[]}),
        ]);
        app.server.on('POST /v1/customer/orders', [FakeAnswer(201, _order())]);
      },
    );
    app.server.on('/v1/customer/addresses', [
      const FakeAnswer.none(),
      FakeAnswer(201, {
        'location': {'latitude': azaz.latitude, 'longitude': azaz.longitude},
        'label': 'home',
        'customLabel': null,
        'street': 'شارع القلعة، بناء 4',
        'floor': null,
        'landmark': 'قرب جامع النور',
        'contactPhone': null,
        'recipientName': null,
        'directions': null,
        'id': _addressId,
        'isDefault': false,
        'neighbourhood': 'الحي الشمالي',
      }),
      const FakeAnswer(200, {'addresses': <Object>[]}),
    ]);
    await _fillAddress(tester);
    await tester.ensureVisible(find.byKey(const Key('address-save')));
    await tester.tap(find.byKey(const Key('address-save')));
    await tester.pumpAndSettle();
    await _confirm(tester);
    expect(app.server.to('POST /v1/customer/orders'), isEmpty);
    await _confirm(tester);

    final saves = app.server
        .to('/v1/customer/addresses')
        .where((r) => r.method == 'POST')
        .toList();
    expect(saves, hasLength(2));
    final key = saves[0].headers['Idempotency-Key'];
    expect(key, isA<String>());
    expect(saves[1].headers['Idempotency-Key'], key);
    expect(app.bodyOf('POST /v1/customer/orders')['addressId'], _addressId);
    expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
    await app.done(tester);
  });

  // CU §4.7, Appendix C «Terms pending»: a version published while the app
  // stayed open is shown with «أوافق», then checkout quotes again.
  testWidgets('a pending version of the terms opens from checkout', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            version: 'v2',
            problems: [
              {'code': 'terms_pending', 'line': null, 'opensAt': null},
            ],
          ),
        ),
        FakeAnswer(200, _quote()),
      ],
    );
    expect(find.text('وافق على الشروط الجديدة لتتمكن من الطلب'), findsOne);
    app.terms(version: 2, body: 'الشروط الجديدة', pending: true);
    app.server.on('/v1/customer/terms/accept', [
      const FakeAnswer(200, {'status': 'accepted'}),
    ]);
    await tester.tap(find.text('عرض الشروط'));
    await tester.pumpAndSettle();
    expect(find.text('الشروط الجديدة'), findsOneWidget);

    app.terms(version: 2, body: 'الشروط الجديدة');
    await tester.tap(find.byKey(const Key('terms-accept')));
    await tester.pumpAndSettle();
    expect(app.bodyOf('/v1/customer/terms/accept'), {'version': 2});
    expect(find.text('وافق على الشروط الجديدة لتتمكن من الطلب'), findsNothing);
    expect(find.byKey(const Key('confirm-order')), findsOneWidget);
    await app.done(tester);
  });

  // CU §5.3, §10.6: the profile could not be read, so the router let the
  // customer reach checkout, and the server refuses the order.
  testWidgets('missing details open «أكمل بياناتك», then a new quote', (
    tester,
  ) async {
    const missing = FakeAnswer(200, {
      'completed': false,
      'profile': null,
      'phone': '+963944123456',
    });
    final app = await _checkout(
      tester,
      before: (app) => app.server.on('/v1/customer/profile', [
        const FakeAnswer(503, {'error': 'unavailable'}),
      ]),
      quotes: [
        FakeAnswer(
          200,
          _quote(
            problems: [
              {'code': 'details_missing', 'line': null, 'opensAt': null},
            ],
          ),
        ),
      ],
    );
    // As the customer opens it: pushed over the cart, over home.
    final router = app.container.read(routerProvider)..go('/');
    await tester.pumpAndSettle();
    router.push('/cart');
    await tester.pumpAndSettle();
    // The account is checkout's: the cart does not speak of it.
    expect(find.text('أكمل بياناتك لتتمكن من الطلب'), findsNothing);
    await tester.tap(cartNext);
    await tester.pumpAndSettle();
    expect(find.text('أكمل بياناتك لتتمكن من الطلب'), findsOneWidget);

    // Still unread: checkout says so and stays.
    await tester.tap(find.text('إكمال البيانات'));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر الاتصال بالخادم'), findsOneWidget);
    expect(find.byKey(const Key('confirm-order')), findsOneWidget);

    app.server.on('/v1/customer/profile', [missing]);
    await tester.tap(find.text('إكمال البيانات'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-first-name')), findsOneWidget);

    app.server.on('/v1/customer/quote', [FakeAnswer(200, _quote())]);
    app.completedProfile();
    await tester.enterText(find.byKey(const Key('profile-first-name')), 'سارة');
    await tester.tap(find.text('أنثى'));
    await tester.tap(find.byKey(const Key('profile-terms')));
    await tester.pump();
    await tester.tap(find.text('حفظ والعودة إلى الطلب'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-order')), findsOneWidget);
    expect(find.text('أكمل بياناتك لتتمكن من الطلب'), findsNothing);
    await app.done(tester);
  });

  testWidgets('details completed elsewhere only ask a new quote', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            problems: [
              {'code': 'details_missing', 'line': null, 'opensAt': null},
            ],
          ),
        ),
      ],
    );
    app.server.on('/v1/customer/quote', [FakeAnswer(200, _quote())]);
    await tester.tap(find.text('إكمال البيانات'));
    await tester.pumpAndSettle();
    expect(find.text('أكمل بياناتك لتتمكن من الطلب'), findsNothing);
    expect(find.byKey(const Key('confirm-order')), findsOneWidget);
    await app.done(tester);
  });

  // docs/domain/08, owner decision 2026-11-09: late cancellations stopped
  // ordering until support reviews the account; nothing to do in the app.
  testWidgets('a review stop refuses the order with no action', (tester) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            problems: [
              {'code': 'review_stop', 'line': null, 'opensAt': null},
            ],
          ),
        ),
      ],
    );
    expect(find.text('حسابك موقوف حتى مراجعة فريق الدعم'), findsOneWidget);
    expect(find.text('عرض الشروط'), findsNothing);
    expect(find.text('إعادة المحاولة'), findsNothing);
    expect(checkoutNextOn(tester), isFalse);
    await app.done(tester);
  });

  // CU §5.5, AP §8.8 (slice 2.11a): a fake order's dues block ordering until
  // paid at the office, which the button leads to.
  testWidgets('unpaid dues refuse the order with the amount', (tester) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            problems: [
              {
                'code': 'dues_unpaid',
                'line': null,
                'opensAt': null,
                'amount': {'amount': '24400', 'currency': 'TRY'},
              },
            ],
          ),
        ),
      ],
    );
    expect(
      find.text(
        'عليك ${_whole('244')} لـ FOX DROP. '
        'ادفعه في المكتب ليُفك الحظر تلقائياً.',
      ),
      findsOneWidget,
    );
    expect(find.text('موقع المكتب'), findsOneWidget);
    expect(find.text('تأكيد الطلب'), findsNothing);
    await app.done(tester);
  });

  // CU §5.5, AP §9.8 (slice 2.25a): a block from the panel refuses the order
  // with its reason and end.
  testWidgets('a block refuses the order with its reason and end', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            problems: [
              {
                'code': 'account_blocked',
                'line': null,
                'opensAt': null,
                'message': 'مخالفة شروط الاستخدام',
                'until': '2026-11-20T15:30:00.000Z',
              },
            ],
          ),
        ),
      ],
      before: (app) => app.server.on('/v1/customer/contact', [
        const FakeAnswer(200, {
          'phone': '+963944000000',
          'whatsapp': '+963944000001',
        }),
      ]),
    );
    expect(
      find.text('حسابك محظور حتى 20/11/2026 6:30 م: مخالفة شروط الاستخدام'),
      findsOneWidget,
    );
    // CU Appendix C «Pre-order problems»: «تواصل مع الدعم».
    await tester.tap(find.text('تواصل مع الدعم'));
    await tester.pumpAndSettle();
    expect(app.launched.last.host, 'wa.me');
    expect(find.text('تأكيد الطلب'), findsNothing);
    await app.done(tester);
  });

  testWidgets('a blocked order keeps the cart and shows the new quote', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(200, _quote()),
        FakeAnswer(
          200,
          _quote(
            version: 'v2',
            problems: [
              {'code': 'no_captain_nearby', 'line': null, 'opensAt': null},
            ],
          ),
        ),
      ],
      before: (app) => app.server.on('POST /v1/customer/orders', [
        const FakeAnswer(409, {'error': 'order_blocked'}),
      ]),
    );
    await _fillAddress(tester);
    await _confirm(tester);

    expect(find.text('الضغط عالٍ الآن، جرّب بعد دقائق'), findsWidgets);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(app.device.values['cart'], isNotNull);
    await app.done(tester);
  });

  testWidgets('an address outside the zones is refused with its text', (
    tester,
  ) async {
    await _checkout(
      tester,
      before: (app) => app.server.on('POST /v1/customer/orders', [
        const FakeAnswer(409, {'error': 'outside_zones'}),
      ]),
    );
    await _fillAddress(tester);
    await _confirm(tester);

    expect(find.text('العنوان خارج منطقة التوصيل'), findsOneWidget);
  });

  testWidgets('no order before the profile can be read', (tester) async {
    final app = await _checkout(
      tester,
      before: (app) => app.server.on('POST /v1/customer/orders', [
        FakeAnswer(201, _order()),
      ]),
    );
    app.server.on('/v1/customer/profile', [
      const FakeAnswer(503, {'error': 'unavailable'}),
    ]);
    app.container.invalidate(profileProvider);
    await _fillAddress(tester);
    await _confirm(tester);

    expect(app.server.to('POST /v1/customer/orders'), isEmpty);
    expect(find.text('تعذّر الاتصال بالخادم'), findsOneWidget);
    await app.done(tester);
  });

  // CU §4.4, §10.7 item 4 (Q11): the first order asks for notifications.
  Future<TestApp> notAllowed(WidgetTester tester) => _checkout(
    tester,
    before: (app) {
      app.permission.allowed = false;
      app.server.on('POST /v1/customer/orders', [FakeAnswer(201, _order())]);
    },
  );

  testWidgets('the first order asks for notifications, then places it', (
    tester,
  ) async {
    final app = await notAllowed(tester);
    await _fillAddress(tester);
    await _confirm(tester);

    expect(find.text('اسمح بالإشعارات لتعرف متى يصل طلبك'), findsOneWidget);
    expect(app.server.to('POST /v1/customer/orders'), isEmpty);
    await tester.tap(find.text('سماح'));
    await tester.pumpAndSettle();

    expect(app.permission.requests, 1);
    expect(app.server.to('POST /v1/customer/orders'), hasLength(1));
    expect(find.text('#10423'), findsOneWidget);
    expect(find.byKey(const Key('notifications-off')), findsNothing);
    await app.done(tester);
  });

  testWidgets('refused, the order goes and its screen links to the settings', (
    tester,
  ) async {
    final app = await notAllowed(tester);
    await _fillAddress(tester);
    await _confirm(tester);
    await tester.tap(find.text('ليس الآن'));
    await tester.pumpAndSettle();

    expect(app.permission.requests, 0);
    expect(app.server.to('POST /v1/customer/orders'), hasLength(1));
    expect(find.byKey(const Key('notifications-off')), findsOneWidget);
    await tester.tap(find.text('الإعدادات'));
    expect(app.permission.settingsOpened, 1);

    // Allowed in the settings, the banner goes when the app comes back.
    app.permission.allowed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('notifications-off')), findsNothing);
    await app.done(tester);
  });

  testWidgets('a later order never asks again', (tester) async {
    final app = await notAllowed(tester);
    app.device.values['notifications_asked'] = '1';
    await _fillAddress(tester);
    await _confirm(tester);

    expect(find.text('اسمح بالإشعارات لتعرف متى يصل طلبك'), findsNothing);
    expect(app.permission.requests, 0);
    expect(app.server.to('POST /v1/customer/orders'), hasLength(1));
    await app.done(tester);
  });

  testWidgets('a phone that allows notifications is not asked', (tester) async {
    final app = await _checkout(
      tester,
      before: (app) => app.server.on('POST /v1/customer/orders', [
        FakeAnswer(201, _order()),
      ]),
    );
    await _fillAddress(tester);
    await _confirm(tester);

    expect(find.text('اسمح بالإشعارات لتعرف متى يصل طلبك'), findsNothing);
    expect(app.server.to('POST /v1/customer/orders'), hasLength(1));
    expect(app.device.values['notifications_asked'], '1');
    await app.done(tester);
  });

  // CU §4.7, Appendix C «Emergency stop»: checkout's first quote says it
  // opened checkout; the stop's problem shows the browsing message and
  // keeps «تأكيد الطلب» off.
  testWidgets('during an emergency stop checkout counts and refuses', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      quotes: [
        FakeAnswer(
          200,
          _quote(
            problems: [
              {'code': 'emergency_stop', 'message': 'نتوقف قليلاً ونعود'},
            ],
          ),
        ),
      ],
    );
    expect(app.bodyOf('/v1/customer/quote')['openedCheckout'], isTrue);
    expect(find.text('نتوقف قليلاً ونعود'), findsOneWidget);
    expect(checkoutNextOn(tester), isFalse);

    // A later quote of the same checkout is not the opening one.
    app.container.invalidate(quoteProvider);
    await tester.pumpAndSettle();
    final quotes = app.server.to('/v1/customer/quote');
    expect(quotes.length, greaterThan(1));
    expect(
      app.bodyOf(
        '/v1/customer/quote',
        index: quotes.length - 1,
      )['openedCheckout'],
      isFalse,
    );
    await app.done(tester);
  });

  testWidgets('checkout opened from the cart asks its own quote', (
    tester,
  ) async {
    final app = await browsingApp(
      tester,
      signedIn: true,
      before: (app) {
        app.server.on('/v1/customer/quote', [FakeAnswer(200, _quote())]);
        app.server.on('/v1/customer/addresses', [
          const FakeAnswer(200, {'addresses': <Object>[]}),
        ]);
      },
    );
    await openSham(tester);
    await addShawarma(tester);
    app.container.read(routerProvider).push('/cart');
    await tester.pumpAndSettle();
    final before = app.server.to('/v1/customer/quote').length;
    expect(
      app.bodyOf('/v1/customer/quote', index: before - 1)['openedCheckout'],
      isFalse,
    );
    await tester.tap(find.byKey(const Key('cart-continue')));
    await tester.pumpAndSettle();
    final quotes = app.server.to('/v1/customer/quote');
    expect(quotes, hasLength(before + 1));
    expect(
      app.bodyOf('/v1/customer/quote', index: before)['openedCheckout'],
      isTrue,
    );
    await app.done(tester);
  });

  // A saved address near the point moves the point on opening (CU §10.3):
  // the opening quote is the first one sent, never lost to that move.
  testWidgets('the opening quote survives the preselected address', (
    tester,
  ) async {
    final app = await _checkout(
      tester,
      addresses: [
        {
          'id': _addressId,
          'label': 'home',
          'customLabel': null,
          // 44 m from the phone's point: preselected, so the point moves.
          'location': {'latitude': 36.5866, 'longitude': 37.0463},
          'neighbourhood': 'الحي الشمالي',
          'street': 'شارع القلعة، بناء 4',
          'floor': null,
          'landmark': 'قرب جامع النور',
          'contactPhone': null,
          'recipientName': null,
          'directions': null,
          'isDefault': true,
        },
      ],
    );
    expect(find.byKey(const Key('address-street')), findsNothing);
    final quotes = app.server.to('/v1/customer/quote');
    final opened = [
      for (var i = 0; i < quotes.length; i++)
        app.bodyOf('/v1/customer/quote', index: i)['openedCheckout'],
    ];
    expect(opened.where((o) => o == true), hasLength(1));
    expect(opened.first, isTrue);
    await app.done(tester);
  });

  group('the code (CU §10.4)', () {
    Future<void> apply(WidgetTester tester, String code) async {
      await tester.ensureVisible(find.byKey(const Key('coupon')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('coupon')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('code-field')), code);
      await tester.pump();
      await tester.tap(find.byKey(const Key('code-apply')));
      await tester.pumpAndSettle();
    }

    testWidgets('a code is applied, shown with «الخصم» and sent', (
      tester,
    ) async {
      final app = await _checkout(
        tester,
        quotes: [
          FakeAnswer(200, _quote()),
          FakeAnswer(
            200,
            _quote(
              version: 'v2',
              discount: '3000',
              total: '11000',
              promoCode: {
                'code': 'FOX10',
                'kind': 'percentage',
                'discount': '3000',
                'fixedAmountAboveItems': false,
              },
            ),
          ),
        ],
        before: (app) => app.server.on('POST /v1/customer/orders', [
          FakeAnswer(201, _order()),
        ]),
      );
      expect(app.bodyOf('/v1/customer/quote')['code'], isNull);
      await apply(tester, ' fox10 ');

      final quotes = app.server.to('/v1/customer/quote').length;
      expect(
        app.bodyOf('/v1/customer/quote', index: quotes - 1)['code'],
        'FOX10',
      );
      expect(find.textContaining('FOX10'), findsWidgets);
      expect(find.text('إزالة'), findsOneWidget);
      expect(_onButton('110 ₺'), findsOneWidget);
      expect(find.textContaining('ولا يُستعاد الفرق'), findsNothing);
      // Kept with the cart on the device.
      expect(app.device.values['cart'], contains('"code":"FOX10"'));

      await _fillAddress(tester);
      await _confirm(tester);
      final body = app.bodyOf('POST /v1/customer/orders');
      expect(body['code'], 'FOX10');
      expect(body['quoteVersion'], 'v2');
      await app.done(tester);
    });
  });
}
