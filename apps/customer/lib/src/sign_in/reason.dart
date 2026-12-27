import 'package:core_l10n/core_l10n.dart';

/// Whether the order at checkout waits for this sign-in.
bool signInForOrder(String from) => Uri.parse(from).path == '/checkout';

/// Why the customer is asked to sign in, the screen's title (CU §5.1, §5.2):
/// read from the place they came [from]. [restaurant] is the one whose heart
/// they tapped.
String signInReason(AppLocalizations l10n, String from, {String? restaurant}) {
  if (restaurant != null) return l10n.customerSignInReasonFavourite(restaurant);
  final uri = Uri.parse(from);
  return switch (uri.pathSegments) {
    [] => l10n.customerSignInReasonPlace,
    ['checkout'] => l10n.customerSignInReasonCheckout,
    ['orders'] => l10n.customerGuestOrders,
    ['account', 'addresses', ...] => l10n.customerSignInReasonAddresses,
    ['account', ...] => l10n.customerGuestAccount,
    ['codes'] => switch (uri.queryParameters['code']) {
      final code? => l10n.customerSignInReasonBannerCode(code),
      null => l10n.customerSignInReasonCodes,
    },
    ['notifications'] => l10n.customerSignInReasonNotifications,
    ['restaurants', _, 'price-report'] => l10n.customerSignInReasonPriceReport,
    _ => l10n.signInTitle,
  };
}
