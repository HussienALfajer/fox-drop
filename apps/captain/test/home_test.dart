import 'dart:async';
import 'dart:convert';

import 'package:captain/src/auth.dart';
import 'package:captain/src/joining/welcome_screen.dart';
import 'package:captain/src/work/location.dart';
import 'package:captain/src/work/order_view.dart';
import 'package:captain/src/work/work.dart';
import 'package:core_auth/testing.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

Map<String, Object?> bodyOf(TestApp app, String path) {
  final data = app.server.to(path).last.data;
  return (data is String ? jsonDecode(data) : data) as Map<String, Object?>;
}

void main() {
  testWidgets('goes online with the location and offline with the hand-in '
      'reminder (CA §7.2, §7.5, §4.3)', (tester) async {
    final app = TestApp();
    app.work(availability: [availabilityJson()]);
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('غير متصل'), findsOneWidget);
    expect(app.location.tracking, 0);

    app.server.on('/v1/captain/availability/online', [
      FakeAnswer(200, availabilityJson(state: 'online_available')),
    ]);
    app.work(availability: [availabilityJson(state: 'online_available')]);
    await tester.tap(find.byKey(const Key('online-switch')));
    await app.settle(tester);
    expect(bodyOf(app, '/v1/captain/availability/online'), {
      'appVersion': '0.1.0',
      'simulatedLocation': false,
    });
    expect(find.text('متصل متاح'), findsOneWidget);
    expect(app.location.tracking, 1);
    // «طوارئ» calls directly with the call permission (CA §4.5 check 8).
    expect(app.caller.prepared, 1);

    app.server.on('/v1/captain/availability/offline', [
      FakeAnswer(200, {'handIn': moneyJson('41000')}),
    ]);
    app.work(availability: [availabilityJson(usage: '41000')]);
    await tester.tap(find.byKey(const Key('online-switch')));
    await app.settle(tester);
    expect(find.text('عليك تسليم 410 ₺'), findsWidgets);
    await tester.tap(find.text('حسناً'));
    await app.settle(tester);
    expect(find.text('غير متصل'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('shows every block of going online (CA §7.2)', (tester) async {
    final app = TestApp();
    app.work(availability: [availabilityJson()]);
    await app.pump(tester);
    await app.live(tester);
    app.server.on('/v1/captain/availability/online', [
      const FakeAnswer(409, {
        'error': 'online_blocked',
        'blocks': [
          {'kind': 'cash_limit', 'limit': '500000'},
          {'kind': 'simulated_location'},
        ],
      }),
    ]);
    await tester.tap(find.byKey(const Key('online-switch')));
    await app.settle(tester);
    expect(
      find.text(
        'بلغت حد العهدة (5000 ₺). سلّم النقد في المكتب لتصلك العروض.\n'
        'أوقف تطبيقات تغيير الموقع لتتمكن من الاتصال.',
      ),
      findsOneWidget,
    );
    await app.done(tester);
  });

  testWidgets('a pending version of the terms opens before going online (K7)', (
    tester,
  ) async {
    final app = TestApp();
    app.terms(version: 2, pending: true);
    app.work(availability: [availabilityJson()]);
    await app.pump(tester);
    await app.live(tester);
    expect(find.byKey(const Key('terms-pending')), findsOneWidget);
    app.server.on('/v1/captain/availability/online', [
      const FakeAnswer(409, {
        'error': 'online_blocked',
        'blocks': [
          {'kind': 'terms_not_accepted'},
        ],
      }),
    ]);
    app.server.on('/v1/captain/terms/accept', [
      const FakeAnswer(200, {'status': 'accepted'}),
    ]);
    await tester.tap(find.byKey(const Key('online-switch')));
    await app.settle(tester);
    expect(find.byKey(const Key('terms-body')), findsOneWidget);

    app.terms(version: 2);
    await tester.tap(find.byKey(const Key('terms-accept')));
    await app.settle(tester);
    expect(app.server.to('/v1/captain/terms/accept'), hasLength(1));
    expect(find.byKey(const Key('terms-pending')), findsNothing);
    expect(find.byKey(const Key('online-switch')), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a refused location permission keeps the captain offline', (
    tester,
  ) async {
    final app = TestApp();
    app.work(availability: [availabilityJson()]);
    await app.pump(tester);
    await app.live(tester);
    app.location.problem = LocationProblem.denied;
    await tester.tap(find.byKey(const Key('online-switch')));
    await app.settle(tester);
    expect(
      find.text('اسمح لتطبيق الكابتن بالوصول إلى موقعك لتتمكن من الاتصال.'),
      findsOneWidget,
    );
    expect(app.server.to('/v1/captain/availability/online'), isEmpty);
    await app.done(tester);
  });

  testWidgets('rings the offer until it expires (CA §8.2–8.3)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'online_available')],
      offers: [offerJson(left: const Duration(milliseconds: 1500))],
    );
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('عرض جديد'), findsOneWidget);
    expect(find.text('تعيين من العمليات'), findsOneWidget);
    expect(find.text('35 ₺'), findsOneWidget);
    expect(find.text('مطعم الشام · 1.2 كم'), findsOneWidget);
    expect(find.text('تدفع للمطعم: 400 ₺'), findsOneWidget);
    expect(find.text('تقبض من الزبون: 410 ₺'), findsOneWidget);
    // C2: nothing of the customer's but the neighbourhood.
    expect(find.textContaining('أحمد'), findsNothing);
    await app.advance(tester, const Duration(seconds: 1));
    expect(app.ringer.ringing, isTrue);
    // CA §14 #1: the prompt over the lock screen says it.
    expect(app.ringer.ringText, 'عرض جديد: 35 ₺ — مطعم الشام');

    app.work(availability: [availabilityJson(state: 'online_available')]);
    await app.advance(tester, const Duration(seconds: 1));
    await app.settle(tester);
    expect(app.ringer.ringing, isFalse);
    expect(find.text('عرض جديد'), findsNothing);
    await app.done(tester);
  });

  testWidgets('a refused acceptance says the offer is gone (CA §8.3)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'online_available')],
      offers: [offerJson()],
    );
    await app.pump(tester);
    await app.live(tester);
    app.server.on('/v1/captain/offers/$offerId/accept', [
      const FakeAnswer(409, {'error': 'offer_unavailable'}),
    ]);
    app.work(availability: [availabilityJson(state: 'online_available')]);
    await tester.tap(find.text('قبول'));
    await app.settle(tester);
    expect(find.text('لم يعد العرض متاحاً'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('takes an order from the offer to delivery (CA §8.3, §9.1–9.8)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'online_available')],
      offers: [offerJson()],
    );
    await app.pump(tester);
    await app.live(tester);
    // The ring starts and stops at a second's check.
    await tester.pump(const Duration(seconds: 1));
    expect(app.ringer.ringing, isTrue);

    // Accept: the order becomes the active one, step 1.
    app.server.on('/v1/captain/offers/$offerId/accept', [
      FakeAnswer(200, {'offer': offerJson()}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson()],
    );
    await tester.tap(find.text('قبول'));
    await app.settle(tester);
    final accept = app.server.to('/v1/captain/offers/$offerId/accept').single;
    expect(accept.headers['Idempotency-Key'], isNotEmpty);
    expect(find.text('عرض جديد'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(app.ringer.ringing, isFalse);
    expect(find.text('الخطوة 1 من 4: إلى المطعم'), findsOneWidget);
    expect(find.text('الطلب #10423 · الأصناف: 2'), findsOneWidget);
    // Accepted here: no «عيّنتك العمليات».
    expect(find.textContaining('عيّنتك'), findsNothing);

    // Far from the restaurant the arrival is disabled (C6).
    app.location.move(pin);
    await app.settle(tester);
    expect(find.text('اقترب من المطعم لتأكيد الوصول'), findsOneWidget);
    app.location.move(restaurant);
    await app.settle(tester);
    expect(find.text('هل وصلت إلى المطعم؟'), findsOneWidget);

    await app.tapVisible(tester, find.text('ابدأ الملاحة'));
    expect(
      app.launched.last.toString(),
      'https://www.google.com/maps/dir/?api=1&destination=36.586%2C37.044',
    );

    app.server.on('/v1/captain/orders/$orderId/arrive', [
      FakeAnswer(200, {'order': orderJson(track: 'at_merchant', version: 4)}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(track: 'at_merchant', version: 4)],
    );
    await tester.tap(find.text('وصلت إلى المطعم'));
    await app.settle(tester);
    expect(bodyOf(app, '/v1/captain/orders/$orderId/arrive'), {
      'location': {
        'latitude': restaurant.latitude,
        'longitude': restaurant.longitude,
        'accuracyMetres': 8,
        'recordedAt': now.toIso8601String(),
        'simulated': false,
      },
    });

    // Step 2: the payment shows once every item is ticked (C7).
    expect(find.text('الخطوة 2 من 4: عند المطعم'), findsOneWidget);
    expect(find.text('تنتظر منذ 3 د'), findsOneWidget);
    expect(find.text('دفعت للمطعم واستلمت الطلب'), findsNothing);
    await tester.tap(find.text('2 × شاورما'));
    await tester.pump();
    expect(find.text('ادفع للمطعم: 400 ₺'), findsOneWidget);

    final pending = orderJson(
      track: 'pickup_pending',
      version: 5,
      request: requestJson(),
    );
    app.server.on('/v1/captain/orders/$orderId/pickup-request', [
      FakeAnswer(200, {'order': pending}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [pending],
    );
    await app.tapVisible(tester, find.text('دفعت للمطعم واستلمت الطلب'));
    await app.settle(tester);
    expect(bodyOf(app, '/v1/captain/orders/$orderId/pickup-request')['lines'], [
      moneyJson('40000'),
    ]);
    expect(find.text('بانتظار تأكيد المطعم'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);

    // The restaurant confirms: a chime, then step 3.
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [
        orderJson(
          status: 'picked_up',
          track: 'picked_up',
          version: 6,
          request: requestJson(status: 'confirmed', outcome: 'restaurant'),
        ),
      ],
    );
    app.transport.event('order.picked_up', 6);
    await app.settle(tester);
    expect(app.ringer.chimes, 1);
    expect(find.text('الخطوة 3 من 4: إلى الزبون'), findsOneWidget);
    expect(find.text('تم الاستلام — توجّه إلى الزبون'), findsWidgets);
    expect(find.text('أحمد'), findsOneWidget);
    expect(find.text('تقبض من الزبون: 410 ₺ · 10 \$'), findsOneWidget);
    expect(find.text('الزبون سيدفع بـ \$'), findsOneWidget);
    // C10: the number goes to the dialer only.
    expect(find.textContaining('944222222'), findsNothing);

    // Away from the pin «وصلت» asks for a reason first (K4).
    final atCustomer = orderJson(
      status: 'arrived',
      track: 'at_customer',
      version: 7,
      awayReason: 'pin_inaccurate',
    );
    app.server.on('/v1/captain/orders/$orderId/arrive-at-customer', [
      FakeAnswer(200, {'order': atCustomer}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [atCustomer],
    );
    await app.tapVisible(tester, find.text('وصلت'));
    await app.settle(tester);
    await tester.tap(find.text('موقع الزبون على الخريطة غير دقيق'));
    await tester.pump();
    await tester.tap(find.text('إرسال'));
    await app.settle(tester);
    expect(
      bodyOf(app, '/v1/captain/orders/$orderId/arrive-at-customer')['away'],
      {'reason': 'pin_inaccurate', 'note': null},
    );

    // Step 4: the exact amount in dollars, then «تم التسليم». The list
    // keeps its scroll, so its header is above the fold.
    await tester.scrollUntilVisible(
      find.text('الخطوة 4 من 4: عند الزبون'),
      -200,
      scrollable: find
          .descendant(
            of: find.byType(OrderView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('الخطوة 4 من 4: عند الزبون'), findsOneWidget);
    expect(find.text('المبلغ المطلوب'), findsOneWidget);
    await app.tapVisible(tester, find.byKey(const Key('exact-USD')));
    await tester.pump();
    app.server.on('/v1/captain/orders/$orderId/deliver', [
      FakeAnswer(200, summaryJson()),
    ]);
    app.work(availability: [availabilityJson(state: 'online_available')]);
    await app.tapVisible(tester, find.text('تم التسليم'));
    await app.settle(tester);
    final deliver = bodyOf(app, '/v1/captain/orders/$orderId/deliver');
    expect(deliver['received'], [moneyJson('1000', 'USD')]);
    expect(deliver['change'], isEmpty);
    expect(deliver['amountDue'], moneyJson('41000'));
    expect(deliver['shortfall'], isNull);
    // The arrival's reason covers the delivery (K4).
    expect(deliver['away'], isNull);

    // The summary (CA §9.8), then «إنهاء العمل».
    expect(find.text('ربحت من هذا الطلب: 35 ₺'), findsOneWidget);
    expect(find.text('تغيّرت عهدتك: +10 ₺'), findsOneWidget);
    expect(find.text('عليك تسليم اليوم: 410 ₺'), findsOneWidget);
    app.server.on('/v1/captain/availability/offline', [
      const FakeAnswer(200, {'handIn': null}),
    ]);
    app.work(availability: [availabilityJson()]);
    await tester.tap(find.text('إنهاء العمل'));
    await app.settle(tester);
    expect(app.server.to('/v1/captain/availability/offline'), hasLength(1));
    expect(find.text('غير متصل'), findsOneWidget);
    await app.done(tester);
  });

  // AP §9.9.3, CU §11.2 (slice 2.23d).
  testWidgets('delivers a free re-delivery with nothing to collect', (
    tester,
  ) async {
    final app = TestApp();
    final atCustomer = orderJson(
      status: 'arrived',
      track: 'at_customer',
      pickupPayment: '0',
      collect: '0',
      redeliveryOf: {'orderId': orderId, 'number': '10401'},
    );
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [atCustomer],
    );
    app.location.fix = fixAt(pin);
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('إعادة توصيل مجانية لطلب #10401'), findsOneWidget);
    app.server.on('/v1/captain/orders/$orderId/deliver', [
      FakeAnswer(200, summaryJson()),
    ]);
    await app.tapVisible(tester, find.text('تم التسليم'));
    await app.settle(tester);
    final deliver = bodyOf(app, '/v1/captain/orders/$orderId/deliver');
    expect(deliver['received'], isEmpty);
    expect(deliver['amountDue'], moneyJson('0'));
    await app.done(tester);
  });

  testWidgets('asks the shortfall reason the server requires (K16)', (
    tester,
  ) async {
    final app = TestApp();
    final atCustomer = orderJson(status: 'arrived', track: 'at_customer');
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [atCustomer],
    );
    app.location.fix = fixAt(pin);
    await app.pump(tester);
    await app.live(tester);
    await tester.enterText(find.byKey(const Key('received-TRY')), '400');
    await tester.pump();
    // Only the server knows what is rounding (AP §8.6).
    expect(find.textContaining('أقل من المطلوب'), findsNothing);
    app.server.on('/v1/captain/orders/$orderId/deliver', [
      FakeAnswer(409, {
        'error': 'shortfall_reason_required',
        'shortfall': moneyJson('1000'),
      }),
      FakeAnswer(200, summaryJson()),
    ]);
    await app.tapVisible(tester, find.text('تم التسليم'));
    await app.settle(tester);
    expect(find.text('المبلغ المقبوض أقل من المطلوب بـ 10 ₺'), findsOneWidget);
    expect(
      bodyOf(app, '/v1/captain/orders/$orderId/deliver')['shortfall'],
      isNull,
    );
    // Without a reason nothing is sent.
    await app.tapVisible(tester, find.text('تم التسليم'));
    await tester.pump();
    expect(find.text('اختر السبب'), findsOneWidget);
    expect(app.server.to('/v1/captain/orders/$orderId/deliver'), hasLength(1));
    await app.tapVisible(tester, find.text('خطأ في العد'));
    await tester.pump();
    await app.tapVisible(tester, find.text('تم التسليم'));
    await app.settle(tester);
    final deliver = bodyOf(app, '/v1/captain/orders/$orderId/deliver');
    expect(deliver['received'], [moneyJson('40000')]);
    expect(deliver['shortfall'], {'reason': 'counting_error', 'note': null});
    expect(find.text('ربحت من هذا الطلب: 35 ₺'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('computes the change in the base currency (CA §9.7)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(status: 'arrived', track: 'at_customer')],
    );
    app.location.fix = fixAt(pin);
    await app.pump(tester);
    await app.live(tester);
    await tester.enterText(find.byKey(const Key('received-TRY')), '500');
    await tester.pump();
    expect(find.text('الباقي: 90 ₺'), findsOneWidget);
    app.server.on('/v1/captain/orders/$orderId/deliver', [
      const FakeAnswer(409, {'error': 'overpaid'}),
    ]);
    await tester.enterText(find.byKey(const Key('change-TRY')), '80');
    await tester.pump();
    await app.tapVisible(tester, find.text('تم التسليم'));
    await app.settle(tester);
    expect(bodyOf(app, '/v1/captain/orders/$orderId/deliver')['change'], [
      moneyJson('8000'),
    ]);
    expect(find.text('سجّل الباقي الذي أعدته للزبون'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('sends a command again with the same key until the server '
      'answers (CA §4.6)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson()],
    );
    await app.pump(tester);
    await app.live(tester);
    app.location.move(restaurant);
    await app.settle(tester);
    app.server.on('/v1/captain/orders/$orderId/arrive', [
      const FakeAnswer.none(),
      const FakeAnswer(503, {'error': 'unavailable'}),
      FakeAnswer(200, {'order': orderJson(track: 'at_merchant', version: 4)}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(track: 'at_merchant', version: 4)],
    );
    await app.tapVisible(tester, find.text('وصلت إلى المطعم'));
    await app.settle(tester);
    final calls = app.server.to('/v1/captain/orders/$orderId/arrive');
    expect(calls, hasLength(3));
    expect(
      calls.map((c) => c.headers['Idempotency-Key']).toSet(),
      hasLength(1),
    );
    expect(find.text('الخطوة 2 من 4: عند المطعم'), findsOneWidget);

    // A new command has a new key.
    await app.tapVisible(tester, find.text('2 × شاورما'));
    await tester.pump();
    app.server.on('/v1/captain/orders/$orderId/pickup-request', [
      const FakeAnswer(409, {'error': 'amount_mismatch'}),
    ]);
    await app.tapVisible(tester, find.text('دفعت للمطعم واستلمت الطلب'));
    await app.settle(tester);
    expect(
      app.server
          .to('/v1/captain/orders/$orderId/pickup-request')
          .single
          .headers['Idempotency-Key'],
      isNot(calls.first.headers['Idempotency-Key']),
    );
    expect(find.text('المبلغ لا يطابق المطلوب'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('an item-unavailable report holds the pickup until it closes '
      '(CA §9 step 2, RA §8.12)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      // The opening read, the read when the channel comes up, then the
      // read after the event.
      orders: [
        orderJson(track: 'at_merchant', itemReportOpen: true),
        orderJson(track: 'at_merchant', itemReportOpen: true),
        orderJson(track: 'at_merchant', version: 4),
      ],
    );
    await app.pump(tester);
    await app.live(tester);
    await app.tapVisible(tester, find.text('2 × شاورما'));
    await tester.pump();
    expect(find.text('بانتظار تعديل الطلب من العمليات'), findsOneWidget);
    expect(find.text('دفعت للمطعم واستلمت الطلب'), findsNothing);

    // Operations closed the report: the event fetches the order again.
    app.transport.send(
      captainChannel,
      const RealtimePublication({
        'type': 'order.item_report_closed',
        'orderId': orderId,
        'number': '10423',
        'version': 4,
        'reason': 'الصنف متوفر بعد التحقق',
      }),
    );
    await app.settle(tester);
    expect(find.text('بانتظار تعديل الطلب من العمليات'), findsNothing);
    expect(find.text('دفعت للمطعم واستلمت الطلب'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a pickup refused with item_report_open says the order waits '
      'for operations (CA §9 step 2)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(track: 'at_merchant')],
    );
    await app.pump(tester);
    await app.live(tester);
    await app.tapVisible(tester, find.text('2 × شاورما'));
    await tester.pump();
    app.server.on('/v1/captain/orders/$orderId/pickup-request', [
      const FakeAnswer(409, {'error': 'item_report_open'}),
    ]);
    await app.tapVisible(tester, find.text('دفعت للمطعم واستلمت الطلب'));
    await app.settle(tester);
    expect(find.text('بانتظار تعديل الطلب من العمليات'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('counts the pickup request down on the server clock (CA §9.4)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(track: 'pickup_pending', request: requestJson())],
    );
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('تنتظر منذ 3 د'), findsOneWidget);
    await app.advance(tester, const Duration(seconds: 5));
    await app.advance(tester, const Duration(seconds: 1));
    expect(find.text('0:54'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a new phone signed in while online asks for the location '
      'before tracking (CA §4.9, §4.3)', (tester) async {
    final app = TestApp();
    // A released device: the captain is online, and this phone never went
    // online, so it never asked; first it is refused.
    app.location.problem = LocationProblem.denied;
    app.work(availability: [availabilityJson(state: 'online_available')]);
    await app.pump(tester);
    await app.live(tester);
    expect(app.location.accessAsked, greaterThan(0));
    expect(app.location.tracking, 0);

    // The next state tries again, and the phone allows it now.
    app.location.problem = null;
    app.work(availability: [availabilityJson(state: 'online_available')]);
    app.container.invalidate(workFeedProvider);
    await app.settle(tester);
    expect(app.location.tracking, 1);
    await app.done(tester);
  });

  testWidgets('a sign-out while online stops the location (CA §4.3)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(availability: [availabilityJson(state: 'online_available')]);
    await app.pump(tester);
    await app.live(tester);
    final tracker = app.container.read(locationTrackerProvider);
    expect(tracker.tracking, isTrue);
    app.server.on('/v1/captain/auth/sign-out', [const FakeAnswer(200, {})]);
    // Not awaited: the sign-out completes while the frames are pumped.
    unawaited(app.container.read(captainAuth.session.notifier).signOut());
    await app.settle(tester);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(tracker.tracking, isFalse);
    expect(await tracker.queued, 0);
    await app.done(tester);
  });

  testWidgets('an acceptance refused for another reason rings again '
      '(CA §8.3)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'online_available')],
      offers: [offerJson()],
    );
    await app.pump(tester);
    await app.live(tester);
    app.server.on('/v1/captain/offers/$offerId/accept', [
      const FakeAnswer(422, {'error': 'idempotency_key_reused'}),
    ]);
    await tester.tap(find.text('قبول'));
    await app.settle(tester);
    await app.advance(tester, const Duration(seconds: 1));
    expect(find.text('تعذّر الإرسال، حاول مرة أخرى.'), findsOneWidget);
    expect(find.text('عرض جديد'), findsOneWidget);
    expect(app.ringer.ringing, isTrue);
    await app.done(tester);
  });

  testWidgets('says when operations changed the amount due (CA §9.7)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(status: 'arrived', track: 'at_customer')],
    );
    app.location.fix = fixAt(pin);
    await app.pump(tester);
    await app.live(tester);
    final changed = orderJson(
      status: 'arrived',
      track: 'at_customer',
      version: 9,
    )..['collect'] = moneyJson('45000');
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [changed],
    );
    app.transport.event('order.edited', 9);
    await app.settle(tester);
    expect(find.text('تغيّر المبلغ المطلوب إلى 450 ₺'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('opens the work rules and the FAQ from Content (CA §11.4, §13)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(availability: [availabilityJson()]);
    await app.pump(tester);
    await app.live(tester);
    await tester.tap(find.text('المزيد'));
    await app.settle(tester);
    await tester.tap(find.text('قواعد العمل'));
    await app.settle(tester);
    expect(find.text('العمل حر.'), findsOneWidget);
    expect(find.text('الخوذة إلزامية.'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await app.settle(tester);
    await tester.tap(find.text('الأسئلة الشائعة'));
    await app.settle(tester);
    await tester.tap(find.text('متى أستلم أرباحي؟'));
    await app.settle(tester);
    expect(find.text('كل يوم خميس.'), findsOneWidget);
    // Read once for both screens.
    expect(app.server.to('/v1/captain/content'), hasLength(1));
    await app.done(tester);
  });

  testWidgets('reads the lists again when a reason was removed (AP §9.13)', (
    tester,
  ) async {
    final app = TestApp();
    final atCustomer = orderJson(status: 'arrived', track: 'at_customer');
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [atCustomer],
    );
    app.location.fix = fixAt(pin);
    await app.pump(tester);
    await app.live(tester);
    await tester.enterText(find.byKey(const Key('received-TRY')), '400');
    await tester.pump();
    app.server.on('/v1/captain/orders/$orderId/deliver', [
      FakeAnswer(409, {
        'error': 'shortfall_reason_required',
        'shortfall': moneyJson('1000'),
      }),
      const FakeAnswer(400, {'error': 'unknown_reason'}),
    ]);
    await app.tapVisible(tester, find.text('تم التسليم'));
    await app.settle(tester);
    expect(app.server.to('/v1/captain/content'), hasLength(1));
    await app.tapVisible(tester, find.text('خطأ في العد'));
    await tester.pump();
    final fresh = contentJson();
    (fresh['reasons']! as Map)['shortfall'] = [
      {
        'code': 'customer_short',
        'label': 'الزبون لا يملك المبلغ كاملاً',
        'note': 'none',
      },
    ];
    app.server.on('/v1/captain/content', [FakeAnswer(200, fresh)]);
    await app.tapVisible(tester, find.text('تم التسليم'));
    await app.settle(tester);
    expect(find.text('تغيّرت قائمة الأسباب، اختر السبب من جديد'), findsWidgets);
    expect(app.server.to('/v1/captain/content'), hasLength(2));
    expect(find.text('خطأ في العد'), findsNothing);
    // The shortfall still needs a reason, from the list read again.
    expect(find.text('الزبون لا يملك المبلغ كاملاً'), findsOneWidget);
    await app.done(tester);
  });

  // CA §6.3 item 2, §14 #31, §15: the banner after no connection, a chime
  // when the stop starts or ends, read again on each broadcast.
  testWidgets('the emergency stop shows its banner and chimes on and off', (
    tester,
  ) async {
    const text =
        'المنصة متوقفة مؤقتاً عن استقبال طلبات جديدة. أكملوا الطلبات الحالية.';
    final app = TestApp();
    app.work(availability: [availabilityJson()]);
    app.emergencyStop(active: true);
    await app.pump(tester);
    await app.live(tester);
    expect(find.text(text), findsOneWidget);
    expect(app.ringer.chimes, 0);

    app.emergencyStop();
    app.transport.send(
      captainChannel,
      const RealtimePublication({
        'type': 'platform.emergency_stop',
        'active': false,
      }),
    );
    await app.settle(tester);
    expect(find.text(text), findsNothing);
    expect(app.ringer.chimes, 1);

    // «التطبيقات» changed: the platform is read again.
    final reads = app.server.to('/v1/captain/platform').length;
    app.transport.send(
      captainChannel,
      const RealtimePublication({
        'type': 'platform.app_changed',
        'app': 'captain',
      }),
    );
    await app.settle(tester);
    expect(app.server.to('/v1/captain/platform'), hasLength(reads + 1));
    await app.done(tester);
  });

  testWidgets(
    'offers a handover «استلام من كابتن», and the second captain receives it near the first (CA §9.10.1)',
    (tester) async {
      final app = TestApp();
      app.work(
        availability: [availabilityJson()],
        offers: [
          offerJson(
            handover: {
              'fromCaptainName': 'سامر',
              'location': {
                'latitude': firstCaptain.latitude,
                'longitude': firstCaptain.longitude,
                'recordedAt': now.toIso8601String(),
              },
            },
          ),
        ],
      );
      await app.pump(tester);
      await app.live(tester);
      expect(find.text('استلام من كابتن'), findsOneWidget);
      expect(find.text('لا تدفع شيئاً'), findsOneWidget);
      expect(find.textContaining('من الكابتن سامر'), findsOneWidget);
      expect(find.textContaining('تدفع للمطعم'), findsNothing);

      // Accepted: step 1 leads to the first captain.
      app.server.on('/v1/captain/offers/$offerId/accept', [
        FakeAnswer(200, {'offer': offerJson()}),
      ]);
      app.work(
        availability: [availabilityJson(state: 'busy')],
        orders: [
          orderJson(
            status: 'arrived',
            track: 'at_customer',
            pickupPayment: '0',
            pickedUp: true,
            handover: handoverJson(),
            payWith: {'amount': '5000', 'currency': 'USD', 'change': '4000'},
          ),
        ],
      );
      await app.tapVisible(tester, find.text('قبول'));
      await app.settle(tester);
      expect(find.text('الخطوة 1 من 4: استلام من كابتن'), findsOneWidget);
      expect(find.text('من الكابتن سامر'), findsOneWidget);
      expect(find.text('لا تدفع شيئاً'), findsOneWidget);
      // CU U54: the second captain prepares the change too.
      expect(find.text('مع الزبون 50 \$. جهّز الباقي: 40 \$'), findsOneWidget);
      expect(find.text('اتصال بالكابتن'), findsOneWidget);
      final receive = find.widgetWithText(
        FilledButton,
        'استلمت الطلب من الكابتن سامر',
      );

      // Far from the first captain, the button waits.
      app.location.move(restaurant);
      await app.settle(tester);
      expect(find.text('اقترب من الكابتن لتأكيد الاستلام'), findsOneWidget);
      expect(tester.widget<FilledButton>(receive).onPressed, isNull);

      app.location.move(firstCaptain);
      await app.settle(tester);
      app.server.on('/v1/captain/orders/$orderId/receive-handover', [
        FakeAnswer(200, {
          'order': orderJson(
            status: 'picked_up',
            track: 'picked_up',
            pickedUp: true,
          ),
        }),
      ]);
      app.work(
        availability: [availabilityJson(state: 'busy')],
        orders: [
          orderJson(status: 'picked_up', track: 'picked_up', pickedUp: true),
        ],
      );
      await app.tapVisible(tester, receive);
      await app.settle(tester);
      expect(
        app.server.to('/v1/captain/orders/$orderId/receive-handover'),
        hasLength(1),
      );
      expect(find.text('الخطوة 3 من 4: إلى الزبون'), findsOneWidget);
      await app.done(tester);
    },
  );

  testWidgets(
    'the first captain waits for the second, then sees the card until «حسناً» (CA §9.10.1)',
    (tester) async {
      final app = TestApp();
      final picked = orderJson(
        status: 'picked_up',
        track: 'picked_up',
        pickedUp: true,
      );
      app.work(
        availability: [availabilityJson(state: 'busy')],
        orders: [picked],
      );
      await app.pump(tester);
      await app.live(tester);
      expect(find.text('الخطوة 3 من 4: إلى الزبون'), findsOneWidget);

      app.work(
        availability: [availabilityJson(state: 'busy')],
        orders: [
          orderJson(
            status: 'picked_up',
            track: 'picked_up',
            pickedUp: true,
            version: 4,
            handover: handoverJson(role: 'giving', name: 'باسل'),
          ),
        ],
      );
      app.transport.event('order.handover_assigned', 4);
      await app.settle(tester);
      expect(find.byKey(const Key('handover-wait')), findsOneWidget);
      expect(
        find.text('سيستلم الكابتن باسل الطلب منك. انتظره في موقعك.'),
        findsWidgets,
      );
      expect(find.text('اتصال بالكابتن'), findsOneWidget);
      expect(find.text('وصلت'), findsNothing);
      expect(app.ringer.chimes, 1);

      app.work(
        availability: [availabilityJson(state: 'offline')],
        handedOver: handedOverJson(),
      );
      app.transport.event('order.handed_over', 5);
      await app.settle(tester);
      expect(find.text('سلّمت الطلب للكابتن باسل'), findsOneWidget);
      expect(app.ringer.cancellations, 1);

      app.server.on('/v1/captain/orders/$orderId/acknowledge-handover', [
        const FakeAnswer(200, {'order': null, 'handedOver': null}),
      ]);
      app.work(availability: [availabilityJson(state: 'offline')]);
      await app.tapVisible(tester, find.text('حسناً'));
      await app.settle(tester);
      expect(
        app.server.to('/v1/captain/orders/$orderId/acknowledge-handover'),
        hasLength(1),
      );
      expect(find.text('سلّمت الطلب للكابتن باسل'), findsNothing);
      await app.done(tester);
    },
  );

  testWidgets('«لا أريد طلبات جديدة» during an order, then offline with the '
      'hand-in (CA §7.3, §7.5)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy', usage: '4000')],
      orders: [orderJson(track: 'at_merchant')],
    );
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('متصل'), findsNothing);
    app.server.on('/v1/captain/availability/last-order', [
      FakeAnswer(
        200,
        availabilityJson(
          state: 'last_order',
          lastOrderBy: 'captain',
          usage: '4000',
        ),
      ),
    ]);
    app.work(
      availability: [
        availabilityJson(
          state: 'last_order',
          lastOrderBy: 'captain',
          usage: '4000',
        ),
      ],
      orders: [orderJson(track: 'at_merchant')],
    );
    await app.tapVisible(tester, find.text('لا أريد طلبات جديدة'));
    await app.settle(tester);
    expect(app.server.to('/v1/captain/availability/last-order'), hasLength(1));
    expect(find.text('ستصبح غير متصل بعد هذا الطلب.'), findsOneWidget);

    // The order left the captain and the last order ended: offline, with
    // the cash to hand in.
    app.work(availability: [availabilityJson(usage: '4000')]);
    app.transport.signal('captain.availability_changed');
    await app.settle(tester);
    expect(find.text('غير متصل'), findsOneWidget);
    expect(find.text('عليك تسليم 40 ₺'), findsWidgets);
    await app.done(tester);
  });

  testWidgets('«مشكلة» calls operations and sends «لا أستطيع إكمال الطلب», '
      'then «بانتظار العمليات» with «تراجع» (CA §9.11)', (tester) async {
    final app = TestApp();
    app.server.on('/v1/captain/contact', [
      const FakeAnswer(200, {
        'phone': '+963944000000',
        'whatsapp': '+963944000001',
      }),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(track: 'at_merchant')],
    );
    await app.pump(tester);
    await app.live(tester);
    await app.tapVisible(tester, find.text('مشكلة'));
    await app.settle(tester);
    await tester.tap(find.text('اتصال بالعمليات'));
    await app.settle(tester);
    expect(app.launched.last, Uri(scheme: 'tel', path: '+963944000000'));

    final asked = orderJson(
      track: 'at_merchant',
      version: 4,
      cannotComplete: {
        'reason': 'حادث',
        'note': null,
        'at': now.toIso8601String(),
      },
    );
    app.server.on('/v1/captain/orders/$orderId/cannot-complete', [
      FakeAnswer(200, {'order': asked}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [asked],
    );
    await tester.tap(find.text('لا أستطيع إكمال الطلب'));
    await app.settle(tester);
    await tester.tap(find.text('حادث'));
    await app.settle(tester);
    await tester.tap(find.text('إرسال'));
    await app.settle(tester);
    final body = bodyOf(app, '/v1/captain/orders/$orderId/cannot-complete');
    expect(body['reason'], 'accident');
    expect(body['note'], isNull);
    expect(find.text('بانتظار العمليات'), findsOneWidget);
    // «مشكلة» no longer offers a second request.
    await app.tapVisible(tester, find.text('مشكلة'));
    await app.settle(tester);
    expect(find.text('لا أستطيع إكمال الطلب'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await app.settle(tester);

    final back = orderJson(track: 'at_merchant', version: 5);
    app.server.on('/v1/captain/orders/$orderId/cannot-complete/withdraw', [
      FakeAnswer(200, {'order': back}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [back],
    );
    await app.tapVisible(tester, find.text('تراجع'));
    await app.settle(tester);
    expect(
      app.server.to('/v1/captain/orders/$orderId/cannot-complete/withdraw'),
      hasLength(1),
    );
    expect(find.text('بانتظار العمليات'), findsNothing);
    await app.done(tester);
  });

  testWidgets('«طوارئ» needs a 2-second press, calls operations and sends '
      'the location, then only calls (CA §9.11, C15, K12)', (tester) async {
    final app = TestApp();
    app.server.on('/v1/captain/contact', [
      const FakeAnswer(200, {'phone': '+963944000000', 'whatsapp': null}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(track: 'picked_up', pickedUp: true)],
    );
    await app.pump(tester);
    await app.live(tester);
    final button = find.text('طوارئ');
    await tester.ensureVisible(button);
    await app.settle(tester);

    // A short press does nothing.
    var press = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    await press.up();
    await app.settle(tester);
    expect(app.caller.calls, isEmpty);
    expect(app.server.to('/v1/captain/orders/$orderId/emergency'), isEmpty);

    final pressed = orderJson(
      track: 'picked_up',
      pickedUp: true,
      version: 4,
      emergency: {'at': now.toIso8601String(), 'located': true},
    );
    app.server.on('/v1/captain/orders/$orderId/emergency', [
      FakeAnswer(200, {'order': pressed}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [pressed],
    );
    press = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2100));
    await press.up();
    await app.settle(tester);
    expect(app.caller.calls, ['+963944000000']);
    final body = bodyOf(app, '/v1/captain/orders/$orderId/emergency');
    expect((body['location'] as Map<String, Object?>)['latitude'], isNotNull);
    expect(
      find.text('أُبلغت العمليات بالطوارئ وموقعك. ابقَ في مكان آمن.'),
      findsOneWidget,
    );
    // The number stays on the phone for a press without signal.
    expect(
      await app.container
          .read(captainAuth.store)
          .read('captain.operations_phone'),
      '+963944000000',
    );

    // Open: it cannot be withdrawn, and another press only calls.
    press = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2100));
    await press.up();
    await app.settle(tester);
    expect(app.caller.calls, hasLength(2));
    expect(
      app.server.to('/v1/captain/orders/$orderId/emergency'),
      hasLength(1),
    );
    await app.done(tester);
  });

  testWidgets('«طوارئ» without signal calls the number kept on the phone, '
      'and says no location went (CA §9.11)', (tester) async {
    final app = TestApp();
    app.server.on('/v1/captain/contact', [const FakeAnswer(503, {})]);
    final pressed = orderJson(
      track: 'picked_up',
      pickedUp: true,
      version: 4,
      emergency: {'at': now.toIso8601String(), 'located': false},
    );
    app.server.on('/v1/captain/orders/$orderId/emergency', [
      FakeAnswer(200, {'order': pressed}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(track: 'picked_up', pickedUp: true)],
    );
    await app.pump(
      tester,
      stored: {...signedIn(), 'captain.operations_phone': '+963944000009'},
    );
    await app.live(tester);
    final button = find.text('طوارئ');
    await tester.ensureVisible(button);
    await app.settle(tester);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [pressed],
    );
    final press = await tester.startGesture(tester.getCenter(button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2100));
    await press.up();
    await app.settle(tester);
    expect(app.caller.calls, ['+963944000009']);
    expect(
      find.text('أُبلغت العمليات بالطوارئ، ولم يصل موقعك. ابقَ في مكان آمن.'),
      findsOneWidget,
    );
    await app.done(tester);
  });

  testWidgets('says why C3 took the captain offline, with the chime '
      '(CA §7.4)', (tester) async {
    const text =
        'لم ترد على 3 عروض متتالية، فأصبحت غير متصل. اضغط «متصل» عندما تكون جاهزاً.';
    final app = TestApp();
    app.work(
      availability: [
        availabilityJson(state: 'online_available'),
        availabilityJson(offersExpired: 3),
      ],
    );
    // Read online first, then offline once the channel is live.
    await app.pump(tester);
    await app.live(tester);
    // The state's line, and the message once.
    expect(find.text(text), findsNWidgets(2));
    expect(find.byKey(const Key('offers-expired')), findsOneWidget);
    expect(app.ringer.chimes, 1);
    await app.done(tester);
  });

  testWidgets('shows a force offline during an order with its reason, '
      'without the switch (CA §7.6, K18)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [
        availabilityJson(
          state: 'last_order',
          lastOrderBy: 'forced',
          lastOrderReason: 'تأخر في التسليم',
        ),
      ],
      orders: [orderJson(track: 'at_merchant')],
    );
    await app.pump(tester);
    await app.live(tester);
    expect(
      find.text(
        'فصلتك العمليات من الاتصال: تأخر في التسليم. ستصبح غير متصل بعد هذا الطلب.',
      ),
      findsOneWidget,
    );
    expect(find.text('لا أريد طلبات جديدة'), findsNothing);
    await app.done(tester);
  });

  testWidgets('shows the order operations took away until «حسناً» (CA §9.10)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(track: 'at_merchant')],
    );
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('الخطوة 2 من 4: عند المطعم'), findsOneWidget);

    app.work(
      availability: [availabilityJson(state: 'online_available')],
      withdrawn: withdrawnJson(cash: 'not_returned'),
    );
    app.transport.event('order.reassigned', 4);
    await app.settle(tester);
    expect(find.text('سُحب منك الطلب: تأخر الكابتن'), findsOneWidget);
    expect(
      find.text('لا تسترجع المبلغ، يُخصم من المطعم في التسوية'),
      findsOneWidget,
    );
    expect(app.ringer.cancellations, 1);
    expect(app.ringer.chimes, 0);

    app.server.on('/v1/captain/orders/$orderId/acknowledge-withdrawal', [
      const FakeAnswer(200, {'order': null, 'withdrawn': null}),
    ]);
    app.work(availability: [availabilityJson(state: 'online_available')]);
    await app.tapVisible(tester, find.text('حسناً'));
    await app.settle(tester);
    expect(
      app.server.to('/v1/captain/orders/$orderId/acknowledge-withdrawal'),
      hasLength(1),
    );
    expect(find.textContaining('سُحب منك الطلب'), findsNothing);
    expect(find.text('متصل متاح'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('shows the order operations cancelled until «حسناً» (CA §9.10)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(track: 'at_merchant')],
    );
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('الخطوة 2 من 4: عند المطعم'), findsOneWidget);

    app.work(
      availability: [availabilityJson(state: 'online_available')],
      cancelled: cancelledJson(compensation: moneyJson('1500')),
    );
    app.transport.event('order.cancelled', 4);
    await app.settle(tester);
    expect(find.text('أُلغيت المهمة: طلب الزبون الإلغاء'), findsOneWidget);
    expect(find.text('استرجع المبلغ من المطعم'), findsOneWidget);
    expect(find.text('تعويض: 15 ₺'), findsOneWidget);
    expect(app.ringer.cancellations, 1);
    expect(app.ringer.chimes, 0);

    app.server.on('/v1/captain/orders/$orderId/acknowledge-cancellation', [
      const FakeAnswer(200, {'order': null, 'cancelled': null}),
    ]);
    app.work(availability: [availabilityJson(state: 'online_available')]);
    await app.tapVisible(tester, find.text('حسناً'));
    await app.settle(tester);
    expect(
      app.server.to('/v1/captain/orders/$orderId/acknowledge-cancellation'),
      hasLength(1),
    );
    expect(find.textContaining('أُلغيت المهمة'), findsNothing);
    expect(find.text('متصل متاح'), findsOneWidget);
    expect(app.ringer.cancellations, 1);
    await app.done(tester);
  });

  testWidgets('shows the outcome operations set, the food and the pay, '
      'until «حسناً» (CA §9.10, §9.12)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(status: 'picked_up', track: 'picked_up')],
    );
    await app.pump(tester);
    await app.live(tester);

    app.work(
      availability: [availabilityJson(state: 'online_available')],
      ended: endedJson(pay: moneyJson('2500')),
    );
    app.transport.event('order.outcome_set', 6);
    await app.settle(tester);
    expect(find.text('أنهت العمليات الطلب: تعذّر التسليم.'), findsOneWidget);
    expect(find.text('أعِد الطعام إلى المطعم'), findsOneWidget);
    expect(find.text('أجرك من الطلب: 25 ₺'), findsOneWidget);
    expect(app.ringer.chimes, 1);

    app.server.on('/v1/captain/orders/$orderId/acknowledge-outcome', [
      const FakeAnswer(200, {'order': null, 'cancelled': null, 'ended': null}),
    ]);
    app.work(availability: [availabilityJson(state: 'online_available')]);
    await app.tapVisible(tester, find.byKey(const Key('outcome-ok')));
    await app.settle(tester);
    expect(
      app.server.to('/v1/captain/orders/$orderId/acknowledge-outcome'),
      hasLength(1),
    );
    expect(find.textContaining('أنهت العمليات'), findsNothing);
    await app.done(tester);
  });

  testWidgets('an outcome with an amount to collect opens the payment screen '
      'and records it (CA §9.10, K9)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [orderJson(status: 'picked_up', track: 'picked_up')],
    );
    await app.pump(tester);
    await app.live(tester);

    final waiting =
        orderJson(status: 'picked_up', track: 'picked_up', version: 7)
          ..['outcomeToCollect'] = {
            'outcome': 'free',
            'amount': moneyJson('5000'),
            'equivalents': [moneyJson('500', 'USD')],
          };
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [waiting],
    );
    app.transport.event('order.outcome_set', 7);
    await app.settle(tester);
    expect(find.text('بانتظار تسجيل التحصيل'), findsOneWidget);
    expect(find.text('أنهت العمليات الطلب: مجاني. اقبض 50 ₺.'), findsWidgets);
    expect(app.ringer.chimes, 1);
    // CA §9.7: the amount in the other accepted currencies too.
    expect(find.byKey(const Key('exact-USD')), findsOneWidget);

    app.server.on('/v1/captain/orders/$orderId/outcome-payment', [
      FakeAnswer(200, summaryJson()),
    ]);
    app.work(availability: [availabilityJson(state: 'online_available')]);
    await app.tapVisible(tester, find.byKey(const Key('exact-TRY')));
    await tester.pump();
    await app.tapVisible(tester, find.text('تم التسليم'));
    await app.settle(tester);
    final body = bodyOf(app, '/v1/captain/orders/$orderId/outcome-payment');
    expect(body['received'], [moneyJson('5000')]);
    expect(body['amountDue'], moneyJson('5000'));
    // CA §15: the fix goes with the command.
    expect(body['location'], isNotNull);
    expect(find.text('ربحت من هذا الطلب: 35 ₺'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('shows the charge when the captain is responsible (CA §10.6)', (
    tester,
  ) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson()],
      ended: endedJson(
        outcome: 'damaged',
        food: 'destroyed',
        charge: moneyJson('20400'),
      ),
    );
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('أنهت العمليات الطلب: تالف.'), findsOneWidget);
    expect(find.text('أتلف الطعام'), findsOneWidget);
    expect(find.text('خُصم من مستحقاتك 204 ₺: تالف'), findsOneWidget);
    expect(find.textContaining('أجرك'), findsNothing);
    await app.done(tester);
  });

  testWidgets('a cancellation waiting on opening shows without its sound, '
      'with the cash kept by the restaurant (CA §9.10)', (tester) async {
    final app = TestApp();
    app.work(
      availability: [availabilityJson()],
      cancelled: cancelledJson(cash: 'not_returned'),
    );
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('أُلغيت المهمة: طلب الزبون الإلغاء'), findsOneWidget);
    expect(
      find.text('لا تسترجع المبلغ، يُخصم من المطعم في التسوية'),
      findsOneWidget,
    );
    expect(find.textContaining('تعويض'), findsNothing);
    expect(app.ringer.cancellations, 0);
    await app.done(tester);
  });

  testWidgets('«تنبيه الزبون» at the door, the answer\'s chime, «الزبون لا '
      'يستجيب» and operations\' «انتظر» (CA §9.9)', (tester) async {
    final app = TestApp();
    Map<String, Object?> door({
      int left = 3,
      DateTime? next,
      Map<String, Object?>? answer,
      DateTime? reportableAt,
      Map<String, Object?>? report,
    }) => {
      'pingsLeft': left,
      'nextPingAt': left == 0 ? null : (next ?? now).toIso8601String(),
      'answer': answer,
      'reportableAt': reportableAt?.toIso8601String(),
      'report': report,
    };
    Map<String, Object?> atDoor(Map<String, Object?> noAnswer, {int v = 5}) =>
        orderJson(
          status: 'arrived',
          track: 'at_customer',
          pickedUp: true,
          version: v,
          noAnswer: noAnswer,
        );
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [atDoor(door())],
    );
    await app.pump(tester);
    await app.live(tester);
    expect(find.text('التنبيهات المتبقية: 3'), findsOneWidget);

    final pinged = atDoor(
      door(left: 2, next: now.add(const Duration(minutes: 5))),
      v: 6,
    );
    app.server.on('/v1/captain/orders/$orderId/ping-customer', [
      FakeAnswer(200, {'order': pinged}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [pinged],
    );
    final ping = find.byKey(const Key('ping-customer'));
    await app.tapVisible(tester, ping);
    await app.settle(tester);
    expect(
      app.server.to('/v1/captain/orders/$orderId/ping-customer'),
      hasLength(1),
    );
    expect(tester.widget<OutlinedButton>(ping).onPressed, isNull);
    expect(find.text('التنبيهات المتبقية: 2'), findsOneWidget);
    expect(
      find.textContaining('يمكنك التنبيه مرة أخرى الساعة'),
      findsOneWidget,
    );

    // The customer answers «أنا قادم»: a chime and the line.
    final answered = atDoor(
      door(
        left: 2,
        next: now.add(const Duration(minutes: 5)),
        answer: {'answer': 'coming', 'at': now.toIso8601String()},
      ),
      v: 7,
    );
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [answered],
    );
    app.transport.event('order.ping_answered', 7);
    await app.settle(tester);
    expect(app.ringer.chimes, greaterThan(0));
    expect(find.text('الزبون رأى التنبيه وهو قادم'), findsWidgets);

    // Every ping sent and 15 minutes passed: «الزبون لا يستجيب».
    final reportable = atDoor(
      door(left: 0, reportableAt: now.subtract(const Duration(seconds: 1))),
      v: 8,
    );
    final reported = atDoor(
      door(
        left: 0,
        report: {
          'at': now.toIso8601String(),
          'waitedAt': null,
          'waitMessage': null,
        },
      ),
      v: 9,
    );
    app.server.on('/v1/captain/orders/$orderId/customer-not-answering', [
      FakeAnswer(200, {'order': reported}),
    ]);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [reportable],
    );
    app.transport.event('order.customer_pinged', 8);
    await app.settle(tester);
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [reported],
    );
    final report = find.byKey(const Key('customer-not-answering'));
    await tester.ensureVisible(report);
    await tester.tap(report);
    await app.settle(tester);
    expect(find.text('العمليات تراجع الطلب — انتظر تعليماتهم'), findsOneWidget);

    // Operations answer «انتظر» with a message: a chime and the card.
    final waited = atDoor(
      door(
        left: 0,
        reportableAt: now.add(const Duration(minutes: 15)),
        report: {
          'at': now.toIso8601String(),
          'waitedAt': now.toIso8601String(),
          'waitMessage': 'الزبون في الطريق',
        },
      ),
      v: 10,
    );
    final chimes = app.ringer.chimes;
    app.work(
      availability: [availabilityJson(state: 'busy')],
      orders: [waited],
    );
    app.transport.event('order.no_answer_waited', 10);
    await app.settle(tester);
    expect(app.ringer.chimes, greaterThan(chimes));
    expect(find.text('العمليات: انتظر الزبون. الزبون في الطريق'), findsWidgets);
    expect(find.byKey(const Key('customer-not-answering')), findsNothing);
    await app.done(tester);
  });
}
