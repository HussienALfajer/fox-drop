// «كم سيكون معك؟» (CU §10.5): the round sums over what is due, what is kept of
// the choice as the total changes, and what is sent of it.
import 'dart:math';

import 'package:core_api/core_api.dart';
import 'package:customer/src/checkout/pay_with.dart';
import 'package:customer/src/checkout/quote.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

BigInt _of(int minor) => BigInt.from(minor);

List<int> _sums(int due, String currency) => [
  for (final sum in sumsOver(_of(due), currency)) sum.toInt(),
];

List<PayRow> _rows({
  int unitPrice = 22500,
  Map<String, int> equivalents = const {'USD': 450, 'SYP': 5600000},
}) => payRows(
  standardSerializers.deserializeWith(
    Quote.serializer,
    quoteFor([cartLine(unitPrice: unitPrice)], equivalents: equivalents),
  )!,
);

void main() {
  group('the round sums', () {
    for (final (due, currency, sums) in [
      (24500, 'TRY', [25000, 30000, 40000]),
      // Exactly on a round sum: that one is the exact amount.
      (25000, 'TRY', [30000, 40000]),
      (20000, 'TRY', <int>[]),
      (26500, 'TRY', [30000, 40000]),
      // Over the largest note.
      (123500, 'TRY', [125000, 130000, 140000]),
      (450, 'USD', [500, 1000, 2000, 5000]),
      (500, 'USD', [1000, 2000, 5000, 10000]),
      (12050, 'USD', [12500, 13000, 14000, 15000]),
      // The new pound's notes (owner, 2026-12-30).
      (63000, 'SYP', [65000, 70000, 80000, 100000]),
      (1, 'TRY', [5000, 10000, 20000]),
      (0, 'TRY', <int>[]),
      // A currency the app has no notes for has the exact amount alone.
      (24500, 'EUR', <int>[]),
    ]) {
      test('$due $currency', () {
        expect(_sums(due, currency), sums);
      });
    }

    test('of any total: above it, in order, none twice, at most four', () {
      final random = Random(7);
      for (var at = 0; at < 3000; at++) {
        for (final MapEntry(key: currency, value: notes) in payNotes.entries) {
          final due = random.nextInt(5000000) + 1;
          final sums = _sums(due, currency);
          // Empty only where each of its notes makes the exact amount.
          expect(sums.isEmpty, notes.every((note) => due % note == 0));
          expect(sums.length, lessThanOrEqualTo(4));
          expect(sums, [...sums.toSet()]..sort());
          for (final sum in sums) {
            expect(sum, greaterThan(due));
            expect(
              notes.any((note) => sum % note == 0 && sum - due < note),
              isTrue,
              reason: '$sum over $due $currency',
            );
          }
        }
      }
    });
  });

  group('the rows', () {
    test('are the total, then the equivalents as the server gave them', () {
      expect(
        [for (final row in _rows()) (row.currency, row.due.toInt())],
        [('TRY', 24500), ('USD', 450), ('SYP', 5600000)],
      );
    });

    test('the one asked about is the chosen one, or the only one', () {
      expect(payRow(_rows(), 'USD')?.currency, 'USD');
      expect(payRow(_rows(), null), isNull);
      // Remembered from another day, and not taken any more.
      expect(payRow(_rows(), 'EUR'), isNull);
      expect(payRow(_rows(equivalents: {}), null)?.currency, 'TRY');
      expect(payRow(_rows(equivalents: {}), 'USD')?.currency, 'TRY');
    });
  });

  group('the amount', () {
    PayRow due(int minor, [String currency = 'TRY']) =>
        (currency: currency, due: _of(minor));
    final kept = PayHave('TRY', _of(30000));
    const exact = PayHave('TRY');

    test('stays while it is over the total and one of its sums', () {
      expect(stillHave(kept, due(26500)), kept);
      expect(stillHave(kept, due(24500)), kept);
    });

    test('is let go when the total reaches it or passes it', () {
      expect(stillHave(kept, due(30000)), isNull);
      expect(stillHave(kept, due(31000)), isNull);
    });

    test('is let go when a code lowers the total far under it', () {
      // 300 is no round sum over 90 with these notes.
      expect(stillHave(kept, due(9000)), isNull);
    });

    test('is let go with its currency', () {
      expect(stillHave(kept, due(450, 'USD')), isNull);
      expect(stillHave(exact, due(450, 'USD')), isNull);
      expect(stillHave(kept, null), isNull);
    });

    test('that is exact follows the total, until nothing is due', () {
      expect(stillHave(exact, due(26500)), exact);
      expect(stillHave(exact, due(90000)), exact);
      expect(stillHave(exact, due(0)), isNull);
    });
  });

  group('what is sent', () {
    final rows = _rows();
    test('the currency with its amount', () {
      expect(paySent(rows, 'USD', PayHave('USD', _of(1000))), (
        payIn: 'USD',
        payWith: '1000',
      ));
    });

    test('the exact amount is what is due', () {
      expect(paySent(rows, 'USD', const PayHave('USD')), (
        payIn: 'USD',
        payWith: '450',
      ));
    });

    test('the currency alone, and «لم أحدد»', () {
      expect(paySent(rows, 'USD', null), (payIn: 'USD', payWith: null));
      expect(paySent(rows, null, null), (payIn: null, payWith: null));
      expect(paySent(rows, 'EUR', null), (payIn: null, payWith: null));
    });

    test('with one currency the amount brings it', () {
      final one = _rows(equivalents: {});
      expect(paySent(one, null, PayHave('TRY', _of(25000))), (
        payIn: 'TRY',
        payWith: '25000',
      ));
      expect(paySent(one, null, null), (payIn: null, payWith: null));
    });

    test('an amount that no longer holds is not sent', () {
      expect(paySent(rows, 'TRY', PayHave('TRY', _of(20000))), (
        payIn: 'TRY',
        payWith: null,
      ));
    });
  });
}
