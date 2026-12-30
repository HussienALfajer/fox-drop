import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart_moves.dart';
import '../cart/cart_receipt.dart';
import '../home/parts.dart';
import 'pay_with.dart';

/// What is handed over at the door (CU §10.5): cash, in which currency and how
/// much of it, so that the captain comes with the change. All of it may be left
/// out.
class PayPart extends StatelessWidget {
  const PayPart({
    super.key,
    required this.rows,
    required this.chosen,
    required this.have,
    required this.counting,
    required this.onPay,
    required this.onHave,
  });

  /// The total first, in the order's own currency; empty while nothing is
  /// known yet.
  final List<PayRow> rows;

  /// The currency code that is remembered, or null.
  final String? chosen;
  final PayHave? have;

  /// Whether the total is on its way.
  final bool counting;
  final void Function(String? currency) onPay;
  final void Function(PayHave have) onHave;

  static const _low = 10.0;
  static const _old = 0.4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final label = FoxType.label.copyWith(color: colors.text);
    final row = payRow(rows, chosen);
    final free = !counting && rows.isNotEmpty && rows.first.due <= BigInt.zero;
    final asks = rows.length > 1 && !free;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            ReceiptPaper.side,
            FoxSpace.sm,
            ReceiptPaper.side,
            _low,
          ),
          child: Row(
            spacing: FoxSpace.md,
            children: [
              FoxIcon(FoxGlyph.cash, color: colors.text),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.customerCashOnDelivery,
                      style: FoxType.strong.copyWith(color: colors.text),
                    ),
                    if (free || asks)
                      Text(
                        free
                            ? l10n.customerNothingDue
                            : '${l10n.customerPayIn} '
                                  '${l10n.customerProfileOptional}',
                        style: FoxType.caption.copyWith(color: colors.text2),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Folds(
          child: !asks
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final each in rows)
                      FoxOption(
                        key: Key('pay-in-${each.currency}'),
                        label: l10n.customerCurrencyName(each.currency),
                        chosen: row?.currency == each.currency,
                        price: counting
                            ? null
                            : fromLeft(
                                l10n.formatMoney('${each.due}', each.currency),
                              ),
                        priceShown: (style) => WaitedAmount(
                          counting
                              ? null
                              : l10n.formatMoney('${each.due}', each.currency),
                          style: style,
                          waits: const SizedBox.shrink(),
                        ),
                        onPressed: () => onPay(each.currency),
                      ),
                    FoxOption(
                      key: const Key('pay-in-none'),
                      label: l10n.customerPayInUnset,
                      chosen: row == null,
                      onPressed: () => onPay(null),
                    ),
                  ],
                ),
        ),
        // Its amounts are not the new total's yet: it waits as it is.
        Folds(
          child: rows.isEmpty || free
              ? null
              : IgnorePointer(
                  ignoring: counting,
                  // smooth: a line and four chips.
                  child: Opacity(
                    opacity: counting ? _old : 1,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        ReceiptPaper.side,
                        FoxSpace.sm,
                        ReceiptPaper.side,
                        0,
                      ),
                      child: row == null
                          ? Text(
                              l10n.customerPayInWhy,
                              style: label.copyWith(color: colors.text2),
                            )
                          : _sums(l10n, colors, label, row),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _sums(
    AppLocalizations l10n,
    FoxColors colors,
    TextStyle label,
    PayRow row,
  ) {
    String money(BigInt amount) =>
        fromLeft(l10n.formatMoney('$amount', row.currency));
    // Only the order's own currency is not counted from another.
    final near = row.currency != rows.first.currency;
    final due = money(row.due);
    final pay = near ? l10n.customerPayAbout(due) : l10n.customerWillPay(due);
    final have = stillHave(this.have, row);
    final amount = have?.amount;
    final String line;
    String? bold;
    if (have == null) {
      line = l10n.customerPayFree(pay);
    } else if (amount == null) {
      line = l10n.customerPayExact(pay);
    } else {
      final change = money(amount - row.due);
      bold = near ? l10n.customerPayNear(change) : change;
      line = l10n.customerPayChange(pay, bold);
    }
    final at = bold == null ? line.length : line.lastIndexOf(bold);
    Widget chip(String key, String text, BigInt? sum) => FoxChip(
      key: Key('pay-have-$key'),
      label: text,
      chosen: have != null && amount == sum,
      oneOf: true,
      onPressed: () => onHave(PayHave(row.currency, sum)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: FoxSpace.md),
          child: ColoredBox(
            color: colors.divider,
            child: const SizedBox(height: FoxStroke.thin),
          ),
        ),
        Semantics(
          container: true,
          child: Text.rich(
            TextSpan(
              text: '${l10n.customerHaveAsk} ',
              style: label,
              children: [
                TextSpan(
                  text: l10n.customerProfileOptional,
                  style: label.copyWith(
                    color: colors.text2,
                    fontWeight: FoxType.book,
                  ),
                ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: FoxSpace.sm,
          children: [
            chip('exact', l10n.customerHaveExact, null),
            for (final sum in sumsOver(row.due, row.currency))
              chip('$sum', money(sum), sum),
          ],
        ),
        const SizedBox(height: FoxSpace.xs),
        Semantics(
          liveRegion: have != null,
          child: Text.rich(
            TextSpan(
              text: line.substring(0, at),
              style: label.copyWith(color: colors.text2),
              children: [
                TextSpan(
                  text: line.substring(at),
                  style: label.copyWith(
                    color: colors.text2,
                    fontWeight: FoxType.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
