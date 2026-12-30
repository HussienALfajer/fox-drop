import 'package:core_api/core_api.dart';
import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_realtime/core_realtime.dart';
import 'package:core_time/core_time.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/orders/captain_map.dart';
import 'package:customer/src/orders/door_ring.dart';
import 'package:customer/src/orders/order_live.dart';
import 'package:customer/src/home/order_card.dart';
import 'package:customer/src/router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';
import 'support.dart';

const _orderId = runningId;

const _captain = {
  'firstName': 'سامر',
  'vehicle': 'motorbike',
  'atRestaurant': false,
  'canCall': false,
};

const _callPath = '/v1/customer/orders/$_orderId/captain-call';

String _status(WidgetTester tester) {
  final tile = tester.widget<ListTile>(find.byKey(const Key('order-status')));
  final title = (tile.title! as Text).data!;
  final subtitle = (tile.subtitle as Text?)?.data;
  return subtitle == null ? title : '$title — $subtitle';
}

// CU §11: the order screen follows the order live (CU §4.3).
void main() {
  Future<TestApp> open(
    WidgetTester tester,
    List<FakeAnswer> answers, {
    void Function(TestApp app)? before,
    bool follows = false,
  }) async {
    // The captain stands at each position, a few seconds after it.
    if (follows) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
    }
    final app = TestApp(
      signedIn: true,
      overrides: [
        if (follows)
          serverClockProvider.overrideWithValue(
            ServerClock(deviceNow: () => DateTime.utc(2026, 11, 7, 12, 30, 20)),
          ),
      ],
    );
    app.server.on('/v1/customer/orders/$_orderId', answers);
    before?.call(app);
    app.server.on('/v1/customer/orders/active', [
      const FakeAnswer(200, {'orders': <Object>[]}),
    ]);
    await app.pump(tester);
    app.container.read(routerProvider).go('/orders/$_orderId');
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('each newer event fetches the order and shows its status', (
    tester,
  ) async {
    final app = await open(tester, [
      FakeAnswer(200, {'order': orderJson()}),
      FakeAnswer(200, {
        'order': orderJson(
          status: 'accepted',
          version: 3,
          captain: _captain,
          promisedAt: '2026-11-07T12:45:00.000Z',
        ),
      }),
      FakeAnswer(200, {
        'order': orderJson(
          status: 'ready',
          version: 5,
          captain: {..._captain, 'atRestaurant': true},
          promisedAt: '2026-11-07T12:45:00.000Z',
        ),
      }),
    ]);
    // Until it answers, the head of a sent order says it.
    expect(find.text('أرسلنا طلبك إلى مطعم الشام'), findsOneWidget);
    expect(find.textContaining('30–40'), findsOneWidget);
    expect(tester.widget<OrderSteps>(find.byType(OrderSteps)).reached, 1);

    const channel = 'order:$_orderId';
    app.transport.send(channel, const RealtimeUp(recovered: true));
    app.transport.send(
      channel,
      const RealtimePublication({'orderId': _orderId, 'version': 3}),
    );
    await tester.pumpAndSettle();
    expect(
      _status(tester),
      'المطعم يحضّر طلبك — الكابتن سامر في طريقه إلى المطعم',
    );
    // The restaurant has confirmed: its step is done, and the next one current.
    Icon icon(String step) => tester.widget<Icon>(
      find.descendant(
        of: find.byKey(Key('step-$step')),
        matching: find.byType(Icon),
      ),
    );
    expect(icon('confirm').icon, Icons.check_circle);
    expect(icon('preparing').icon, Icons.radio_button_checked);
    expect(icon('onTheWay').icon, Icons.radio_button_unchecked);
    // 12:45 UTC is 3:45 م on Azaz's clock.
    expect(find.text('يصل حوالي 3:45 م'), findsOneWidget);
    expect(find.byKey(const Key('captain-card')), findsOneWidget);
    expect(find.text('دراجة نارية'), findsOneWidget);

    // An older or repeated event is ignored.
    app.transport.send(
      channel,
      const RealtimePublication({'orderId': _orderId, 'version': 3}),
    );
    await tester.pumpAndSettle();
    expect(app.server.to('/v1/customer/orders/$_orderId'), hasLength(2));

    app.transport.send(
      channel,
      const RealtimePublication({'orderId': _orderId, 'version': 5}),
    );
    await tester.pumpAndSettle();
    expect(_status(tester), 'طلبك جاهز — الكابتن يستلم طلبك الآن');
    await app.done(tester);
  });

  testWidgets('the item-unavailable banner and a moved time follow the '
      "order's events (CU §11.6)", (tester) async {
    final app = await open(tester, [
      FakeAnswer(200, {
        'order': orderJson(
          status: 'accepted',
          version: 2,
          promisedAt: '2026-11-07T12:45:00.000Z',
        ),
      }),
      FakeAnswer(200, {
        'order': orderJson(
          status: 'accepted',
          version: 3,
          promisedAt: '2026-11-07T12:45:00.000Z',
          itemReport: {'at': '2026-11-07T12:20:00.000Z'},
        ),
      }),
      FakeAnswer(200, {
        'order': orderJson(
          status: 'accepted',
          version: 4,
          promisedAt: '2026-11-07T13:00:00.000Z',
        ),
      }),
    ]);
    const banner =
        'المطعم أبلغ أن صنفاً في طلبك غير متوفر. سيتصل بك فريق '
        'FOX DROP الآن.';
    expect(find.text(banner), findsNothing);
    // The title's subtitle and the time line (CU §11.2).
    expect(find.text('يصل حوالي 3:45 م'), findsNWidgets(2));

    const channel = 'order:$_orderId';
    app.transport.send(channel, const RealtimeUp(recovered: true));
    app.transport.send(
      channel,
      const RealtimePublication({
        'type': 'order.item_reported',
        'orderId': _orderId,
        'version': 3,
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text(banner), findsOneWidget);

    // Operations edited the time; the report closed meanwhile.
    app.transport.send(
      channel,
      const RealtimePublication({
        'type': 'order.time_changed',
        'orderId': _orderId,
        'version': 4,
        'reason': 'promised_time_changed',
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text(banner), findsNothing);
    expect(find.text('يصل حوالي 3:45 م'), findsNothing);
    expect(find.text('يصل حوالي 4:00 م'), findsNWidgets(2));
    await app.done(tester);
  });

  testWidgets('the order shows «الخصم» with its code (CU §10.4)', (
    tester,
  ) async {
    final app = await open(tester, [
      FakeAnswer(200, {
        'order': orderJson(
          promoCode: 'FOX10',
          discount: '3000',
          total: '11000',
        ),
      }),
    ]);
    expect(find.text('الخصم (FOX10)'), findsOneWidget);
    expect(find.text('30 ₺'), findsOneWidget);
    expect(find.text('110 ₺'), findsWidgets);
    await app.done(tester);
  });

  testWidgets('an order without a code has no «الخصم» line', (tester) async {
    final app = await open(tester, [
      FakeAnswer(200, {'order': orderJson()}),
    ]);
    expect(find.byKey(const Key('order-discount')), findsNothing);
    await app.done(tester);
  });

  testWidgets('an order the restaurant did not answer says so (CU §11.9)', (
    tester,
  ) async {
    final app = await open(
      tester,
      [
        FakeAnswer(200, {
          'order': orderJson(
            status: 'cancelled',
            version: 2,
            cancellation: {
              'at': '2026-11-07T12:07:00.000Z',
              'reason': 'merchant_auto_cancel',
              'text': 'لم يرد المطعم على طلبك',
              'byCustomer': false,
            },
          ),
        }),
      ],
      before: (app) => app.server.on('/v1/customer/restaurants', [
        FakeAnswer(200, {
          'restaurants': [card(nourId, 'مطعم النور')],
        }),
      ]),
    );
    expect(_status(tester), 'لم يرد المطعم على طلبك، نعتذر');
    expect(find.byKey(const Key('step-confirm')), findsNothing);
    // CU §11.9: with similar restaurants at its pin, and no rebuild.
    expect(find.byKey(const Key('similar-$nourId')), findsOneWidget);
    expect(
      app.server.to('/v1/customer/restaurants').single.uri.queryParameters,
      {'latitude': '36.5862', 'longitude': '37.0463', 'similarTo': shamId},
    );
    expect(find.byKey(const Key('order-without-unavailable')), findsNothing);
    await app.done(tester);
  });

  group('a rejected order (CU §11.9, Q22)', () {
    Map<String, Object?> line(
      String itemId,
      String name, {
      List<String> options = const [],
      String? note,
      int quantity = 1,
    }) => {
      'position': 0,
      'itemId': itemId,
      'name': name,
      'quantity': quantity,
      'note': note,
      'options': [
        for (final id in options) {'id': id, 'name': 'خيار', 'priceDelta': '0'},
      ],
      'unitPrice': '5000',
      'lineTotal': '5000',
      'added': false,
      'quantityBefore': null,
    };

    final rejected = orderJson(
      status: 'rejected',
      version: 2,
      rejection: {
        'at': '2026-11-07T12:03:00.000Z',
        'reason': 'item_unavailable',
        'text': 'بعض الأصناف غير متوفرة: فلافل',
        'unavailableItemIds': [falafelId],
      },
      lines: [
        line(
          shawarmaId,
          'شاورما دجاج',
          options: [largeId, cheeseId],
          note: 'بدون بصل',
          quantity: 2,
        ),
        line(falafelId, 'فلافل'),
        line(fulId, 'فول'),
      ],
    );

    void answers(TestApp app) {
      app.server.on('/v1/customer/restaurants', [
        FakeAnswer(200, {
          'restaurants': [card(nourId, 'مطعم النور')],
        }),
      ]);
      app.server.on('/v1/customer/restaurants/$shamId', [
        FakeAnswer(200, shamPage()),
      ]);
    }

    testWidgets('shows the reason and the similar restaurants at its pin', (
      tester,
    ) async {
      final app = await open(tester, [
        FakeAnswer(200, {'order': rejected}),
      ], before: answers);
      expect(
        _status(tester),
        'نعتذر، لم يقبل المطعم طلبك — بعض الأصناف غير متوفرة: فلافل',
      );
      expect(find.text('مطاعم مشابهة'), findsOneWidget);
      expect(find.byKey(const Key('similar-$nourId')), findsOneWidget);
      final asked = app.server.to('/v1/customer/restaurants').single;
      expect(asked.uri.queryParameters, {
        'latitude': '36.5862',
        'longitude': '37.0463',
        'similarTo': shamId,
      });
      await app.done(tester);
    });

    testWidgets(
      '«اطلب بدون الأصناف غير المتوفرة» rebuilds the cart at current prices',
      (tester) async {
        final app = await open(tester, [
          FakeAnswer(200, {'order': rejected}),
        ], before: answers);
        await tester.tap(find.byKey(const Key('order-without-unavailable')));
        await tester.pumpAndSettle();

        final cart = app.container.read(cartProvider).value!.cart!;
        expect(cart.restaurantId, shamId);
        // The falafel is left out; the breakfast item is out of its window
        // now, so it is skipped and named.
        expect(cart.lines, hasLength(1));
        final shawarma = cart.lines.single;
        expect(shawarma.optionIds, [largeId, cheeseId]);
        expect(shawarma.quantity, 2);
        expect(shawarma.note, 'بدون بصل');
        // 5000 + 1000 large + 500 cheese, from today's menu.
        expect(shawarma.unitPrice, '6500');
        expect(find.text('لم نضف: فول لأنها غير متوفرة'), findsOneWidget);
        expect(app.container.read(routerProvider).state.uri.path, '/cart');
        await app.done(tester);
      },
    );

    testWidgets('a note that is refused today is left out, its line stays', (
      tester,
    ) async {
      final app = await open(tester, [
        FakeAnswer(200, {
          'order': {
            ...rejected,
            'lines': [
              line(
                shawarmaId,
                'شاورما دجاج',
                options: [largeId],
                note: 'اتصل 0944 123 456',
              ),
            ],
          },
        }),
      ], before: answers);
      await tester.tap(find.byKey(const Key('order-without-unavailable')));
      await tester.pumpAndSettle();
      final kept = app.container.read(cartProvider).value!.cart!.lines.single;
      expect(kept.optionIds, [largeId]);
      expect(kept.note, isNull);
      await app.done(tester);
    });

    testWidgets('asks before it replaces a cart that is not empty', (
      tester,
    ) async {
      final app = await open(tester, [
        FakeAnswer(200, {'order': rejected}),
      ], before: answers);
      const kept = CartLine(
        itemId: falafelId,
        name: 'فلافل',
        optionIds: [],
        optionNames: [],
        quantity: 1,
        note: null,
        unitPrice: '3000',
        currency: 'TRY',
      );
      await app.container
          .read(cartProvider.notifier)
          .startNew(nourId, 'مطعم النور', kept);
      await tester.tap(find.byKey(const Key('order-without-unavailable')));
      await tester.pumpAndSettle();
      expect(
        find.text('ستُستبدل سلتك الحالية من مطعم النور. هل تتابع؟'),
        findsOneWidget,
      );
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(
        app.container.read(cartProvider).value!.cart!.restaurantId,
        nourId,
      );

      await tester.tap(find.byKey(const Key('order-without-unavailable')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      expect(
        app.container.read(cartProvider).value!.cart!.restaurantId,
        shamId,
      );
      await app.done(tester);
    });

    testWidgets('offers no rebuild for another reason', (tester) async {
      final app = await open(tester, [
        FakeAnswer(200, {
          'order': orderJson(
            status: 'rejected',
            version: 2,
            rejection: {
              'at': '2026-11-07T12:03:00.000Z',
              'reason': 'restaurant_closed',
              'text': 'المطعم مغلق حالياً',
              'unavailableItemIds': <String>[],
            },
          ),
        }),
      ], before: answers);
      expect(
        _status(tester),
        'نعتذر، لم يقبل المطعم طلبك — المطعم مغلق حالياً',
      );
      expect(find.byKey(const Key('order-without-unavailable')), findsNothing);
      expect(find.byKey(const Key('similar-$nourId')), findsOneWidget);
      await app.done(tester);
    });
  });

  testWidgets('a failed order shows its reason, and a free one that nothing '
      'was paid (CU §11.9, AP §8.9)', (tester) async {
    Map<String, Object?> outcome(String code, String status, String? text) => {
      'at': '2026-11-07T12:40:00.000Z',
      'outcome': code,
      'status': status,
      'text': text,
      'amountToCollect': {'amount': '0', 'currency': 'TRY'},
      'awaitingCollection': false,
    };
    final app = await open(tester, [
      FakeAnswer(200, {
        'order': orderJson(
          status: 'failed',
          version: 9,
          outcome: outcome(
            'failed_other',
            'failed',
            'تعذّر الوصول إليك أو إلى العنوان',
          ),
        ),
      }),
    ]);
    expect(_status(tester), 'تعذّر التسليم — تعذّر الوصول إليك أو إلى العنوان');
    await app.done(tester);
    final free = await open(tester, [
      FakeAnswer(200, {
        'order': orderJson(
          status: 'delivered',
          version: 9,
          outcome: outcome('free', 'delivered', null),
        ),
      }),
    ]);
    expect(_status(tester), contains('لم تدفع شيئاً لهذا الطلب'));
    await free.done(tester);
  });

  testWidgets('an outcome waiting for its amount says what is due now '
      '(CU §11.6, K9)', (tester) async {
    final app = await open(tester, [
      FakeAnswer(200, {
        'order': orderJson(
          status: 'arrived',
          version: 9,
          outcome: {
            'at': '2026-11-07T12:40:00.000Z',
            'outcome': 'free',
            'status': 'delivered',
            'text': null,
            'amountToCollect': {'amount': '5000', 'currency': 'TRY'},
            'awaitingCollection': true,
          },
        ),
      }),
    ]);
    expect(_status(tester), contains('المبلغ المطلوب الآن: 50 ₺'));
    await app.done(tester);
  });

  testWidgets('an order operations cancelled shows its reason (CU §11.9)', (
    tester,
  ) async {
    final app = await open(tester, [
      FakeAnswer(200, {
        'order': orderJson(
          status: 'cancelled',
          version: 3,
          cancellation: {
            'at': '2026-11-07T12:07:00.000Z',
            'reason': 'no_captain',
            'text': 'لم نجد كابتناً متاحاً لطلبك',
            'byCustomer': false,
          },
        ),
      }),
    ]);
    // The customer-facing reason the order kept from Content (CU Appendix C).
    expect(_status(tester), 'أُلغي طلبك — لم نجد كابتناً متاحاً لطلبك');
    expect(find.byKey(const Key('cancel-compensation')), findsNothing);
    await app.done(tester);
  });

  testWidgets('a cancelled order shows its compensation code (CU §11.9)', (
    tester,
  ) async {
    final app = await open(tester, [
      FakeAnswer(200, {
        'order': orderJson(
          status: 'cancelled',
          version: 3,
          cancellation: {
            'at': '2026-11-07T12:07:00.000Z',
            'reason': 'no_captain',
            'text': 'لم نجد كابتناً متاحاً لطلبك',
            'byCustomer': false,
            'compensation': {
              'code': 'K7PQRSTU',
              'kind': 'percentage',
              'amount': null,
              'percentBp': 2000,
              'maxDiscount': {'amount': '5000', 'currency': 'TRY'},
              'validTo': '2026-12-07T12:07:00.000Z',
            },
          },
        ),
      }),
    ]);
    final tile = find.byKey(const Key('cancel-compensation'));
    expect(
      find.descendant(
        of: tile,
        matching: find.text('لك كود تعويض 20% بحد أقصى 50 ₺: K7PQRSTU'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text('ينتهي 07/12/2026')),
      findsOneWidget,
    );
    await app.done(tester);
  });

  testWidgets('a late order shows its late code (CU §11.6)', (tester) async {
    final app = await open(tester, [
      FakeAnswer(200, {
        'order': {
          ...orderJson(status: 'picked_up', version: 6),
          'lateCode': {
            'code': 'L4TECODE',
            'kind': 'percentage',
            'amount': null,
            'percentBp': 1500,
            'maxDiscount': null,
            'validTo': '2026-12-07T13:20:00.000Z',
            'issuedAt': '2026-11-07T13:20:00.000Z',
          },
        },
      }),
    ]);
    final tile = find.byKey(const Key('late-code'));
    expect(
      find.descendant(
        of: tile,
        matching: find.text(
          'تأخر طلبك، وهذا كود خصم 15% لطلبك القادم: L4TECODE',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tile, matching: find.text('ينتهي 07/12/2026')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('late-code-codes')), findsOneWidget);
    await app.done(tester);
  });

  group('the map from the pickup (CU §11.3)', () {
    const route = '/v1/customer/orders/$_orderId/route';
    const channel = 'order:$_orderId';
    const pin = GeoPoint(36.59, 37.046);
    const start = GeoPoint(36.587, 37.046);
    Matcher at(double latitude) => isA<GeoPoint>()
        .having((p) => p.latitude, 'latitude', closeTo(latitude, 1e-6))
        .having((p) => p.longitude, 'longitude', closeTo(37.046, 1e-6));
    Map<String, Object?> routeJson({bool line = true}) => {
      'captain': {
        'latitude': start.latitude,
        'longitude': start.longitude,
        'recordedAt': '2026-11-07T12:30:00.000Z',
      },
      'destination': {'latitude': pin.latitude, 'longitude': pin.longitude},
      'restaurant': {'latitude': 36.5862, 'longitude': 37.0463},
      'route': {
        'metres': 400,
        'seconds': 80,
        'method': line ? 'road' : 'straight_x1.3',
        'line': line
            ? [
                {'latitude': start.latitude, 'longitude': start.longitude},
                {'latitude': pin.latitude, 'longitude': pin.longitude},
              ]
            : null,
      },
    };
    Map<String, Object?> position(double latitude, String at) => {
      'type': 'captain.position',
      'schema': 1,
      'orderId': _orderId,
      'latitude': latitude,
      'longitude': 37.046,
      'recordedAt': at,
    };

    testWidgets('no map before the pickup', (tester) async {
      final app = await open(tester, [
        FakeAnswer(200, {
          'order': orderJson(status: 'accepted', version: 3, captain: _captain),
        }),
      ]);
      expect(find.byKey(const Key('captain-map')), findsNothing);
      expect(app.server.to(route), isEmpty);
      await app.done(tester);
    });

    testWidgets('shows the captain, the pin and the line, and follows the '
        'captain live', (tester) async {
      final app = await open(
        tester,
        [
          FakeAnswer(200, {
            'order': orderJson(
              status: 'picked_up',
              version: 6,
              captain: _captain,
            ),
          }),
        ],
        follows: true,
        before: (app) => app.server.on(route, [FakeAnswer(200, routeJson())]),
      );
      expect(find.byKey(const Key('captain-map')), findsOneWidget);
      expect(app.rideMap.drawing.ahead, const [start, pin]);

      // A new position moves the captain; an older one is dropped; the
      // order is not read again (a position has no version).
      final reads = app.server.to('/v1/customer/orders/$_orderId').length;
      app.transport.send(
        channel,
        RealtimePublication(position(36.588, '2026-11-07T12:30:10.000Z')),
      );
      await tester.pumpAndSettle();
      expect(app.rideMap.drawing.ahead!.first, at(36.588));
      expect(app.rideMap.drawing.behind.last, at(36.588));
      app.transport.send(
        channel,
        RealtimePublication(position(36.5875, '2026-11-07T12:30:05.000Z')),
      );
      await tester.pumpAndSettle();
      expect(app.rideMap.drawing.ahead!.first, at(36.588));
      expect(app.server.to('/v1/customer/orders/$_orderId'), hasLength(reads));
      expect(app.server.to(route), hasLength(1));

      // The first subscription reads nothing more; a later reconnect
      // without recovery reads the route again.
      app.transport.send(channel, const RealtimeUp(recovered: false));
      await tester.pumpAndSettle();
      expect(app.server.to(route), hasLength(1));
      app.server.on(route, [FakeAnswer(200, routeJson(line: false))]);
      app.transport.send(channel, const RealtimeUp(recovered: false));
      await tester.pumpAndSettle();
      expect(app.server.to(route), hasLength(2));
      expect(app.rideMap.drawing.ahead, isNull);
      // The newer point it had stays, and no way is invented from it.
      expect(app.rideMap.drawing.dotted, [at(36.588), pin]);

      // A handover reads the new captain's way.
      app.server.on(route, [FakeAnswer(200, routeJson())]);
      app.transport.send(
        channel,
        const RealtimePublication({
          'type': 'order.handed_over',
          'orderId': _orderId,
          'version': 7,
        }),
      );
      await tester.pumpAndSettle();
      expect(app.server.to(route), hasLength(3));
      expect(app.rideMap.drawing.ahead, const [start, pin]);
      await app.done(tester);
    });

    testWidgets('a failed read shows no map, and reads again 30 seconds '
        'later', (tester) async {
      final app = await open(
        tester,
        [
          FakeAnswer(200, {
            'order': orderJson(
              status: 'arrived',
              version: 7,
              captain: _captain,
            ),
          }),
        ],
        follows: true,
        before: (app) => app.server.on(route, [const FakeAnswer(500, {})]),
      );
      expect(find.byKey(const Key('captain-map')), findsNothing);
      app.server.on(route, [FakeAnswer(200, routeJson())]);
      await tester.pump(followRetry);
      await tester.pumpAndSettle();
      expect(app.server.to(route), hasLength(2));
      expect(find.byKey(const Key('captain-map')), findsOneWidget);
      await app.done(tester);
    });
  });

  test('positionOf reads only this order\'s captain.position', () {
    final data = {
      'type': 'captain.position',
      'orderId': _orderId,
      'latitude': 36.5,
      'longitude': 37.0,
      'recordedAt': '2026-11-07T12:30:00.000Z',
    };
    expect(positionOf(data, _orderId)?.point, const GeoPoint(36.5, 37.0));
    expect(positionOf({...data, 'orderId': 'other'}, _orderId), isNull);
    expect(positionOf({...data, 'type': 'order.delivered'}, _orderId), isNull);
    expect(positionOf({...data, 'latitude': null}, _orderId), isNull);
  });

  group('«مساعدة» and «إلغاء الطلب» (CU §11.4–11.5)', () {
    void reasons(TestApp app) {
      app.server.on('/v1/customer/content', [
        const FakeAnswer(200, {
          'reasons': {
            'customer_cancel': [
              {'code': 'changed_mind', 'label': 'غيّرت رأيي', 'note': 'none'},
              {'code': 'other', 'label': 'سبب آخر', 'note': 'optional'},
            ],
            'customer_problem': <Object?>[],
            'order_note': <Object?>[],
            'restaurant_rating_low': <Object?>[],
            'restaurant_rating_mid': <Object?>[],
            'restaurant_rating_high': <Object?>[],
            'captain_rating_low': <Object?>[],
            'captain_rating_mid': <Object?>[],
            'captain_rating_high': <Object?>[],
          },
          'faq': <Object?>[],
        }),
      ]);
      app.server.on('/v1/customer/contact', [
        const FakeAnswer(200, {
          'phone': '+963944000000',
          'whatsapp': '+963944000001',
        }),
      ]);
    }

    const cancelPath = '/v1/customer/orders/$_orderId/cancel';

    Future<void> openCancel(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('order-help')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('help-cancel')));
      await tester.pumpAndSettle();
    }

    // CU §11.2, AP §9.9.3 (slice 2.23d).
    testWidgets(
      'shows a free re-delivery with its badge and offers no cancellation',
      (tester) async {
        final app = await open(tester, [
          FakeAnswer(200, {
            'order': orderJson(
              total: '0',
              redeliveryOf: {'orderId': _orderId, 'number': '10401'},
            ),
          }),
        ], before: reasons);
        expect(find.text('إعادة توصيل مجانية لطلب #10401'), findsOneWidget);
        expect(find.byKey(const Key('order-cancel')), findsNothing);
        await tester.tap(find.byKey(const Key('order-help')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('help-cancel')), findsNothing);
        expect(find.byKey(const Key('help-cancel-via-support')), findsNothing);
        await app.done(tester);
      },
    );

    testWidgets(
      'cancels a placed order with a reason, then shows «ألغيت طلبك»',
      (tester) async {
        final app = await open(
          tester,
          [
            FakeAnswer(200, {'order': orderJson()}),
            FakeAnswer(200, {
              'order': orderJson(
                status: 'cancelled',
                version: 2,
                cancellation: {
                  'at': '2026-11-07T12:02:00.000Z',
                  'reason': 'other',
                  'text': 'نعتذر، لم نتمكن من إكمال طلبك',
                  'byCustomer': true,
                },
              ),
            }),
          ],
          before: (app) {
            reasons(app);
            app.server.on(cancelPath, [
              FakeAnswer(200, {
                'order': orderJson(
                  status: 'cancelled',
                  version: 2,
                  cancellation: {
                    'at': '2026-11-07T12:02:00.000Z',
                    'reason': 'other',
                    'text': 'نعتذر، لم نتمكن من إكمال طلبك',
                    'byCustomer': true,
                  },
                ),
              }),
            ]);
          },
        );
        await openCancel(tester);
        final confirm = find.byKey(const Key('cancel-confirm'));
        expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
        await tester.tap(find.byKey(const Key('cancel-reason-other')));
        await tester.pumpAndSettle();
        // «سبب آخر» takes an optional text.
        await tester.enterText(find.byKey(const Key('cancel-note')), 'تأخرت');
        await tester.tap(confirm);
        await tester.pumpAndSettle();

        final sent = app.server.to(cancelPath).single;
        expect(sent.data, {'reason': 'other', 'note': 'تأخرت'});
        expect(sent.headers['Idempotency-Key'], isNotEmpty);
        expect(_status(tester), 'ألغيت طلبك');
        expect(find.byKey(const Key('order-help')), findsNothing);
        await app.done(tester);
      },
    );

    testWidgets(
      '«إلغاء الطلب» is on the screen while placed, and a failed read of the reasons offers a retry',
      (tester) async {
        final app = await open(
          tester,
          [
            FakeAnswer(200, {'order': orderJson()}),
          ],
          before: (app) => app.server.on('/v1/customer/content', [
            const FakeAnswer(500, {'statusCode': 500}),
          ]),
        );
        await tester.tap(find.byKey(const Key('order-cancel')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('cancel-reasons-retry')), findsOneWidget);
        reasons(app);
        await tester.tap(find.byKey(const Key('cancel-reasons-retry')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('cancel-reason-changed_mind')),
          findsOneWidget,
        );
        await app.done(tester);
      },
    );

    testWidgets('the race with acceptance shows its message', (tester) async {
      final accepted = orderJson(status: 'accepted', version: 2);
      final app = await open(
        tester,
        [
          FakeAnswer(200, {'order': orderJson()}),
          FakeAnswer(200, {'order': accepted}),
        ],
        before: (app) {
          reasons(app);
          app.server.on(cancelPath, [
            FakeAnswer(409, {
              'statusCode': 409,
              'error': 'order_state_changed',
              'order': accepted,
            }),
          ]);
        },
      );
      await openCancel(tester);
      await tester.tap(find.byKey(const Key('cancel-reason-changed_mind')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cancel-confirm')));
      await tester.pumpAndSettle();
      expect(
        find.text('قبل المطعم طلبك قبل لحظات. لإلغائه تواصل مع الدعم.'),
        findsOneWidget,
      );
      expect(_status(tester), startsWith('المطعم يحضّر طلبك'));
      await app.done(tester);
    });

    testWidgets(
      'after acceptance «مساعدة» explains and warns, and opens support with the order',
      (tester) async {
        final app = await open(tester, [
          FakeAnswer(200, {'order': orderJson(status: 'accepted', version: 2)}),
        ], before: reasons);
        expect(find.byKey(const Key('order-cancel')), findsNothing);
        await tester.tap(find.byKey(const Key('order-help')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('help-cancel')), findsNothing);
        expect(find.text('لإلغاء الطلب تواصل مع الدعم'), findsOneWidget);
        expect(
          find.text(
            'الإلغاء بعد قبول المطعم يُحتسب عليك، وتكراره قد يوقف حسابك مؤقتاً.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('help-call')));
        await tester.tap(find.byKey(const Key('help-whatsapp')));
        expect(app.launched.first.toString(), 'tel:+963944000000');
        expect(
          app.launched.last.toString(),
          Uri.https('wa.me', '/963944000001', {
            'text': 'بخصوص الطلب #10423',
          }).toString(),
        );
        await app.done(tester);
      },
    );
  });

  testWidgets('home shows the active order and opens it (CU §6)', (
    tester,
  ) async {
    final app = TestApp(signedIn: true);
    app.server.on('/v1/customer/orders/active', [
      FakeAnswer(200, {
        'orders': [orderJson(status: 'accepted', version: 2)],
      }),
    ]);
    app.server.on('/v1/customer/orders/$_orderId', [
      FakeAnswer(200, {'order': orderJson(status: 'accepted', version: 2)}),
    ]);
    await app.pump(tester);
    expect(find.text('طلبك من مطعم الشام'), findsOneWidget);
    expect(find.text('المطعم يحضّر طلبك'), findsOneWidget);
    // Without a place the home asks for one: the order is the bar.
    await tester.tap(find.byKey(const Key('active-order')));
    await tester.pumpAndSettle();
    expect(_status(tester), startsWith('المطعم يحضّر طلبك'));
    await app.done(tester);
  });

  testWidgets(
    'maintenance blocks every screen but the active order (CU §4.7)',
    (tester) async {
      final app = TestApp(signedIn: true);
      app.platform(maintenance: true, maintenanceMessage: 'صيانة حتى العاشرة');
      app.server.on('/v1/customer/orders/active', [
        FakeAnswer(200, {
          'orders': [orderJson(status: 'accepted', version: 2)],
        }),
      ]);
      app.server.on('/v1/customer/orders/$_orderId', [
        FakeAnswer(200, {'order': orderJson(status: 'accepted', version: 2)}),
      ]);
      await app.pump(tester);
      expect(find.text('التطبيق في صيانة'), findsOneWidget);
      expect(find.text('صيانة حتى العاشرة'), findsOneWidget);
      app.container.read(routerProvider).go('/cart');
      await tester.pumpAndSettle();
      expect(find.text('التطبيق في صيانة'), findsOneWidget);

      await tester.tap(find.byKey(const Key('active-order')));
      await tester.pumpAndSettle();
      expect(_status(tester), startsWith('المطعم يحضّر طلبك'));
      await app.done(tester);
    },
  );

  // CU §11.6, §4.7: the delay notice while the stop is on, read at the
  // order's address and again on the stop's broadcast on its channel.
  testWidgets('an emergency stop shows its delay notice until it ends', (
    tester,
  ) async {
    final app = TestApp(signedIn: true);
    app.emergencyStop(active: true, delayNotice: 'قد يتأخر طلبك بسبب عطل');
    app.server.on('/v1/customer/orders/$_orderId', [
      FakeAnswer(200, {'order': orderJson()}),
    ]);
    app.server.on('/v1/customer/orders/active', [
      const FakeAnswer(200, {'orders': <Object>[]}),
    ]);
    await app.pump(tester);
    app.container.read(routerProvider).go('/orders/$_orderId');
    await tester.pumpAndSettle();
    expect(find.text('قد يتأخر طلبك بسبب عطل'), findsOneWidget);
    expect(
      app.server.to('/v1/customer/emergency-stop').last.uri.queryParameters,
      {'latitude': '36.5862', 'longitude': '37.0463'},
    );

    app.emergencyStop();
    app.transport.send(
      'order:$_orderId',
      const RealtimePublication({
        'type': 'platform.emergency_stop',
        'active': false,
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('قد يتأخر طلبك بسبب عطل'), findsNothing);
    await app.done(tester);
  });

  testWidgets(
    "an edit by FOX DROP shows the new total, «أُضيف», the quantity change "
    'and «حُذف» (CU §11.6)',
    (tester) async {
      final app = await open(tester, [
        FakeAnswer(200, {
          'order': orderJson(
            status: 'accepted',
            version: 3,
            promisedAt: '2026-11-07T12:45:00.000Z',
            lines: [
              {
                'position': 0,
                'itemId': shawarmaId,
                'name': 'شاورما دجاج',
                'quantity': 3,
                'note': null,
                'options': <Object>[],
                'unitPrice': '6500',
                'lineTotal': '19500',
                'added': false,
                'quantityBefore': 2,
              },
              {
                'position': 1,
                'itemId': shawarmaId,
                'name': 'بطاطا',
                'quantity': 1,
                'note': null,
                'options': <Object>[],
                'unitPrice': '3000',
                'lineTotal': '3000',
                'added': true,
                'quantityBefore': null,
              },
            ],
            removedLines: [
              {'name': 'كولا', 'quantity': 1, 'options': <Object>[]},
            ],
          ),
        }),
      ]);
      expect(
        find.text('عدّلت FOX DROP طلبك. المجموع الجديد: 140 ₺'),
        findsOneWidget,
      );
      expect(find.textContaining('شاورما دجاج: 2 ← 3'), findsOneWidget);
      expect(find.text('أُضيف'), findsOneWidget);
      expect(find.text('1 × كولا'), findsOneWidget);
      expect(find.text('حُذف'), findsOneWidget);
      await app.done(tester);
    },
  );

  testWidgets('the door ping rings full screen for 30 seconds, «أنا قادم» '
      'answers it and «اتصال بالكابتن» dials the captain (CU §11.7)', (
    tester,
  ) async {
    final pingAt = DateTime.now().toUtc().toIso8601String();
    Map<String, Object?> atDoor({
      Map<String, Object?>? doorPing,
      int version = 6,
      String? recipient,
    }) => orderJson(
      status: 'arrived',
      version: version,
      captain: {..._captain, 'canCall': true},
      doorPing: doorPing,
      recipient: recipient,
    );
    final ringing = atDoor(
      doorPing: {'at': pingAt, 'answer': null, 'answeredAt': null},
    );
    final answered = atDoor(
      version: 7,
      doorPing: {'at': pingAt, 'answer': 'coming', 'answeredAt': pingAt},
    );
    final app = await open(
      tester,
      [
        FakeAnswer(200, {'order': ringing}),
        FakeAnswer(200, {'order': answered}),
      ],
      before: (app) =>
          app.server.on('/v1/customer/orders/$_orderId/answer-ping', [
            FakeAnswer(200, {'order': answered}),
          ]),
    );
    expect(find.byKey(const Key('door-ring')), findsOneWidget);
    expect(find.text('الكابتن عند الباب ويحاول الوصول إليك'), findsOneWidget);
    expect(app.doorRinger.ringing, isTrue);
    await tester.tap(find.text('أنا قادم'));
    await tester.pumpAndSettle();
    expect(
      app.server.to('/v1/customer/orders/$_orderId/answer-ping'),
      hasLength(1),
    );
    expect(find.byKey(const Key('door-ring')), findsNothing);
    expect(app.doorRinger.ringing, isFalse);
    await app.done(tester);
  });

  test('the ring lasts 30 seconds from the ping, at the door, unanswered '
      '(CU §11.7)', () {
    final at = DateTime.utc(2026, 11, 11, 12);
    CustomerOrder order(String status, {String? answer}) => CoreApi()
        .serializers
        .deserializeWith(CustomerOrderDtoOutput.serializer, {
          'order': orderJson(
            status: status,
            doorPing: {
              'at': at.toIso8601String(),
              'answer': answer,
              'answeredAt': answer == null ? null : at.toIso8601String(),
            },
          ),
        })!
        .order;
    final ringing = order('arrived');
    expect(ringingPing(ringing, at.add(const Duration(seconds: 29)), {}), at);
    expect(
      ringingPing(ringing, at.add(const Duration(seconds: 30)), {}),
      isNull,
    );
    expect(ringingPing(ringing, at, {at}), isNull);
    expect(ringingPing(order('arrived', answer: 'coming'), at, {}), isNull);
    expect(ringingPing(order('delivered'), at, {}), isNull);
  });

  testWidgets('the ring for someone else answers «سأتصل بالمستلم» and calls '
      'the captain (CU §11.7, Q5)', (tester) async {
    final pingAt = DateTime.now().toUtc().toIso8601String();
    final ringing = orderJson(
      status: 'arrived',
      version: 6,
      captain: {..._captain, 'canCall': true},
      doorPing: {'at': pingAt, 'answer': null, 'answeredAt': null},
      recipient: 'سارة',
    );
    final app = await open(
      tester,
      [
        FakeAnswer(200, {'order': ringing}),
      ],
      before: (app) => app.server.on(_callPath, [
        const FakeAnswer(200, {'phone': '+963944333333'}),
      ]),
    );
    expect(
      find.text('الكابتن عند الباب ويحاول الوصول إلى سارة'),
      findsOneWidget,
    );
    expect(find.text('سأتصل بالمستلم'), findsOneWidget);
    await tester.tap(find.text('اتصال بالكابتن'));
    await tester.pumpAndSettle();
    expect(app.launched, [Uri(scheme: 'tel', path: '+963944333333')]);
    expect(find.byKey(const Key('door-ring')), findsNothing);
    await app.done(tester);
  });

  group('«اتصال بالكابتن» and the late apology (CU §11.3, §11.6)', () {
    const route = '/v1/customer/orders/$_orderId/route';
    const callKey = Key('order-call-captain');
    Map<String, Object?> onTheWay({bool canCall = true, String? apology}) =>
        orderJson(
          status: 'picked_up',
          version: 6,
          captain: {..._captain, 'canCall': canCall},
          lateApologyAt: apology,
        );

    testWidgets('the button shows only with canCall, and a tap reveals the '
        'number and dials it', (tester) async {
      final app = await open(
        tester,
        [
          FakeAnswer(200, {'order': onTheWay(canCall: false)}),
          FakeAnswer(200, {'order': onTheWay()}),
        ],
        before: (app) => app.server.on(_callPath, [
          const FakeAnswer(200, {'phone': '+963944333333'}),
        ]),
      );
      expect(find.byKey(const Key('captain-card')), findsOneWidget);
      expect(find.byKey(callKey), findsNothing);

      app.transport.send(
        'order:$_orderId',
        const RealtimePublication({'orderId': _orderId, 'version': 7}),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(callKey), findsOneWidget);
      expect(app.server.to(_callPath), isEmpty);
      await tester.tap(find.byKey(callKey));
      await tester.pumpAndSettle();
      expect(app.server.to(_callPath), hasLength(1));
      expect(app.launched, [Uri(scheme: 'tel', path: '+963944333333')]);
      await app.done(tester);
    });

    testWidgets('a refusal dials nothing and says so', (tester) async {
      final app = await open(
        tester,
        [
          FakeAnswer(200, {'order': onTheWay()}),
          FakeAnswer(200, {'order': onTheWay()}),
        ],
        before: (app) => app.server.on(_callPath, [
          const FakeAnswer(409, {'code': 'order_state_changed'}),
        ]),
      );
      final reads = app.server.to('/v1/customer/orders/$_orderId').length;
      await tester.tap(find.byKey(callKey));
      await tester.pumpAndSettle();
      expect(app.server.to(_callPath), hasLength(1));
      expect(app.launched, isEmpty);
      expect(find.byType(SnackBar), findsOneWidget);
      // The refusal means the order moved on: it is read again.
      expect(
        app.server.to('/v1/customer/orders/$_orderId'),
        hasLength(reads + 1),
      );
      await app.done(tester);
    });

    testWidgets('the call button and the map leave when the order ends '
        '(CU-17)', (tester) async {
      final app = await open(
        tester,
        [
          FakeAnswer(200, {'order': onTheWay()}),
          FakeAnswer(200, {
            'order': orderJson(
              status: 'delivered',
              version: 9,
              captain: {..._captain, 'canCall': true},
            ),
          }),
        ],
        follows: true,
        before: (app) => app.server
          ..on('/v1/customer/contact', [
            const FakeAnswer(200, {'phone': '+963944000000'}),
          ])
          ..on(route, [
            const FakeAnswer(200, {
              'captain': {
                'latitude': 36.587,
                'longitude': 37.046,
                'recordedAt': '2026-11-07T12:30:00.000Z',
              },
              'destination': {'latitude': 36.59, 'longitude': 37.046},
              'restaurant': {'latitude': 36.5862, 'longitude': 37.0463},
              'route': {
                'metres': 400,
                'seconds': 80,
                'method': 'straight_x1.3',
                'line': null,
              },
            }),
          ]),
      );
      expect(find.byKey(callKey), findsOneWidget);
      expect(find.byKey(const Key('captain-map')), findsOneWidget);

      app.transport.send(
        'order:$_orderId',
        const RealtimePublication({'orderId': _orderId, 'version': 9}),
      );
      await tester.pumpAndSettle();
      expect(_status(tester), startsWith('تم التسليم'));
      expect(find.byKey(callKey), findsNothing);
      expect(find.byKey(const Key('captain-map')), findsNothing);
      // The ended order reads the support contact.
      await tester.pump(const Duration(seconds: 1));
      await app.done(tester);
    });

    testWidgets('the apology shows past lateApologyAt, also when the time '
        'passes with the screen open, and not once the order ended', (
      tester,
    ) async {
      const banner = Key('late-apology-banner');
      final soon = DateTime.now().add(const Duration(seconds: 5));
      final app = await open(
        tester,
        [
          FakeAnswer(200, {'order': onTheWay(apology: soon.toIso8601String())}),
          FakeAnswer(200, {
            'order': orderJson(
              status: 'delivered',
              version: 9,
              lateApologyAt: soon.toIso8601String(),
            ),
          }),
        ],
        before: (app) => app.server.on('/v1/customer/contact', [
          const FakeAnswer(200, {'phone': '+963944000000'}),
        ]),
      );
      expect(find.byKey(banner), findsNothing);
      // The server's clock runs ahead: the timer fires and the banner shows.
      app.container.read(serverClockProvider).offset = const Duration(
        minutes: 1,
      );
      await tester.pump(const Duration(seconds: 6));
      expect(find.byKey(banner), findsOneWidget);
      expect(find.text('نعتذر، طلبك متأخر قليلاً. نتابعه الآن.'), findsOne);

      app.transport.send(
        'order:$_orderId',
        const RealtimePublication({'orderId': _orderId, 'version': 9}),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(banner), findsNothing);
      // The ended order reads the support contact.
      await tester.pump(const Duration(seconds: 1));
      await app.done(tester);
    });
  });

  // CU §12.3 (slice 2.28b): the detail of a past order and «اطلب مرة أخرى».
  group('the order detail (CU §12.3)', () {
    final delivered = orderJson(
      status: 'delivered',
      version: 9,
      orderAgain: true,
      captain: _captain,
      rounding: '-500',
      total: '13500',
      payIn: 'USD',
      delivery: {
        'at': '2026-11-07T12:40:00.000Z',
        'received': [
          {'amount': '20000', 'currency': 'TRY'},
        ],
        'change': [
          {'amount': '6500', 'currency': 'TRY'},
        ],
      },
      timeline: [
        {'step': 'placed', 'at': '2026-11-07T12:00:00.000Z'},
        {'step': 'accepted', 'at': '2026-11-07T12:02:00.000Z'},
        {'step': 'picked_up', 'at': '2026-11-07T12:25:00.000Z'},
        {'step': 'delivered', 'at': '2026-11-07T12:40:00.000Z'},
      ],
      lines: [
        {
          'position': 0,
          'itemId': shawarmaId,
          'name': 'شاورما دجاج',
          'quantity': 2,
          'note': 'بدون بصل',
          'options': [
            {'id': largeId, 'name': 'كبير', 'priceDelta': '1000'},
          ],
          'unitPrice': '6000',
          'lineTotal': '12000',
          'added': false,
          'quantityBefore': null,
        },
        {
          'position': 1,
          'itemId': fulId,
          'name': 'فول',
          'quantity': 1,
          'note': null,
          'options': <Object>[],
          'unitPrice': '1000',
          'lineTotal': '1000',
          'added': false,
          'quantityBefore': null,
        },
      ],
    );

    String trailing(WidgetTester tester, String key) =>
        ((tester.widget<ListTile>(find.byKey(Key(key))).trailing! as Text)
            .data)!;

    testWidgets(
      'shows the money lines, the record, the captain and the timeline',
      (tester) async {
        final app = await open(tester, [
          FakeAnswer(200, {'order': delivered}),
        ]);
        expect(trailing(tester, 'order-items-value'), '130 ₺');
        expect(trailing(tester, 'order-delivery-fee'), '10 ₺');
        expect(trailing(tester, 'order-rounding'), '-5 ₺');
        expect(trailing(tester, 'order-pay-in'), r'$');
        expect(find.text('استلم الكابتن: 200 ₺'), findsOneWidget);
        expect(find.text('أعاد لك: 65 ₺'), findsOneWidget);
        expect(find.text('الكابتن: سامر'), findsOneWidget);
        expect(find.text('مراحل الطلب'), findsOneWidget);
        for (final step in ['placed', 'accepted', 'pickedUp', 'delivered']) {
          expect(find.byKey(Key('timeline-$step')), findsOneWidget);
        }
        expect(find.text('استلم الكابتن الطلب'), findsOneWidget);
        expect(find.byKey(const Key('timeline-arrived')), findsNothing);
        await app.done(tester);
      },
    );

    testWidgets('«اطلب مرة أخرى» rebuilds the cart at current prices', (
      tester,
    ) async {
      final app = await open(
        tester,
        [
          FakeAnswer(200, {'order': delivered}),
        ],
        before: (app) => app.server.on('/v1/customer/restaurants/$shamId', [
          FakeAnswer(200, shamPage()),
        ]),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('order-again')),
        200,
      );
      await tester.tap(find.byKey(const Key('order-again')));
      await tester.pumpAndSettle();
      // Read at the order's pin.
      expect(
        app.server
            .to('/v1/customer/restaurants/$shamId')
            .single
            .uri
            .queryParameters,
        {'latitude': '36.5862', 'longitude': '37.0463'},
      );
      final cart = app.container.read(cartProvider).value!.cart!;
      expect(cart.restaurantId, shamId);
      expect(cart.code, isNull);
      final shawarma = cart.lines.single;
      expect(shawarma.optionIds, [largeId]);
      expect(shawarma.quantity, 2);
      expect(shawarma.note, 'بدون بصل');
      // 5000 + 1000 large, from today's menu, not the order's 6000 each.
      expect(shawarma.unitPrice, '6000');
      expect(find.text('لم نضف: فول لأنها غير متوفرة'), findsOneWidget);
      expect(app.container.read(routerProvider).state.uri.path, '/cart');
      await app.done(tester);
    });

    testWidgets('says so when customers no longer see the restaurant', (
      tester,
    ) async {
      final app = await open(
        tester,
        [
          FakeAnswer(200, {'order': delivered}),
        ],
        before: (app) => app.server.on('/v1/customer/restaurants/$shamId', [
          const FakeAnswer(404, {'statusCode': 404}),
        ]),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('order-again')),
        200,
      );
      await tester.tap(find.byKey(const Key('order-again')));
      await tester.pumpAndSettle();
      expect(find.text('المطعم غير متاح حالياً'), findsOneWidget);
      expect(app.container.read(cartProvider).value?.cart, isNull);
      await app.done(tester);
    });

    testWidgets('offers no «اطلب مرة أخرى» when the server says so', (
      tester,
    ) async {
      final app = await open(tester, [
        FakeAnswer(200, {
          'order': orderJson(
            status: 'delivered',
            version: 9,
            total: '0',
            redeliveryOf: {
              'orderId': '00000000-0000-4000-8000-0000000000e9',
              'number': '10400',
            },
          ),
        }),
      ]);
      expect(find.byKey(const Key('order-again')), findsNothing);
      await app.done(tester);
    });
  });

  testWidgets('a restaurant that accepts leaves the customer where they read, '
      'and the head says its step', (tester) async {
    final [Map<String, Object?> line] = orderJson()['lines']! as List;
    final lines = [
      for (var at = 0; at < 12; at++) {...line, 'position': at},
    ];
    final app = TestApp(signedIn: true);
    app.server
      ..on('/v1/customer/orders/$runningId', [
        FakeAnswer(200, {'order': orderJson(lines: lines)}),
        FakeAnswer(200, {
          'order': orderJson(status: 'accepted', version: 2, lines: lines),
        }),
      ])
      ..on('/v1/customer/orders/active', [
        const FakeAnswer(200, {'orders': <Object>[]}),
      ]);
    await app.pump(tester, size: homePhone);
    app.container.read(routerProvider).go('/orders/$runningId');
    Future<void> rest() async {
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await rest();
    expect(
      find.bySemanticsLabel(RegExp('المرحلة 1 من 5.*تأكيد المطعم')),
      findsOneWidget,
    );
    final address = find.byKey(const Key('order-address'));
    await tester.scrollUntilVisible(
      address,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await rest();
    expect(address.hitTestable(), findsOneWidget);
    app.transport
      ..send('order:$runningId', const RealtimeUp(recovered: true))
      ..send(
        'order:$runningId',
        const RealtimePublication({'orderId': runningId, 'version': 2}),
      );
    await rest();
    expect(find.byKey(const Key('order-sent')), findsNothing);
    expect(address.hitTestable(), findsOneWidget);
    final list = tester.widget<Scrollable>(find.byType(Scrollable).first);
    expect(list.controller!.offset, greaterThan(0));
    await app.done(tester);
  });
}
