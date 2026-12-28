import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart.dart';
import '../home/parts.dart';

/// What stands under the item's page, over the keyboard (CU §9.4): how many,
/// and «أضف» or «حفظ» with the price; over them why it cannot be ordered, or
/// why no more can.
class ItemFooter extends StatelessWidget {
  const ItemFooter({
    super.key,
    required this.quantity,
    required this.most,
    required this.held,
    required this.amount,
    required this.saves,
    required this.blocked,
    required this.stuck,
    required this.failed,
    required this.onQuantity,
    required this.onAdd,
    required this.addAt,
  });

  final int quantity;

  /// The most that can be added: 20 less what the cart [held].
  final int most;
  final int held;

  /// The price of them all, with «من» while a choice is missing; null when
  /// there is no sum.
  final String? amount;

  /// Whether it changes a line of the cart.
  final bool saves;

  /// Why the item cannot be ordered: no counter then.
  final String? blocked;

  /// Why this choice of it cannot be.
  final String? stuck;

  /// Whether the phone could not keep it at the last press.
  final bool failed;
  final ValueChanged<int> onQuantity;
  final VoidCallback onAdd;

  /// On «أضف», for what sets out from it.
  final GlobalKey addAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final off = blocked ?? stuck;
    final (glyph, why, ink) = off != null
        ? (FoxGlyph.clock, off, colors.text)
        : failed
        ? (FoxGlyph.alert, l10n.customerSaveFailed, colors.bad)
        : quantity >= most
        ? (
            FoxGlyph.alert,
            held > 0
                ? l10n.customerItemMostHeld(held, maxQuantity)
                : l10n.customerItemMost(maxQuantity),
            colors.warn,
          )
        : (null, null, null);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          top: BorderSide(color: colors.divider, width: FoxStroke.thin),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          FoxSpace.lg,
          FoxSpace.md,
          FoxSpace.lg,
          (shortPhone(context) ? FoxSpace.md : FoxSpace.lg) +
              MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: FoxSpace.sm,
          children: [
            if (why != null)
              Semantics(
                liveRegion: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: FoxSpace.sm,
                  children: [
                    SizedBox(
                      height: lineHeight(context, FoxType.label),
                      child: Center(
                        child: FoxIcon(
                          glyph!,
                          size: FoxSize.iconSm,
                          color: ink,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        why,
                        style: FoxType.label.copyWith(color: ink),
                      ),
                    ),
                  ],
                ),
              ),
            LayoutBuilder(
              builder: (context, box) => Row(
                spacing: FoxSpace.sm,
                children: [
                  if (blocked == null)
                    FoxStepper(
                      value: quantity,
                      spoken: l10n.customerQuantity(quantity),
                      lessLabel: l10n.customerLess,
                      moreLabel: l10n.customerMore,
                      onLess: quantity > 1
                          ? () => onQuantity(quantity - 1)
                          : null,
                      onMore: quantity < most
                          ? () => onQuantity(quantity + 1)
                          : null,
                    ),
                  Expanded(
                    key: addAt,
                    child: _button(context, l10n, box.maxWidth),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(BuildContext context, AppLocalizations l10n, double width) {
    final amount = this.amount;
    final verb = saves ? l10n.customerSave : l10n.customerAdd;
    final label = amount == null
        ? verb
        : saves
        ? l10n.customerSaveFor(amount)
        : l10n.customerAddFor(amount);
    final stepper = blocked == null
        ? FoxStepper.widthOf(textWidth(context, '$quantity', FoxType.name)) +
              FoxSpace.sm
        : 0.0;
    final room = width - stepper - FoxSpace.md * 2;
    bool fits(String text) => textWidth(context, text, FoxType.name) <= room;
    return FoxButton(
      key: const Key('item-add'),
      tight: true,
      label: label,
      // Without the dash where it is too long, then on two lines.
      shown: amount == null || fits(label)
          ? null
          : fits('$verb $amount')
          ? '$verb $amount'
          : '$verb\n$amount',
      onPressed: blocked != null || stuck != null || most == 0 ? null : onAdd,
    );
  }
}
