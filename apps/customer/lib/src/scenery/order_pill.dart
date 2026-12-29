import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../cart/cart.dart';
import '../checkout/quote.dart';
import '../media_image.dart';

/// The order that waits at checkout, over the sign-in: its restaurant and its
/// total (CU §5.2).
class OrderPill extends ConsumerWidget {
  const OrderPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final l10n = AppLocalizations.of(context);
    final cart = ref.watch(cartProvider).value?.cart;
    // The session that starts here asks for the account's own quote; the last
    // total stays until it comes.
    final quote = ref.watch(quoteProvider).value?.quote;
    if (cart == null) return const SizedBox.shrink();
    // Its page is kept on the phone, so its picture is there at once.
    final logo = ref
        .watch(restaurantPageProvider(cart.restaurantId))
        .value
        ?.body
        .logoKey;
    return Container(
      constraints: const BoxConstraints(minHeight: FoxSize.chip),
      padding: const EdgeInsets.symmetric(
        horizontal: FoxSpace.md,
        vertical: FoxSpace.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(FoxRadius.full),
        border: Border.all(color: colors.line, width: FoxStroke.thin),
      ),
      child: MergeSemantics(
        child: DefaultTextStyle(
          style: FoxType.label.copyWith(color: colors.text),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: FoxSpace.sm,
            children: [
              if (logo == null)
                FoxIcon(FoxGlyph.bag, size: FoxSize.iconSm, color: colors.text)
              else
                ExcludeSemantics(
                  child: ClipOval(
                    child: MediaImage(
                      imageKey: logo,
                      width: FoxSize.icon,
                      height: FoxSize.icon,
                      label: cart.restaurantName,
                    ),
                  ),
                ),
              Flexible(child: Text(cart.restaurantName)),
              if (quote != null)
                Text(l10n.formatMoney(quote.money.total, quote.currency)),
            ],
          ),
        ),
      ),
    );
  }
}
