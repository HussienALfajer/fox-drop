import 'package:core_l10n/core_l10n.dart';
import 'package:dio/dio.dart';

import '../account/account_state.dart';
import '../cart/cart.dart';
import '../cart/cart_sum.dart';
import '../cart/cart_tells.dart';
import '../fox/fox_head.dart';
import '../home/parts.dart' show fromLeft;
import '../location/delivery_point.dart';
import 'checkout.dart';
import 'place_order.dart';
import 'problems.dart';
import 'quote.dart';

/// What a word of checkout does.
enum CheckoutAct {
  /// Sends the order, after what this phone asks by itself.
  confirm,

  /// Sends the one without an answer again, as it was.
  again,

  /// Sends the order without saving its address.
  sendUnsaved,

  /// Asks for the quote again.
  retry,
  adjustPin,

  /// Looks for the place again.
  locate,

  /// Opens the panel of places.
  place,
  accept,
  remove,
  cart,
  menu,
  dropCode,
  browse,
  details,
  terms,
  orders,
  office,
  support,
  update,

  /// Leads to the refused field of the address.
  address,

  /// Leads to the card that counts the reasons.
  review,
}

/// One thing that stops the order (CU §10.6), and the way out of it.
class CheckoutReason {
  const CheckoutReason({
    required this.face,
    required this.tone,
    required this.text,
    this.among,
    this.line,
    this.act,
    String? word,
    String? long,
    this.second,
    this.lineKey,
    this.price,
    this.goal,
    this.closed = false,
  }) : word = word ?? long,
       long = long ?? word;

  final FoxFace face;
  final CartTone tone;
  final String text;

  /// What it says beside others, where [line] is not shown, when [text] alone
  /// does not tell what is wrong.
  final String? among;

  /// A smaller line under it.
  final String? line;

  /// Null when only time helps.
  final CheckoutAct? act;

  /// What [act] is called beside others, and on the button.
  final String? word;
  final String? long;

  /// Another way out, in the card.
  final ({CheckoutAct act, String word})? second;

  /// The line of the cart it is about ([CartLine.key]), and its new unit price.
  final String? lineKey;
  final String? price;

  /// Under the minimum it is the cart's own card, with its bar.
  final CartCard? goal;

  /// Whether nothing can be ordered there now, so no time of arrival is said.
  final bool closed;
}

/// What stands on the one button. [reason] is the one it is about.
typedef CheckoutButton = ({
  String word,
  CheckoutAct? act,
  CheckoutReason? reason,
});

class CheckoutTells {
  const CheckoutTells(this.reasons, {this.sending = false, this.oldFee});

  /// In the order they are told; empty when nothing stops the order.
  final List<CheckoutReason> reasons;
  final bool sending;

  /// The fee that was confirmed, when it is another now.
  final BigInt? oldFee;

  CartTone get tone => reasons.length == 1
      ? reasons.single.tone
      : reasons.any((each) => each.tone == CartTone.bad)
      ? CartTone.bad
      : CartTone.warn;

  FoxFace get face => reasons.length == 1 ? reasons.single.face : FoxFace.sorry;

  String text(AppLocalizations l10n) => reasons.length == 1
      ? reasons.single.text
      : l10n.customerDecisions(reasons.length);

  /// [away] is whether the card is out of sight.
  CheckoutButton button(AppLocalizations l10n, {required bool away}) {
    if (sending) {
      return (word: l10n.customerSending, act: null, reason: null);
    }
    if (reasons.isEmpty) {
      return (
        word: l10n.customerConfirm,
        act: CheckoutAct.confirm,
        reason: null,
      );
    }
    if (away && reasons.length > 1) {
      return (
        word: l10n.customerDecisionsReview,
        act: CheckoutAct.review,
        reason: null,
      );
    }
    final first = reasons.where((each) => each.act != null).firstOrNull;
    return first == null
        ? (word: l10n.customerConfirm, act: null, reason: null)
        : (word: first.long!, act: first.act, reason: first);
  }
}

