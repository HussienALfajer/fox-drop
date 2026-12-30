import 'package:core_api/core_api.dart';
import 'package:core_l10n/core_l10n.dart';

import '../home/parts.dart' show fromLeft;
import 'quote.dart';

typedef CodeRefusal = CustomerQuoteDtoOutputProblemsInnerRefusalEnum;

/// The text of a refused code (CU Appendix C «Code refusals»).
String codeRefusalText(AppLocalizations l10n, QuoteProblem problem) {
  return switch (problem.refusal) {
    CodeRefusal.notValidNow => l10n.customerCodeNotValidNow,
    CodeRefusal.belowMinimum => l10n.customerCodeBelowMinimum(
      codeLacks(l10n, problem),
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

/// What a cart lacks for the minimum of its code.
String codeLacks(AppLocalizations l10n, QuoteProblem problem) =>
    switch (problem.amount) {
      final amount? => fromLeft(
        l10n.formatMoney(amount.amount, amount.currency),
      ),
      null => '',
    };
