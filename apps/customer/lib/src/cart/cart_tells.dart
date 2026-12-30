import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:dio/dio.dart';

import '../browsing/browsing.dart';
import '../checkout/quote.dart';
import '../fox/fox_head.dart';
import '../home/parts.dart';
import 'cart.dart';
import 'cart_sum.dart';

/// What the cart's one button does.
enum CartAct { next, retry, place, browse, review, trim, add }

/// The ground of the fox's card: [goal] is a surface with a bar.
enum CartTone { goal, calm, warn, bad }

/// A stop on the way to the free delivery, at [at] of it.
typedef CartMark = ({double at, FoxGlyph glyph, bool reached});

typedef CartBar = ({double share, List<CartMark> marks});

/// What the fox says.
class CartCard {
  const CartCard({
    required this.face,
    required this.tone,
    required this.text,
    this.line,
    String? short,
    this.amount,
    this.bar,
    this.adds = false,
  }) : short = short ?? text;

  final FoxFace face;
  final CartTone tone;
  final String text;

  /// A smaller line under it.
  final String? line;

  /// [text] in fewer words, for a small phone with a large text.
  final String short;

  /// The amount in it, which is bold.
  final String? amount;
  final CartBar? bar;

  /// Whether it leads to the menu too.
  final bool adds;
}

class CartTells {
  const CartTells({
    required this.word,
    required this.act,
    this.card,
    this.blocked = false,
  });

  /// Null when there is nothing left to say.
  final CartCard? card;
  final String word;

  /// Null when the button is off.
  final CartAct? act;

  /// Whether the whole order is stopped, so that nothing can be added.
  final bool blocked;
}

/// Where the minimum order stands on the way to the free delivery.
const _minimumAt = 0.45;

/// What the cart says and what its button does: the first that holds, in the
/// order of the drawing of 2026-12-29 (CU §10.1, §10.2, Appendix C). The
/// account and a refused code are checkout's.
///
/// [stop] is the city's emergency stop while it is on, and [outside] whether
/// the chosen place is in no zone. Before the first answer the restaurant's own
/// [page] says whether it takes orders.
CartTells tellsOf(
  AppLocalizations l10n, {
  required Cart cart,
  required CartSum sum,
  required CartQuote? asked,
  required Object? error,
  required bool placed,
  required String? stop,
  required DateTime now,
  bool outside = false,
  RestaurantPage? page,
}) {
  final blocked = blockOf(
    l10n,
    cart: cart,
    quote: asked?.quote,
    stop: stop,
    now: now,
    outside: outside,
    page: error == null ? page : null,
  );
  if (blocked != null) return blocked;
  if (error != null) {
    final offline = error is DioException && error.response == null;
    return CartTells(
      word: l10n.customerRetry,
      act: CartAct.retry,
      card: CartCard(
        face: FoxFace.sorry,
        tone: offline ? CartTone.calm : CartTone.bad,
        text: offline ? l10n.customerCartOffline : l10n.customerCartSumFailed,
      ),
    );
  }
  if (!placed) {
    return CartTells(
      word: l10n.customerSetPlace,
      act: CartAct.place,
      card: CartCard(
        face: FoxFace.smile,
        tone: CartTone.calm,
        text: l10n.customerCartNoPlace,
      ),
    );
  }
  final troubles = troublesOf(cart, asked).values;
  if (troubles.isNotEmpty) {
    final count = troubles.length;
    return CartTells(
      word: l10n.customerCartReview(count),
      act: CartAct.review,
      card: CartCard(
        face: FoxFace.sorry,
        tone: troubles.any((each) => each.kind == TroubleKind.gone)
            ? CartTone.bad
            : CartTone.warn,
        text: troubles.every((each) => each.kind == TroubleKind.price)
            ? l10n.customerCartPricesChanged(count)
            : l10n.customerCartWaits(count),
      ),
    );
  }
  return limitsOf(l10n, sum);
}

