import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../home/dock.dart';
import 'cart.dart';

/// CU §10.1's question, before [cart] is emptied for a new one: from
/// [restaurant], or from its own when null. Whether the customer agreed.
Future<bool> askNewCart(
  BuildContext context,
  Cart cart, {
  String? restaurant,
}) async {
  if (!context.mounted) return false;
  final l10n = AppLocalizations.of(context);
  final colors = Theme.of(context).extension<FoxColors>()!;
  return await showFoxSheet<bool>(
        context,
        title: l10n.customerCartHolds(cartSum(cart).count, cart.restaurantName),
        closeLabel: l10n.signInClose,
        fill: false,
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: FoxSpace.md,
          children: [
            Text(
              restaurant == null
                  ? l10n.customerCartReplaceSame
                  : l10n.customerCartStartNew(restaurant),
              style: FoxType.body.copyWith(color: colors.text),
            ),
            FoxButton(
              key: const Key('replace-cart'),
              label: l10n.customerNewCart,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            FoxButton(
              key: const Key('keep-cart'),
              kind: FoxButtonKind.outline,
              label: l10n.customerCancel,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ) ??
      false;
}
