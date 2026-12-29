import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'cart.dart';
import 'cart_button.dart';

/// What [putInCart] did.
enum CartPut {
  added,

  /// The customer agreed to empty another restaurant's cart for it.
  startedAnew,

  /// Nothing: the customer kept the other cart.
  left,
}

/// Puts [line] in the cart of the restaurant, after CU §10.1's question when
/// the cart is another's. It throws when the phone could not keep it.
Future<CartPut> putInCart(
  BuildContext context,
  WidgetRef ref, {
  required String restaurantId,
  required String restaurantName,
  required CartLine line,
}) async {
  final cart = ref.read(cartProvider.notifier);
  if (await cart.add(restaurantId, restaurantName, line) == CartAdd.added) {
    return CartPut.added;
  }
  // A second quick press asks nothing over the question of the first.
  if (!context.mounted || !(ModalRoute.isCurrentOf(context) ?? true)) {
    return CartPut.left;
  }
  final other = ref.read(cartProvider).value!.cart!;
  if (!await askNewCart(context, other, restaurant: restaurantName)) {
    return CartPut.left;
  }
  await cart.startNew(restaurantId, restaurantName, line);
  return CartPut.startedAnew;
}

/// CU §10.1's question, before [cart] is emptied for a new one: from
/// [restaurant], or from its own when null. Whether the customer agreed.
Future<bool> askNewCart(
  BuildContext context,
  Cart cart, {
  String? restaurant,
}) async {
  if (!context.mounted) return false;
  final l10n = AppLocalizations.of(context);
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
              // The sheet's own: night may come while it is open.
              style: FoxType.body.copyWith(
                color: Theme.of(context).extension<FoxColors>()!.text,
              ),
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