/// Everything that stops the order, in the order of the drawing of 2026-12-30
/// (CU §5.5, §10.6, Appendix C). [asked] is the last answer about this cart and
/// place, and [error] what became of asking.
///
/// [support] is whether the platform has a number, and [updates] whether the
/// app knows its store.
CheckoutTells checkoutTells(
  AppLocalizations l10n, {
  required Cart cart,
  required CartQuote? asked,
  required Object? error,
  required DeliveryPointState place,
  required PlaceState sending,
  required String? stop,
  required DateTime now,
  required bool support,
  required bool updates,
}) {
  if (sending is PlaceSending) return const CheckoutTells([], sending: true);
  if (sending is PlaceLost) {
    return CheckoutTells([
      CheckoutReason(
        face: FoxFace.sorry,
        tone: CartTone.warn,
        text: l10n.customerSendLost,
        line: l10n.customerSendLostLine,
        act: CheckoutAct.again,
        word: l10n.customerRetry,
        second: (act: CheckoutAct.orders, word: l10n.customerMyOrdersTitle),
      ),
    ]);
  }
  if (error != null) {
    final offline = error is DioException && error.response == null;
    return CheckoutTells([
      CheckoutReason(
        face: FoxFace.sorry,
        tone: offline ? CartTone.calm : CartTone.bad,
        text: offline ? l10n.customerOffline : l10n.customerSumFailed,
        line: offline
            ? l10n.customerSumOfflineLine
            : l10n.customerSumFailedLine,
        act: CheckoutAct.retry,
        word: l10n.customerRetry,
      ),
    ]);
  }
  final whole = _whole(
    l10n,
    cart: cart,
    quote: asked?.quote,
    stop: stop,
    now: now,
    outside:
        place is PointChecked && place.coverage == PointCoverage.outsideZones,
    updates: updates,
  );
  if (whole != null) return CheckoutTells([whole]);

  final reasons = [
    if (asked != null) ..._account(l10n, asked.quote, support: support),
    ?_place(l10n, place),
    ..._lines(l10n, cart, asked),
  ];
  if (reasons.isEmpty && asked != null) {
    if (_limit(l10n, cart, asked) case final limit?) reasons.add(limit);
  }
  if (_code(l10n, cart, asked) case final code?) reasons.add(code);
  if (reasons.isNotEmpty) return CheckoutTells(reasons);
  if (asked != null &&
      asked.quote.problems.isNotEmpty &&
      sameLines(cart, asked.cart) &&
      cart.code == asked.cart.code) {
    // One this version does not know still stops the order.
    return CheckoutTells([
      CheckoutReason(
        face: FoxFace.sorry,
        tone: CartTone.warn,
        text: l10n.customerCannotConfirm,
        line: l10n.customerCannotConfirmLine,
        act: CheckoutAct.retry,
        word: l10n.customerRetry,
      ),
    ]);
  }
  return sending is PlaceRefused
      ? _refused(l10n, sending, cart: cart, asked: asked, place: place)
      : const CheckoutTells([]);
}

/// The whole order is stopped, with the cart's own words but for what checkout
/// can do about it.
CheckoutReason? _whole(
  AppLocalizations l10n, {
  required Cart cart,
  required Quote? quote,
  required String? stop,
  required DateTime now,
  required bool outside,
  required bool updates,
}) {
  bool has(ProblemCode code) =>
      quote?.problems.any((each) => each.code == code) ?? false;
  final stopped = stop != null || has(ProblemCode.emergencyStop);
  if (!stopped && has(ProblemCode.updateRequired)) {
    return CheckoutReason(
      face: FoxFace.smile,
      tone: CartTone.calm,
      text: l10n.customerUpdateRequired,
      act: updates ? CheckoutAct.update : null,
      word: l10n.customerUpdateApp,
    );
  }
  if (!stopped && has(ProblemCode.maintenance)) {
    return CheckoutReason(
      face: FoxFace.asleep,
      tone: CartTone.calm,
      text: l10n.customerMaintenance,
      act: CheckoutAct.retry,
      word: l10n.customerRetry,
    );
  }
  final block = blockOf(
    l10n,
    cart: cart,
    quote: quote,
    stop: stop,
    now: now,
    outside: outside,
  );
  if (block == null) return null;
  final card = block.card!;
  final act = switch (block.act) {
    CartAct.place => CheckoutAct.place,
    CartAct.browse => CheckoutAct.browse,
    CartAct.retry => CheckoutAct.retry,
    _ => null,
  };
  return CheckoutReason(
    face: card.face,
    tone: card.tone,
    text: card.text,
    line: stop ?? card.line,
    closed: true,
    act: act,
    word: act == null ? null : block.word,
  );
}

