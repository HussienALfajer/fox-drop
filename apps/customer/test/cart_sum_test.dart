// The cart's amounts (CU §10.1, §10.2): the server's while they are of this
// cart, and between a press and its answer the phone's, which must be the same.
import 'package:core_api/core_api.dart';
import 'package:customer/src/browsing/browsing.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/cart/cart_sum.dart';
import 'package:customer/src/checkout/quote.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

Cart _cart(List<CartLine> lines) => Cart(
  restaurantId: shamId,
  restaurantName: 'مطعم الشام',
  lines: lines,
  changedAt: DateTime(2026, 12, 29),
);

Quote _quote(Map<String, Object?> json) =>
    standardSerializers.deserializeWith(Quote.serializer, json)!;

CartQuote _asked(List<CartLine> lines, [Map<String, Object?>? answer]) =>
    CartQuote(_cart(lines), _quote(answer ?? quoteFor(lines)));

BigInt _of(int minor) => BigInt.from(minor);

final _kebab = cartLine(name: 'كباب', unitPrice: 18000);
final _ayran = cartLine(
  item: fulId,
  name: 'عيران',
  unitPrice: 2000,
  quantity: 2,
);
final _fattoush = cartLine(
  item: falafelId,
  name: 'فتوش',
  unitPrice: 5000,
  quantity: 3,
);

void main() {
  test('the answer of this cart is shown as it came', () {
    final lines = [_kebab, _ayran];
    final sum = sumOf(
      _cart(lines),
      asked: _asked(lines, quoteFor(lines, rounding: -300)),
    );
    expect(sum.pieces, 3);
    expect(sum.value, _of(22000));
    expect(sum.fee, _of(2000));
    expect(sum.oldFee, isNull);
    expect(sum.rounding, _of(-300));
    expect(sum.total, _of(23700));
    expect(sum.waiting, isFalse);
  });

  // The same lines as the server's own examples (quote.test.ts).
  test('the phone counts what the server would answer', () {
    final before = [_kebab, _ayran];
    for (final after in [
      [_kebab.copyWith(quantity: 2), _ayran],
      [_kebab],
      [_ayran],
      [_kebab.copyWith(quantity: 20), _ayran.copyWith(quantity: 20)],
      // Exactly the free delivery, one unit under it, and back.
      [_kebab.copyWith(quantity: 2), _ayran],
      [_ayran.copyWith(quantity: 19)],
    ]) {
      final counted = sumOf(_cart(after), asked: _asked(before));
      final served = sumOf(_cart(after), asked: _asked(after));
      expect(counted.pieces, served.pieces);
      expect(counted.value, served.value);
      expect(counted.fee, served.fee);
      expect(counted.oldFee, served.oldFee);
      expect(counted.total, served.total);
    }
  });

  test('past the free delivery and back', () {
    final low = [_kebab];
    final high = [_kebab.copyWith(quantity: 3)];
    final up = sumOf(_cart(high), asked: _asked(low));
    expect((up.fee, up.oldFee), (BigInt.zero, _of(2000)));
    expect(up.total, _of(54000));
    final down = sumOf(_cart(low), asked: _asked(high));
    expect((down.fee, down.oldFee), (_of(2000), null));
    expect(down.total, _of(20000));
  });

  test('delivery that costs nothing by itself has no old fee, and no aim', () {
    final lines = [_kebab];
    for (final asked in [
      _asked(lines, quoteFor(lines, fee: 0)),
      _asked([_ayran], quoteFor([_ayran], fee: 0)),
    ]) {
      final sum = sumOf(_cart(lines), asked: asked);
      expect((sum.fee, sum.oldFee), (BigInt.zero, null));
      expect(sum.freeFrom, isNull);
      expect(sum.total, _of(18000));
    }
  });

  test(
    'a line that cannot be ordered is in neither the value nor the count',
    () {
      final lines = [_kebab, _fattoush, _ayran];
      final asked = _asked(
        lines,
        quoteFor(
          lines,
          prices: {1: null},
          problems: [problem('item_unavailable', line: 1)],
        ),
      );
      final sum = sumOf(_cart(lines), asked: asked);
      expect((sum.pieces, sum.value, sum.waiting), (3, _of(22000), true));
      // Also once another line changes, and until the answer comes.
      final next = sumOf(
        _cart([_kebab, _fattoush, _ayran.copyWith(quantity: 1)]),
        asked: asked,
      );
      expect((next.pieces, next.value, next.waiting), (2, _of(20000), true));
      final without = sumOf(_cart([_kebab, _ayran]), asked: asked);
      expect((without.pieces, without.waiting), (3, false));
    },
  );

  test('a new price counts before it is accepted, and after', () {
    final lines = [_kebab, _ayran];
    final asked = _asked(
      lines,
      quoteFor(
        lines,
        prices: {0: 19000},
        problems: [problem('price_changed', line: 0)],
      ),
    );
    expect(sumOf(_cart(lines), asked: asked).value, _of(23000));
    final agreed = [_kebab.copyWith(unitPrice: '19000'), _ayran];
    expect(sumOf(_cart(agreed), asked: asked).value, _of(23000));
  });

  test('the total waits for the server when the last one was rounded', () {
    final lines = [_kebab];
    final asked = _asked(lines, quoteFor(lines, rounding: 200));
    final sum = sumOf(_cart([_kebab.copyWith(quantity: 2)]), asked: asked);
    expect(sum.value, _of(36000));
    expect(sum.fee, _of(2000));
    expect((sum.total, sum.rounding), (null, null));
  });

  test('without an answer: the items as the phone knows them, and the limits '
      'of the restaurant’s page', () {
    final page = standardSerializers.deserializeWith(
      RestaurantPage.serializer,
      shamPage(),
    )!;
    final lines = [_kebab, _ayran];
    final sum = sumOf(_cart(lines), page: page);
    expect((sum.pieces, sum.value), (3, _of(22000)));
    expect((sum.fee, sum.total), (null, null));
    expect((sum.minimum, sum.freeFrom), (_of(10000), _of(30000)));
    final alone = sumOf(_cart(lines));
    expect((alone.minimum, alone.freeFrom), (null, null));
  });

  test('two currencies are never added', () {
    final dollars = CartLine.fromJson({..._ayran.toJson(), 'currency': 'USD'});
    final sum = sumOf(_cart([_kebab, dollars]));
    expect((sum.value, sum.total), (null, null));
    // The server's own prices are in one.
    final lines = [_kebab, dollars];
    final served = sumOf(_cart(lines), asked: _asked(lines));
    expect(served.value, _of(22000));
    // A limit in another currency is no aim.
    final other = quoteFor([_kebab]);
    other['minimumOrder'] = {
      ...other['minimumOrder']! as Map<String, Object?>,
      'currency': 'USD',
    };
    expect(
      sumOf(_cart([_kebab]), asked: _asked([_kebab], other)).minimum,
      isNull,
    );
  });

  test('a delivery that cannot be priced is not shown as nothing', () {
    final lines = [_kebab];
    final sum = sumOf(
      _cart(lines),
      asked: _asked(
        lines,
        quoteFor(lines, fee: 0, problems: [problem('delivery_unpriced')]),
      ),
    );
    expect((sum.fee, sum.total), (null, null));
  });
}
