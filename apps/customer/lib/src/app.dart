import 'package:core_l10n/core_l10n.dart';
import 'package:core_platform/core_platform.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'checkout/place_order.dart';
import 'checkout/quote.dart';
import 'notifications/push.dart';
import 'opening_ride/ride_scene.dart';
import 'orders/order_sent.dart';
import 'platform.dart';
import 'router.dart';
import 'terms.dart';

/// The customer app «تطبيق الزبون»: Arabic only, right to left (AP §4.7).
class CustomerApp extends ConsumerWidget {
  const CustomerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Push (CU §14): the token registered while signed in, and a tapped
    // push opening its order.
    ref.watch(pushTokensProvider);
    ref.watch(pushTapsProvider);
    // CU §11.7: a door ping while the app is open opens its ringing order.
    ref.watch(doorPingsProvider);
    ref.watch(pushReceiptsProvider);
    // CU §4.7: a new version of the terms opens on the next open.
    ref.watch(termsPromptProvider);
    // A placed order opens its screen wherever the customer is: leaving
    // checkout never cancels the command (CU §10.7 item 7).
    ref.listen(placeOrderProvider, (previous, next) {
      if (next is PlacePlaced) {
        ref.read(placeOrderProvider.notifier).done();
        switch (next) {
          case PlacePlaced(:final orderId?, :final sent?):
            openSent(
              router,
              orderId,
              (foot) => JustSent(
                restaurant: sent.cart.restaurantName,
                fromMin: sent.quote.estimate.fromMin,
                toMin: sent.quote.estimate.toMin,
                foot: foot,
              ),
              foot: ref.read(checkoutOpeningProvider).foot,
            );
          case PlacePlaced(:final orderId?):
            router.go('/orders/$orderId');
          case PlacePlaced():
            router.go('/orders');
        }
      }
    });
    final platform = ref.watch(platformCheckProvider);
    return MaterialApp.router(
      routerConfig: router,
      // By day and by night, as the phone is set (Q26, U20).
      theme: foxTheme(FoxApp.customer, Brightness.light),
      darkTheme: foxTheme(FoxApp.customer, Brightness.dark),
      // CU §4.2: the suggested update's banner over every screen, and the
      // opening scene over all of it (CU §6.3).
      builder: (context, child) => RideLayer(
        child: UpdateBannerFrame(
          check: platform,
          url: updateUrl(),
          child: child!,
        ),
      ),
      onGenerateTitle: (context) =>
          AppLocalizations.of(context).customerAppName,
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      // Not AppLocalizations.localizationsDelegates: it lists the framework's
      // Material delegate, which material_ui's widgets do not read.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
    );
  }
}