/// The account (CU §5.5), as the server lists it.
Iterable<CheckoutReason> _account(
  AppLocalizations l10n,
  Quote quote, {
  required bool support,
}) sync* {
  final contact = support ? CheckoutAct.support : null;
  for (final problem in quote.problems) {
    switch (problem.code) {
      case ProblemCode.detailsMissing:
        yield CheckoutReason(
          face: FoxFace.smile,
          tone: CartTone.calm,
          text: l10n.customerDetailsMissing,
          act: CheckoutAct.details,
          word: l10n.customerDetailsComplete,
        );
      case ProblemCode.termsPending:
        yield CheckoutReason(
          face: FoxFace.smile,
          tone: CartTone.calm,
          text: l10n.customerTermsPending,
          act: CheckoutAct.terms,
          word: l10n.customerTermsShow,
        );
      case ProblemCode.oneOrderAtATime || ProblemCode.activeOrderLimit:
        yield CheckoutReason(
          face: FoxFace.cooking,
          tone: CartTone.warn,
          text: problem.code == ProblemCode.oneOrderAtATime
              ? l10n.customerOneOrderAtATime
              : l10n.customerActiveOrderLimit,
          act: CheckoutAct.orders,
          word: l10n.customerMyOrdersTitle,
        );
      case ProblemCode.duesUnpaid:
        yield CheckoutReason(
          face: FoxFace.sorry,
          tone: CartTone.bad,
          text: l10n.customerDuesUnpaid(codeLacks(l10n, problem)),
          act: CheckoutAct.office,
          word: l10n.customerOfficeWhere,
          second: support
              ? (act: CheckoutAct.support, word: l10n.customerContactSupport)
              : null,
        );
      case ProblemCode.accountBlocked:
        yield CheckoutReason(
          face: FoxFace.sorry,
          tone: CartTone.bad,
          text: blockText(l10n, problem.until, problem.message ?? ''),
          act: contact,
          word: l10n.customerContactSupport,
        );
      case ProblemCode.reviewStop:
        yield CheckoutReason(
          face: FoxFace.sorry,
          tone: CartTone.bad,
          text: l10n.customerReviewStop,
          act: contact,
          word: l10n.customerContactSupport,
        );
      default:
    }
  }
}

/// A position that is not exact enough, or none.
CheckoutReason? _place(AppLocalizations l10n, DeliveryPointState place) {
  if (isLoose(place)) {
    final metres = (place as PointChecked).accuracyMetres!.round();
    return CheckoutReason(
      face: FoxFace.smile,
      tone: CartTone.warn,
      text: l10n.customerAccuracy(l10n.formatDistance(metres)),
      among: l10n.customerAccuracyAmong(
        l10n.formatDistance(metres).replaceAll(' ', '\u00a0'),
      ),
      line: l10n.customerAccuracyWhat,
      act: CheckoutAct.adjustPin,
      word: l10n.customerAdjustPin,
    );
  }
  if (place is! PointUnavailable && place is! PointUnset) return null;
  final unanswered = place is PointUnavailable && place.failure == null;
  return CheckoutReason(
    face: FoxFace.sorry,
    tone: CartTone.warn,
    text: unanswered ? l10n.customerServerFailed : l10n.customerPlaceLost,
    line: unanswered
        ? l10n.customerServerFailedLine
        : l10n.customerPlaceLostWhat,
    act: CheckoutAct.locate,
    word: l10n.customerRetry,
    second: (act: CheckoutAct.place, word: l10n.customerChangeAddress),
  );
}

