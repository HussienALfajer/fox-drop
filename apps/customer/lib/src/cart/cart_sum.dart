import '../browsing/browsing.dart';
import '../checkout/quote.dart';
import 'cart.dart';

/// Why a line waits for the customer, the strongest first (CU §10.1).
enum TroubleKind {
  /// The item cannot be ordered.
  gone,

  /// One of its choices cannot.
  option,

  /// Its choices no longer fit the item's rules.
  choices,

  /// It costs something else than the customer saw.
  price,
}

class LineTrouble {
  const LineTrouble(this.kind, {this.option, this.price});

  final TroubleKind kind;

  /// The name of the first choice that is gone, when the line has it.
  final String? option;

  /// The new unit price, in minor units.
  final String? price;

  /// Whether the line has no price until it is decided on.
  bool get waits => kind != TroubleKind.price;
}

/// What the last answer found wrong with the lines that are still in [cart],
/// by their [CartLine.key], the strongest for each. One whose new price was
/// agreed to has nothing wrong.
Map<String, LineTrouble> troublesOf(Cart cart, CartQuote? asked) {
  if (asked == null) return const {};
  final found = <String, LineTrouble>{};
  for (final problem in asked.quote.problems) {
    final index = problem.line;
    if (index == null || index >= asked.cart.lines.length) continue;
    final line = asked.cart.lines[index];
    final kind = switch (problem.code) {
      ProblemCode.itemNotFound ||
      ProblemCode.itemUnavailable => TroubleKind.gone,
      ProblemCode.optionNotFound ||
      ProblemCode.optionUnavailable => TroubleKind.option,
      ProblemCode.optionsInvalid => TroubleKind.choices,
      ProblemCode.priceChanged => TroubleKind.price,
      _ => null,
    };
    if (kind == null) continue;
    final before = found[line.key];
    if (before != null && before.kind.index <= kind.index) continue;
    found[line.key] = LineTrouble(
      kind,
      option: optionName(line, problem),
      price: index < asked.quote.lines.length
          ? asked.quote.lines[index].unitPrice
          : null,
    );
  }
  return {
    for (final line in cart.lines)
      if (found[line.key] case final trouble?
          when trouble.waits ||
              trouble.price != null && trouble.price != line.unitPrice)
        line.key: trouble,
  };
}

/// What the cart costs, in minor units of one currency (CU §10.1, §10.2): the
/// server's amounts while they are of this very cart, and the phone's own count
/// from its last answer until the next one. An amount that is not known is
/// null.
class CartSum {
  const CartSum({
    required this.pieces,
    required this.currency,
    this.value,
    this.fee,
    this.oldFee,
    this.rounding,
    this.total,
    this.minimum,
    this.maximum,
    this.freeFrom,
    this.waiting = false,
  });

  /// How many things [value] is for.
  final int pieces;
  final String currency;
  final BigInt? value;
  final BigInt? fee;

  /// What the delivery would cost, once the cart is worth a free one.
  final BigInt? oldFee;
  final BigInt? rounding;

  /// Before any code.
  final BigInt? total;

  /// The limits; null for none, and for one that cannot be told.
  final BigInt? minimum;
  final BigInt? maximum;

  /// Null also where the delivery costs nothing whatever is ordered.
  final BigInt? freeFrom;

  /// Whether lines that wait are left out of it.
  final bool waiting;

  /// The same while the delivery is not known.
  CartSum get itemsOnly => CartSum(
    pieces: pieces,
    currency: currency,
    value: value,
    minimum: minimum,
    maximum: maximum,
    freeFrom: freeFrom,
    waiting: waiting,
  );
}

/// Problems that leave the delivery, or the prices, without an amount (CU
/// Appendix C).
const unpricedCodes = {
  ProblemCode.deliveryUnpriced,
  ProblemCode.captainPayUnset,
  ProblemCode.minimumNotInBaseCurrency,
  ProblemCode.priceNotInBaseCurrency,
};

/// Whether [a] and [b] cost the same: the code and the time say nothing.
bool sameLines(Cart a, Cart b) =>
    a.restaurantId == b.restaurantId &&
    a.lines.length == b.lines.length &&
    a.lines.indexed.every((each) {
      final (at, line) = each;
      final other = b.lines[at];
      return line.key == other.key &&
          line.quantity == other.quantity &&
          line.unitPrice == other.unitPrice;
    });

CartSum sumOf(Cart cart, {CartQuote? asked, RestaurantPage? page}) {
  final troubles = troublesOf(cart, asked);
  final counted = [
    for (final line in cart.lines)
      if (!(troubles[line.key]?.waits ?? false)) line,
  ];
  final pieces = counted.fold(0, (sum, line) => sum + line.quantity);
  final waiting = counted.length < cart.lines.length;
  final currency = asked?.quote.currency ?? cart.lines.first.currency;
  BigInt? limit(String? amount, String? of) {
    if (amount == null || of != currency) return null;
    final value = BigInt.parse(amount);
    return value > BigInt.zero ? value : null;
  }

  // The server's price of a line, unless the customer has seen a newer one.
  final prices = {
    if (asked != null)
      for (final (at, line) in asked.cart.lines.indexed)
        if (at < asked.quote.lines.length)
          if (asked.quote.lines[at].unitPrice case final price?)
            line.key: (seen: line.unitPrice, now: price),
  };
  BigInt? value = BigInt.zero;
  for (final line in counted) {
    final known = prices[line.key];
    final unit = known != null && known.seen == line.unitPrice
        ? known.now
        : line.currency == currency
        ? line.unitPrice
        : null;
    value = unit == null || value == null
        ? null
        : value + BigInt.parse(unit) * BigInt.from(line.quantity);
  }

  if (asked == null) {
    final free = page?.deliveryFee?.free ?? false;
    return CartSum(
      pieces: pieces,
      currency: currency,
      value: value,
      minimum: limit(page?.minimumOrder?.amount, page?.minimumOrder?.currency),
      freeFrom: free
          ? null
          : limit(
              page?.freeDeliveryFrom?.amount,
              page?.freeDeliveryFrom?.currency,
            ),
      waiting: waiting,
    );
  }

  final quote = asked.quote;
  final money = quote.money;
  final same = sameLines(cart, asked.cart);
  if (same) value = BigInt.parse(money.itemsValue);
  final full = BigInt.parse(money.fullDeliveryFee);
  final always =
      full == BigInt.zero ||
      money.deliveryFree && !(quote.freeDelivery?.reached ?? false);
  final freeFrom = always
      ? null
      : limit(quote.freeDelivery?.threshold, currency);
  final priced = !quote.problems.any(
    (problem) =>
        unpricedCodes.contains(problem.code) ||
        problem.code == ProblemCode.ratesUnavailable,
  );
  final fee = !priced || value == null
      ? null
      : same
      ? BigInt.parse(money.deliveryFee)
      : always || freeFrom != null && value >= freeFrom
      ? BigInt.zero
      : full;
  final rounded = BigInt.parse(money.rounding);
  // Only the server knows how it rounds.
  final rounding = same || rounded == BigInt.zero ? rounded : null;
  return CartSum(
    pieces: pieces,
    currency: currency,
    value: value,
    fee: fee,
    oldFee: fee == BigInt.zero && !always ? full : null,
    rounding: fee == null ? null : rounding,
    total: fee == null || value == null || rounding == null
        ? null
        : value + fee + rounding,
    minimum: limit(quote.minimumOrder.amount, quote.minimumOrder.currency),
    maximum: limit(quote.maximumOrder?.amount, quote.maximumOrder?.currency),
    freeFrom: freeFrom,
    waiting: waiting,
  );
}