/// The maximum, the minimum, then the free delivery (CU §10.2).
CartTells limitsOf(AppLocalizations l10n, CartSum sum) {
  final CartSum(:value, :minimum, :maximum, :freeFrom) = sum;
  final on = CartTells(word: l10n.customerContinue, act: CartAct.next);
  if (value == null) return on;
  String money(BigInt minor) =>
      fromLeft(l10n.formatMoney('$minor', sum.currency));
  if (maximum != null && value > maximum) {
    return CartTells(
      word: l10n.customerEditCart,
      act: CartAct.trim,
      card: CartCard(
        face: FoxFace.sorry,
        tone: CartTone.bad,
        text: l10n.customerAboveMaximum(money(maximum), money(value - maximum)),
      ),
    );
  }
  final both = minimum != null && freeFrom != null && freeFrom > minimum;
  if (minimum != null && value < minimum) {
    final left = money(minimum - value);
    final share = value / minimum;
    return CartTells(
      word: l10n.customerAddItems,
      act: CartAct.add,
      card: CartCard(
        face: FoxFace.smile,
        tone: CartTone.goal,
        text: l10n.customerBelowMinimumProgress(left, money(minimum)),
        short: l10n.customerCartLeftToMinimum(left),
        amount: left,
        bar: (
          share: both ? share * _minimumAt : share,
          marks: [
            (at: both ? _minimumAt : 1, glyph: FoxGlyph.bag, reached: false),
            if (both) (at: 1, glyph: FoxGlyph.gift, reached: false),
          ],
        ),
        adds: true,
      ),
    );
  }
  if (freeFrom == null) return on;
  final reached = value >= freeFrom;
  final marks = <CartMark>[
    if (both) (at: _minimumAt, glyph: FoxGlyph.bag, reached: true),
    (at: 1, glyph: FoxGlyph.gift, reached: reached),
  ];
  if (reached) {
    return CartTells(
      word: on.word,
      act: on.act,
      card: CartCard(
        face: FoxFace.celebrate,
        tone: CartTone.goal,
        text: l10n.customerFreeDeliveryReached,
        bar: (share: 1, marks: marks),
      ),
    );
  }
  final left = money(freeFrom - value);
  return CartTells(
    word: on.word,
    act: on.act,
    card: CartCard(
      // Past three quarters of it, it is near.
      face: value * BigInt.from(4) > freeFrom * BigInt.from(3)
          ? FoxFace.wink
          : FoxFace.happy,
      tone: CartTone.goal,
      text: l10n.customerFreeDeliveryProgress(left),
      short: l10n.customerCartLeftToFree(left),
      amount: left,
      bar: (
        share: both
            ? _minimumAt +
                  (value - minimum) / (freeFrom - minimum) * (1 - _minimumAt)
            : value / freeFrom,
        marks: marks,
      ),
      adds: true,
    ),
  );
}

/// Why no order at all can be taken now, or null.
CartTells? blockOf(
  AppLocalizations l10n, {
  required Cart cart,
  required Quote? quote,
  required String? stop,
  required DateTime now,
  bool outside = false,
  RestaurantPage? page,
}) {
  CartTells tells(
    FoxFace face,
    String text, {
    CartTone tone = CartTone.warn,
    String? line,
    String? word,
    CartAct? act,
  }) => CartTells(
    word: word ?? l10n.customerContinue,
    act: act,
    blocked: true,
    card: CartCard(face: face, tone: tone, text: text, line: line),
  );
  QuoteProblem? problem(ProblemCode code) =>
      quote?.problems.where((each) => each.code == code).firstOrNull;
  bool has(ProblemCode code) => problem(code) != null;

  final stopped = problem(ProblemCode.emergencyStop);
  if (stop != null || stopped != null) {
    return tells(
      FoxFace.sorry,
      l10n.customerCannotOrderNow,
      // The strip over the page says it already.
      line: stop == null ? stopped?.message : null,
    );
  }
  if (has(ProblemCode.updateRequired)) {
    return tells(FoxFace.sorry, l10n.customerUpdateRequired);
  }
  if (has(ProblemCode.maintenance)) {
    return tells(FoxFace.sorry, l10n.customerMaintenance);
  }
  if (problem(ProblemCode.platformClosed) case final closed?) {
    final opensAt = closed.opensAt;
    return tells(
      FoxFace.asleep,
      opensAt == null
          ? l10n.customerPlatformClosedNow
          : l10n.customerPlatformClosed(l10n.formatTime(opensAt)),
      tone: CartTone.calm,
    );
  }
  final state = quote == null
      ? page == null
            ? null
            : RestaurantState.ofPage(page)
      : RestaurantState.ofQuote(quote.restaurant);
  if (state != null &&
      (quote == null
          ? !state.takesOrders
          : has(ProblemCode.restaurantClosed))) {
    final shut = const {'closed', 'holiday'}.contains(state.state);
    return tells(
      shut
          ? FoxFace.asleep
          : state.state == 'busy'
          ? FoxFace.cooking
          : FoxFace.sorry,
      restaurantStateText(l10n, state.withoutMessage, now) ??
          l10n.customerRestaurantClosed,
      tone: shut ? CartTone.calm : CartTone.warn,
      line: state.message,
    );
  }
  if (outside ||
      has(ProblemCode.notCovered) ||
      has(ProblemCode.outsideZones) ||
      quote == null && page != null && !page.deliversHere) {
    return tells(
      FoxFace.sorry,
      l10n.customerNotCovered,
      word: l10n.customerChangeAddress,
      act: CartAct.place,
    );
  }
  if (unpricedCodes.any(has)) {
    return tells(
      FoxFace.sorry,
      l10n.customerCartUnpriced(cart.restaurantName),
      line: l10n.customerCartUnpricedLine,
      word: l10n.customerCartOtherRestaurants,
      act: CartAct.browse,
    );
  }
  if (has(ProblemCode.ratesUnavailable)) {
    return tells(
      FoxFace.sorry,
      l10n.customerCartNoRates,
      line: l10n.customerCartNoRatesLine,
      word: l10n.customerRetry,
      act: CartAct.retry,
    );
  }
  if (has(ProblemCode.noCaptainNearby)) {
    return tells(
      FoxFace.sorry,
      l10n.customerNoCaptain,
      word: l10n.customerRetry,
      act: CartAct.retry,
    );
  }
  return null;
}