/// The lines that wait for the customer, in the cart's order.
Iterable<CheckoutReason> _lines(
  AppLocalizations l10n,
  Cart cart,
  CartQuote? asked,
) sync* {
  final troubles = troublesOf(cart, asked);
  for (final line in cart.lines) {
    final trouble = troubles[line.key];
    if (trouble == null) continue;
    String money(String minor) =>
        fromLeft(l10n.formatMoney(minor, asked!.quote.currency));
    final toCart = (act: CheckoutAct.cart, word: l10n.customerEditCart);
    yield switch (trouble.kind) {
      TroubleKind.price => CheckoutReason(
        face: FoxFace.sorry,
        tone: CartTone.warn,
        text: l10n.customerPriceChanged(
          line.name,
          money(line.unitPrice),
          money(trouble.price!),
        ),
        act: CheckoutAct.accept,
        word: l10n.customerOk,
        long: l10n.customerPriceAccept,
        lineKey: line.key,
        price: trouble.price,
      ),
      // The last one is not deleted from under the page.
      TroubleKind.gone when cart.lines.length == 1 => CheckoutReason(
        face: FoxFace.sorry,
        tone: CartTone.bad,
        text: l10n.customerItemGone(line.name),
        act: toCart.act,
        word: toCart.word,
        lineKey: line.key,
      ),
      TroubleKind.gone => CheckoutReason(
        face: FoxFace.sorry,
        tone: CartTone.bad,
        text: l10n.customerItemGone(line.name),
        act: CheckoutAct.remove,
        word: l10n.customerRemove,
        long: l10n.customerItemRemove,
        lineKey: line.key,
      ),
      TroubleKind.option || TroubleKind.choices => CheckoutReason(
        face: FoxFace.sorry,
        tone: CartTone.warn,
        text: switch (trouble.option) {
          final option? => l10n.customerCartOptionGone(option),
          null => l10n.customerCartChoicesChanged(line.name),
        },
        act: toCart.act,
        word: toCart.word,
        lineKey: line.key,
      ),
    };
  }
}

/// The maximum or the minimum (CU §10.2).
CheckoutReason? _limit(AppLocalizations l10n, Cart cart, CartQuote asked) {
  final limit = limitsOf(l10n, sumOf(cart, asked: asked));
  final card = limit.card;
  return switch (limit.act) {
    CartAct.trim => CheckoutReason(
      face: card!.face,
      tone: card.tone,
      text: card.text,
      act: CheckoutAct.cart,
      word: limit.word,
    ),
    CartAct.add => CheckoutReason(
      face: card!.face,
      tone: card.tone,
      text: card.text,
      act: CheckoutAct.menu,
      word: limit.word,
      goal: card,
    ),
    _ => null,
  };
}

/// The code of the cart, refused (CU §10.4): it stops the order until it is
/// removed, also when it stopped working at the confirmation.
CheckoutReason? _code(AppLocalizations l10n, Cart cart, CartQuote? asked) {
  final code = cart.code;
  final problem = codeProblem(cart, asked);
  if (code == null || problem == null) return null;
  final shown = fromLeft(code);
  final lacks = problem.refusal == CodeRefusal.belowMinimum;
  return CheckoutReason(
    face: lacks ? FoxFace.smile : FoxFace.sorry,
    tone: lacks ? CartTone.warn : CartTone.bad,
    text: lacks
        ? l10n.customerCodeNeeds(codeLacks(l10n, problem), shown)
        : l10n.customerCodeRefused(codeRefusalText(l10n, problem), shown),
    line: lacks ? null : l10n.customerCodeRefusedLine,
    act: CheckoutAct.dropCode,
    word: l10n.customerCodeDrop,
    second: lacks ? (act: CheckoutAct.menu, word: l10n.customerAddItems) : null,
  );
}

/// Why the code that [cart] has now is refused, or null.
QuoteProblem? codeProblem(Cart cart, CartQuote? asked) =>
    asked == null || asked.cart.code != cart.code
    ? null
    : asked.quote.problems
          .where((each) => each.code == ProblemCode.promoCode)
          .firstOrNull;

