import 'package:core_l10n/core_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'order_live.dart';
import 'order_screen.dart';

/// «طلبك من {المطعم}: {الحالة}» for each active order, on the update and
/// maintenance screen, where an active order stays readable (CU §4.2, §4.7).
/// Unstyled until that screen is designed; the home has its card and its bar.
class ActiveOrdersBar extends ConsumerWidget {
  const ActiveOrdersBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final orders = ref.watch(activeOrdersProvider).value ?? const [];
    if (orders.isEmpty) return const SizedBox.shrink();
    if (orders.length == 1) {
      final order = orders.single;
      return ListTile(
        key: const Key('active-order'),
        title: Text(
          l10n.customerActiveOrder(
            order.restaurant.nameAr,
            statusText(l10n, order.status.name),
          ),
        ),
        onTap: () => context.push('/orders/${order.id}'),
      );
    }
    return ExpansionTile(
      key: const Key('active-order'),
      title: Text(l10n.customerActiveOrders(orders.length)),
      children: [
        for (final order in orders)
          ListTile(
            title: Text(
              l10n.customerActiveOrder(
                order.restaurant.nameAr,
                statusText(l10n, order.status.name),
              ),
            ),
            onTap: () => context.push('/orders/${order.id}'),
          ),
      ],
    );
  }
}
