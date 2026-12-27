import 'package:core_l10n/core_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../device.dart';
import '../media_image.dart';
import 'browsing.dart';
import 'heart_button.dart';

/// A restaurant (CU §8.2) in the search, the favourites and a banner's list,
/// unstyled until their screens are designed: logo, name, categories, rating, estimate,
/// fee, the state's badge when it is not open, and the heart (CU §9.6).
class RestaurantTile extends ConsumerWidget {
  const RestaurantTile({super.key, required this.card});

  final RestaurantCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    return ListTile(
      key: Key('restaurant-${card.id}'),
      leading: switch (card.logoKey) {
        final logo? => MediaImage(
          imageKey: logo,
          width: 56,
          height: 56,
          label: card.nameAr,
        ),
        null => null,
      },
      title: Text(card.nameAr),
      subtitle: Text(
        [
          // CU §8.2: only an admin test account sees one.
          if (card.testMode) l10n.customerTestMode,
          ?categoriesText(l10n, card.categories.nonNulls.map((c) => c.name)),
          card.rating == null
              ? l10n.customerNew
              : card.rating!.toStringAsFixed(1),
          l10n.customerEstimate(card.estimate.fromMin, card.estimate.toMin),
          if (card.deliveryFee case final fee?)
            fee.free
                ? l10n.customerFreeDelivery
                : l10n.customerDeliveryFeeValue(
                    l10n.formatMoney(fee.fee!.amount, fee.fee!.currency),
                  ),
          ?restaurantBadge(l10n, RestaurantState.ofCard(card.state), now),
        ].join(' · '),
      ),
      trailing: HeartButton(
        restaurantId: card.id,
        restaurantName: card.nameAr,
        favourite: card.favourite,
      ),
      onTap: () => context.push('/restaurants/${card.id}'),
    );
  }
}