/// What came of the last sending, while the order is still the one that was
/// sent.
CheckoutTells _refused(
  AppLocalizations l10n,
  PlaceRefused refused, {
  required Cart cart,
  required CartQuote? asked,
  required DeliveryPointState place,
}) {
  final sent = refused.sent;
  if (!sameOrder(cart, sent.cart) ||
      cart.code != sent.cart.code ||
      place is! PointChecked ||
      place.point != sent.place.point ||
      place.addressId != sent.place.addressId) {
    return const CheckoutTells([]);
  }
  CheckoutTells one(
    String text,
    String line,
    CheckoutAct act,
    String word, {
    CartTone tone = CartTone.bad,
    ({CheckoutAct act, String word})? second,
    BigInt? oldFee,
  }) => CheckoutTells([
    CheckoutReason(
      face: FoxFace.sorry,
      tone: tone,
      text: text,
      line: line,
      act: act,
      word: word,
      second: second,
    ),
  ], oldFee: oldFee);

  switch (refused.why) {
    case PlaceRefusal.save:
      return one(
        l10n.customerSaveAddressFailed,
        l10n.customerSaveAddressFailedLine,
        CheckoutAct.confirm,
        l10n.customerRetry,
        second: (act: CheckoutAct.sendUnsaved, word: l10n.customerSendUnsaved),
      );
    case PlaceRefusal.field:
      return one(
        l10n.customerSendIncomplete,
        refused.field == FormProblem.landmark
            ? l10n.customerSendLandmark
            : l10n.customerSendField,
        CheckoutAct.address,
        l10n.customerAddressComplete,
      );
    case PlaceRefusal.outside || PlaceRefusal.addressGone:
      return one(
        refused.why == PlaceRefusal.outside
            ? l10n.customerAddressOutside
            : l10n.customerAddressGone,
        l10n.customerAddressOther,
        CheckoutAct.place,
        l10n.customerChangeAddress,
      );
    case PlaceRefusal.other:
      return one(
        l10n.customerNotSent,
        l10n.customerNotSentLine,
        CheckoutAct.confirm,
        l10n.customerRetry,
      );
    case PlaceRefusal.changed:
      final (:text, :line, :oldFee) = _change(
        l10n,
        sent,
        cart: cart,
        // The one that came with the refusal, until this phone's own comes.
        now: switch (asked?.quote) {
          final quote? when quote.version != sent.quote.version => quote,
          final quote => refused.now ?? quote,
        },
      );
      return one(
        text,
        line,
        CheckoutAct.confirm,
        l10n.customerConfirm,
        tone: CartTone.warn,
        oldFee: oldFee,
      );
  }
}

/// What is not as it was confirmed, from the two quotes and the two carts.
({String text, String line, BigInt? oldFee}) _change(
  AppLocalizations l10n,
  SentOrder sent, {
  required Cart cart,
  required Quote? now,
}) {
  final generic = (
    text: l10n.customerQuoteChanged,
    line: l10n.customerQuoteChangedLine,
    oldFee: null,
  );
  if (now == null) return generic;
  final was = sent.quote;
  String money(String minor) => fromLeft(l10n.formatMoney(minor, now.currency));
  final fee = was.money.deliveryFee == now.money.deliveryFee
      ? null
      : l10n.customerFeeChanged(
          money(was.money.deliveryFee),
          money(now.money.deliveryFee),
        );
  final oldFee = fee == null ? null : BigInt.parse(was.money.deliveryFee);
  final others = [
    for (final (at, line) in cart.lines.indexed)
      if (sent.cart.lines[at].unitPrice case final old
          when old != line.unitPrice)
        l10n.customerPriceChanged(line.name, money(old), money(line.unitPrice)),
    if (was.money.discount != now.money.discount)
      l10n.customerDiscountChanged(
        money(was.money.discount),
        money(now.money.discount),
      ),
  ];
  if (fee != null && others.isEmpty) {
    return (text: fee, line: l10n.customerCheckTotal, oldFee: oldFee);
  }
  final parts = [...others, ?fee];
  if (was.money.total != now.money.total) {
    return (
      text: l10n.customerTotalChanged(
        money(was.money.total),
        money(now.money.total),
      ),
      line: parts.isEmpty
          ? l10n.customerCheckTotal
          : l10n.customerCheckTotalWhy(
              [for (final part in parts) '$part.'].join(' '),
            ),
      oldFee: oldFee,
    );
  }
  if (parts.isNotEmpty) {
    return (
      text: generic.text,
      line: l10n.customerCheckTotalWhy(
        [for (final part in parts) '$part.'].join(' '),
      ),
      oldFee: oldFee,
    );
  }
  String cash(Quote quote) => [
    for (final each in quote.equivalents.nonNulls)
      '${each.amount} ${each.currency}',
  ].join(',');
  return cash(was) == cash(now)
      ? generic
      : (
          text: l10n.customerCashChanged,
          line: l10n.customerCashChangedLine(money(now.money.total)),
          oldFee: null,
        );
}
