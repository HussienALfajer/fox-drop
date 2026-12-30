import 'quote.dart';

/// The notes of each currency, in its minor units. The pound's are the new
/// pound's (owner, 2026-12-30). A currency that is not here has only the exact
/// amount.
const payNotes = {
  'TRY': [5000, 10000, 20000],
  'USD': [500, 1000, 2000, 5000, 10000],
  'SYP': [5000, 10000, 20000, 50000],
};

const _mostSums = 4;

/// The round sums over [due] that its notes make, the nearest first.
List<BigInt> sumsOver(BigInt due, String currency) {
  final sums = <BigInt>{};
  for (final minor in payNotes[currency] ?? const <int>[]) {
    final note = BigInt.from(minor);
    final over = (due + note - BigInt.one) ~/ note * note;
    if (over > due) sums.add(over);
  }
  return (sums.toList()..sort()).take(_mostSums).toList();
}

/// What is due in one of the currencies the order can be paid in.
typedef PayRow = ({String currency, BigInt due});

/// The total, then what the server counted it as in the others (CU §10.5).
List<PayRow> payRows(Quote quote) => [
  (currency: quote.currency, due: BigInt.parse(quote.money.total)),
  for (final each in quote.equivalents.nonNulls)
    (currency: each.currency, due: BigInt.parse(each.amount)),
];

/// The row of the [chosen] currency; with one row there is nothing to choose.
/// Null for «لم أحدد», and for a remembered currency that is not taken now.
PayRow? payRow(List<PayRow> rows, String? chosen) => rows.length == 1
    ? rows.single
    : rows.where((row) => row.currency == chosen).firstOrNull;

/// What the customer will have in their hand; a null [amount] is exactly what
/// is due.
class PayHave {
  const PayHave(this.currency, [this.amount]);

  final String currency;
  final BigInt? amount;
}

/// [have] while it still answers what is due in [row], or null.
PayHave? stillHave(PayHave? have, PayRow? row) {
  if (have == null || row == null || have.currency != row.currency) return null;
  if (row.due <= BigInt.zero) return null;
  final amount = have.amount;
  return amount == null || sumsOver(row.due, row.currency).contains(amount)
      ? have
      : null;
}

/// What the order says of the money, in the API's form. An amount brings its
/// currency, also when there is only one.
({String? payIn, String? payWith}) paySent(
  List<PayRow> rows,
  String? chosen,
  PayHave? have,
) {
  final row = payRow(rows, chosen);
  final still = stillHave(have, row);
  return (
    payIn: still != null || row != null && row.currency == chosen
        ? row!.currency
        : null,
    payWith: still == null ? null : '${still.amount ?? row!.due}',
  );
}
