import 'package:core_api/core_api.dart';
import 'package:core_l10n/core_l10n.dart';

import '../account/account_state.dart';
import '../browsing/browsing.dart';
import '../cart/cart.dart';
import 'quote.dart';

/// What the customer can do about a problem (CU Appendix C).
enum ProblemAction {
  none,
  remove,
  acceptPrice,
  addItems,

  /// «تعديل السلة» above the maximum order (CU §10.2).
  editCart,
  changeAddress,
  retry,
  completeDetails,
  showTerms,

  /// «إزالة» on a refused code (CU §10.4): the order goes without it.
  removeCode,

  /// «تواصل مع الدعم» on the account's state (CU Appendix C «Pre-order
  /// problems», slice 2.25a): WhatsApp, or a call without it.
  contactSupport,
}

/// A blocking problem as checkout shows it, at the top (CU §10.6).
class ProblemView {
  const ProblemView(this.text, this.action, {this.lineKey, this.newPrice});

  final String text;
  final ProblemAction action;

  /// The key of the cart line it is about ([CartLine.key]): the action acts
  /// on that line, even when the cart changed since the quote.
  final String? lineKey;

  /// The quote's unit price for «موافق» on a new price.
  final String? newPrice;
}

/// The problems of a quote with the texts of CU Appendix C and §5.5, about the
/// lines of the cart it was asked for. The server lists every problem; each
/// blocks ordering.
List<ProblemView> problemViews(
  AppLocalizations l10n,
  CartQuote asked,
  DateTime now,
) {
  final CartQuote(:cart, :quote) = asked;
  final views = <ProblemView>[];
  // The lines that are already said to wait: one can have a choice that is gone
  // and another that is off.
  final waits = <int?>{};
  var unpriced = false;
  for (final problem in quote.problems) {
    final index = problem.line;
    final cartLine = index != null && index < cart.lines.length
        ? cart.lines[index]
        : null;
    final quoteLine = index != null && index < quote.lines.length
        ? quote.lines[index]
        : null;
    final name = quoteLine?.name ?? cartLine?.name ?? '';
    switch (problem.code) {
      case ProblemCode.updateRequired:
        views.add(ProblemView(l10n.customerUpdateRequired, ProblemAction.none));
      case ProblemCode.maintenance:
        views.add(ProblemView(l10n.customerMaintenance, ProblemAction.none));
      case ProblemCode.platformClosed:
        final opensAt = problem.opensAt;
        views.add(
          ProblemView(
            opensAt == null
                ? l10n.customerPlatformClosedNow
                : l10n.customerPlatformClosed(l10n.formatTime(opensAt)),
            ProblemAction.none,
          ),
        );
      case ProblemCode.outsideZones || ProblemCode.notCovered:
        views.add(
          ProblemView(l10n.customerNotCovered, ProblemAction.changeAddress),
        );
      case ProblemCode.restaurantClosed:
        views.add(
          ProblemView(
            restaurantStateText(
                  l10n,
                  RestaurantState.ofQuote(quote.restaurant),
                  now,
                ) ??
                l10n.customerRestaurantClosed,
            ProblemAction.none,
          ),
        );
      case ProblemCode.belowMinimumOrder:
        views.add(
          ProblemView(
            l10n.customerBelowMinimum(
              l10n.formatMoney(quote.minimumOrder.missing, quote.currency),
            ),
            ProblemAction.addItems,
          ),
        );
      case ProblemCode.aboveMaximumOrder when quote.maximumOrder != null:
        final maximum = quote.maximumOrder!;
        views.add(
          ProblemView(
            l10n.customerAboveMaximum(
              l10n.formatMoney(maximum.amount, maximum.currency),
              l10n.formatMoney(maximum.excess, maximum.currency),
            ),
            ProblemAction.editCart,
          ),
        );
      case ProblemCode.oneOrderAtATime:
        views.add(
          ProblemView(l10n.customerOneOrderAtATime, ProblemAction.none),
        );
      case ProblemCode.activeOrderLimit:
        views.add(
          ProblemView(l10n.customerActiveOrderLimit, ProblemAction.none),
        );
      case ProblemCode.noCaptainNearby:
        views.add(ProblemView(l10n.customerNoCaptain, ProblemAction.retry));
      case ProblemCode.emergencyStop:
        // CU Appendix C «Emergency stop»: the stop's browsing message.
        views.add(
          ProblemView(
            problem.message ?? l10n.customerCannotOrderNow,
            ProblemAction.none,
          ),
        );
      case ProblemCode.detailsMissing:
        views.add(
          ProblemView(
            l10n.customerDetailsMissing,
            ProblemAction.completeDetails,
          ),
        );
      case ProblemCode.termsPending:
        views.add(
          ProblemView(l10n.customerTermsPending, ProblemAction.showTerms),
        );
      case ProblemCode.duesUnpaid:
        // CU §5.5, AP §8.8: a fake order's dues, paid at the office; the
        // block lifts by itself once they are paid.
        final amount = problem.amount;
        views.add(
          ProblemView(
            l10n.customerDuesUnpaid(
              amount == null
                  ? ''
                  : l10n.formatMoney(amount.amount, amount.currency),
            ),
            ProblemAction.contactSupport,
          ),
        );
      case ProblemCode.accountBlocked:
        // CU §5.5, AP §9.8 (slice 2.25a): a block from the panel, for a
        // duration or until further notice; its reason's customer text.
        views.add(
          ProblemView(
            blockText(l10n, problem.until, problem.message ?? ''),
            ProblemAction.contactSupport,
          ),
        );
      case ProblemCode.reviewStop:
        // docs/domain/08: late cancellations stopped ordering until support
        // reviews the account; support lifts it, not the customer.
        views.add(
          ProblemView(l10n.customerReviewStop, ProblemAction.contactSupport),
        );
      case ProblemCode.promoCode:
        // CU §10.4: a refused code blocks until it is removed, also when it
        // stopped working between the quote and «تأكيد الطلب».
        views.add(
          ProblemView(codeRefusalText(l10n, problem), ProblemAction.removeCode),
        );
      case ProblemCode.priceChanged:
        final newPrice = quoteLine?.unitPrice;
        views.add(
          ProblemView(
            l10n.customerPriceChanged(
              name,
              l10n.formatMoney(cartLine?.unitPrice ?? '0', quote.currency),
              l10n.formatMoney(newPrice ?? '0', quote.currency),
            ),
            newPrice == null ? ProblemAction.remove : ProblemAction.acceptPrice,
            lineKey: cartLine?.key,
            newPrice: newPrice,
          ),
        );
      case ProblemCode.itemNotFound || ProblemCode.itemUnavailable:
        if (!waits.add(index)) continue;
        views.add(
          ProblemView(
            l10n.customerItemGone(name),
            ProblemAction.remove,
            lineKey: cartLine?.key,
          ),
        );
      // Another choice is made from the line in the cart (CU §10.1).
      case ProblemCode.optionNotFound ||
          ProblemCode.optionUnavailable ||
          ProblemCode.optionsInvalid:
        if (!waits.add(index)) continue;
        final option = cartLine == null ? null : optionName(cartLine, problem);
        views.add(
          ProblemView(
            option == null
                ? l10n.customerCartChoicesChanged(name)
                : l10n.customerCartOptionGone(option),
            ProblemAction.editCart,
          ),
        );
      case ProblemCode.ratesUnavailable:
        views.add(
          ProblemView(
            '${l10n.customerCartNoRates}\n${l10n.customerCartNoRatesLine}',
            ProblemAction.retry,
          ),
        );
      default:
        // The restaurant's prices or the city's money settings cannot be
        // priced now (minimum_not_in_base_currency, delivery_unpriced,
        // captain_pay_unset, price_not_in_base_currency): nothing the customer
        // can fix. One line for all of them.
        if (!unpriced) {
          unpriced = true;
          views.add(
            ProblemView(
              '${l10n.customerCartUnpriced(cart.restaurantName)}\n'
              '${l10n.customerCartUnpricedLine}',
              ProblemAction.none,
            ),
          );
        }
    }
  }
  return views;
}

typedef CodeRefusal = CustomerQuoteDtoOutputProblemsInnerRefusalEnum;

/// The text of a refused code (CU Appendix C «Code refusals»).
String codeRefusalText(AppLocalizations l10n, QuoteProblem problem) {
  final amount = problem.amount;
  return switch (problem.refusal) {
    CodeRefusal.notValidNow => l10n.customerCodeNotValidNow,
    CodeRefusal.belowMinimum => l10n.customerCodeBelowMinimum(
      amount == null ? '' : l10n.formatMoney(amount.amount, amount.currency),
    ),
    CodeRefusal.notForRestaurant => l10n.customerCodeNotForRestaurant,
    CodeRefusal.firstOrderOnly => l10n.customerCodeFirstOrderOnly,
    CodeRefusal.usedBefore => l10n.customerCodeUsedBefore,
    CodeRefusal.usesEnded => l10n.customerCodeUsesEnded,
    CodeRefusal.budgetReached => l10n.customerCodeBudgetReached,
    // unknown_code, and a problem without a refusal.
    _ => l10n.customerCodeUnknown,
  };
}
