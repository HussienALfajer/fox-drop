import 'package:core_api/core_api.dart';
import 'package:customer/src/browsing/browsing.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/fox/fox_head.dart';
import 'package:customer/src/restaurant/goal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

RestaurantPage _page({
  Map<String, Object?>? minimum,
  Map<String, Object?>? free,
  bool freeAlready = false,
}) => standardSerializers.deserializeWith(
  RestaurantPage.serializer,
  shamPage(
    more: {
      'minimumOrder': minimum,
      'freeDeliveryFrom': free,
      'deliveryFee': {'fee': try_(freeAlready ? 0 : 2000), 'free': freeAlready},
    },
  ),
)!;

/// A cart worth [value], in minor units.
Cart _cart(
  int value, {
  String restaurantId = shamId,
  String currency = 'TRY',
  List<CartLine> and = const [],
}) => Cart(
  restaurantId: restaurantId,
  restaurantName: 'مطعم',
  lines: [
    _line(value, currency: currency),
    ...and,
  ],
  changedAt: DateTime.utc(2026, 12, 29),
);

CartLine _line(int value, {int quantity = 1, String currency = 'TRY'}) =>
    CartLine(
      itemId: shawarmaId,
      name: 'شاورما',
      optionIds: const [],
      optionNames: const [],
      quantity: quantity,
      note: null,
      unitPrice: '$value',
      currency: currency,
    );

// CU §10.2 on the restaurant's page (U41): what is left to the minimum, then to
// the free delivery.
void main() {
  final both = _page(minimum: try_(15000), free: try_(40000));

  test('to the minimum: one below, at it, one over', () {
    final below = goalOf(_cart(14999), both)!;
    expect(below.kind, GoalKind.minimum);
    expect(below.left, '1');
    expect(below.currency, 'TRY');
    expect(below.share, closeTo(14999 / 15000, 1e-9));
    for (final value in [15000, 15001]) {
      final next = goalOf(_cart(value), both)!;
      expect(next.kind, GoalKind.free);
      expect(next.left, '${40000 - value}');
    }
  });

  test('to the free delivery: one below, at it, one over', () {
    expect(goalOf(_cart(39999), both)!.kind, GoalKind.free);
    expect(goalOf(_cart(39999), both)!.left, '1');
    for (final value in [40000, 40001]) {
      final done = goalOf(_cart(value), both)!;
      expect(done.kind, GoalKind.reached);
      expect(done.share, 1);
    }
  });

  test('every line counts, as many times as it holds', () {
    final goal = goalOf(_cart(5000, and: [_line(2000, quantity: 3)]), both)!;
    expect(goal.kind, GoalKind.minimum);
    expect(goal.left, '4000');
  });

  test('a threshold under the minimum waits for the minimum', () {
    final page = _page(minimum: try_(15000), free: try_(10000));
    expect(goalOf(_cart(12000), page)!.kind, GoalKind.minimum);
    expect(goalOf(_cart(15000), page)!.kind, GoalKind.reached);
  });

  test('without a threshold nothing follows the minimum', () {
    final page = _page(minimum: try_(15000));
    expect(goalOf(_cart(14999), page)!.kind, GoalKind.minimum);
    expect(goalOf(_cart(15000), page), isNull);
  });

  test('without a minimum it is the free delivery at once', () {
    final page = _page(free: try_(40000));
    expect(goalOf(_cart(100), page)!.kind, GoalKind.free);
    expect(goalOf(_cart(100), _page()), isNull);
  });

  test('a delivery that is free already asks for nothing more', () {
    final page = _page(
      minimum: try_(15000),
      free: try_(40000),
      freeAlready: true,
    );
    expect(goalOf(_cart(100), page)!.kind, GoalKind.minimum);
    expect(goalOf(_cart(15000), page), isNull);
    expect(goalOf(_cart(50000), page), isNull);
  });

  test('another restaurant\'s cart has none', () {
    expect(goalOf(_cart(100, restaurantId: nourId), both), isNull);
  });

  test('amounts in two currencies are never compared', () {
    expect(goalOf(_cart(100, currency: 'USD'), both), isNull);
    expect(
      goalOf(_cart(100, and: [_line(100, currency: 'USD')]), both),
      isNull,
    );
    final mixed = _page(
      minimum: {'amount': '1500', 'currency': 'USD'},
      free: try_(40000),
    );
    // The minimum is not known to be reached.
    expect(goalOf(_cart(20000), mixed), isNull);
    final other = _page(
      minimum: try_(15000),
      free: {'amount': '4000', 'currency': 'USD'},
    );
    expect(goalOf(_cart(100), other)!.kind, GoalKind.minimum);
    expect(goalOf(_cart(15000), other), isNull);
  });

  test('amounts past what a double holds are exact', () {
    final page = _page(minimum: try_(9007199254740993));
    expect(goalOf(_cart(9007199254740992), page)!.left, '1');
  });

  test('each face at its share', () {
    FoxFace face(int value) => goalOf(_cart(value), both)!.face;
    expect(face(1), FoxFace.smile);
    expect(face(14999), FoxFace.smile);
    expect(face(15000), FoxFace.happy);
    // 75% itself, and one past it.
    expect(face(30000), FoxFace.happy);
    expect(face(30001), FoxFace.wink);
    expect(face(39999), FoxFace.wink);
    expect(face(40000), FoxFace.celebrate);
  });
}
