import 'package:core_l10n/core_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth.dart';
import '../cart/cart.dart';
import '../profile/profile.dart';
import 'problems.dart';
import 'quote.dart';

/// A blocking problem with the action that fixes it (CU §10.6, Appendix C),
/// shown by the cart and checkout.
class ProblemTile extends ConsumerWidget {
  const ProblemTile({
    super.key,
    required this.problem,
    this.onChangeAddress,
    this.onEditCart,
    this.enabled = true,
  });

  final ProblemView problem;

  /// «تغيير العنوان»; the cart has none.
  final VoidCallback? onChangeAddress;

  /// «تعديل السلة»; the cart itself has none.
  final VoidCallback? onEditCart;

  /// Off while a new quote is asked for.
  final bool enabled;

  /// «أكمل بياناتك» (CU §5.3), then back here with a new quote. The router
  /// opens it only for a profile it knows is missing, so the profile is read
  /// again first: this problem shows when that read had failed.
  Future<void> _completeDetails(BuildContext context, WidgetRef ref) async {
    final from = GoRouterState.of(context).uri.toString();
    final bool completed;
    try {
      completed =
          (await ref.refresh(profileProvider.future))?.completed ?? false;
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).statusError)),
        );
      }
      return;
    }
    if (!context.mounted) return;
    if (completed) return ref.invalidate(quoteProvider);
    context.go(
      Uri(
        path: '/complete-profile',
        queryParameters: {'from': from},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cart = ref.read(cartProvider.notifier);
    final line = problem.lineKey;
    final (String? label, VoidCallback? action) = switch (problem.action) {
      ProblemAction.remove when line != null => (
        l10n.customerRemove,
        () => cart.removeKey(line),
      ),
      ProblemAction.acceptPrice when line != null => (
        l10n.customerOk,
        () => cart.acceptPrice(line, problem.newPrice!),
      ),
      ProblemAction.addItems => (
        l10n.customerAddItems,
        () {
          final id = ref.read(cartProvider).value?.cart?.restaurantId;
          if (id != null) context.push('/restaurants/$id');
        },
      ),
      ProblemAction.changeAddress when onChangeAddress != null => (
        l10n.customerChangeAddress,
        onChangeAddress,
      ),
      ProblemAction.editCart when onEditCart != null => (
        l10n.customerEditCart,
        onEditCart,
      ),
      ProblemAction.retry => (
        l10n.customerRetry,
        () => ref.invalidate(quoteProvider),
      ),
      ProblemAction.completeDetails => (
        l10n.customerDetailsComplete,
        () => _completeDetails(context, ref),
      ),
      // CU Appendix C «Terms pending»: the quote is asked again once the
      // terms screen closes.
      ProblemAction.showTerms => (
        l10n.customerTermsShow,
        () async {
          await context.push('/terms');
          ref.invalidate(quoteProvider);
        },
      ),
      ProblemAction.removeCode => (
        l10n.customerCodeRemove,
        () => cart.setCode(null),
      ),
      ProblemAction.contactSupport => switch (ref
          .watch(customerAuth.contact)
          .value) {
        final contact? when contact.whatsapp != null => (
          l10n.customerContactSupport,
          () => ref.read(customerAuth.launch)(
            Uri.https('wa.me', '/${contact.whatsapp!.substring(1)}'),
          ),
        ),
        final contact? when contact.phone != null => (
          l10n.customerContactSupport,
          () => ref.read(customerAuth.launch)(
            Uri(scheme: 'tel', path: contact.phone),
          ),
        ),
        _ => (null, null),
      },
      _ => (null, null),
    };
    return ListTile(
      title: Text(problem.text),
      trailing: label == null
          ? null
          : TextButton(onPressed: enabled ? action : null, child: Text(label)),
    );
  }
}

/// The minimum order and the free delivery with their progress bars (CU
/// §10.2), compared with the items value before discounts.
class Thresholds extends StatelessWidget {
  const Thresholds({super.key, required this.quote});

  final Quote quote;

  static double _progress(String missing, String target) {
    final whole = BigInt.parse(target);
    if (whole == BigInt.zero) return 1;
    return 1 - BigInt.parse(missing) / whole;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String money(String minor) => l10n.formatMoney(minor, quote.currency);
    final minimum = quote.minimumOrder;
    final free = quote.freeDelivery;
    return Column(
      children: [
        if (!minimum.reached) ...[
          ListTile(
            title: Text(
              l10n.customerBelowMinimumProgress(
                money(minimum.missing),
                l10n.formatMoney(minimum.amount, minimum.currency),
              ),
            ),
          ),
          LinearProgressIndicator(
            value: _progress(minimum.missing, minimum.amount),
          ),
        ],
        if (free != null)
          if (free.reached)
            ListTile(title: Text(l10n.customerFreeDeliveryReached))
          else ...[
            ListTile(
              title: Text(
                l10n.customerFreeDeliveryProgress(money(free.missing)),
              ),
            ),
            LinearProgressIndicator(
              value: _progress(free.missing, free.threshold),
            ),
          ],
      ],
    );
  }
}
