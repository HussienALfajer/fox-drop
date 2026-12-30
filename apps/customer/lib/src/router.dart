import 'dart:async';

import 'package:core_auth/core_auth.dart';
import 'package:core_platform/core_platform.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'account/address_form_screen.dart';
import 'account/addresses_screen.dart';
import 'account/delete_account_screen.dart';
import 'account/favourites_screen.dart';
import 'account/my_account_screen.dart';
import 'auth.dart';
import 'blocked_screen.dart';
import 'browsing/banner_list_screen.dart';
import 'browsing/home_section.dart';
import 'browsing/price_report_screen.dart';
import 'browsing/restaurant_screen.dart';
import 'cart/cart_screen.dart';
import 'checkout/checkout_screen.dart';
import 'codes/my_codes_screen.dart';
import 'content.dart';
import 'home/covered.dart';
import 'home/opening.dart';
import 'home/shell.dart';
import 'home_screen.dart';
import 'opening_ride/ride.dart';
import 'item/item_route.dart';
import 'item/item_screen.dart';
import 'location/pin.dart';
import 'location/pin_screen.dart';
import 'not_found_screen.dart';
import 'notifications/notifications_screen.dart';
import 'orders/my_orders_screen.dart';
import 'orders/order_screen.dart';
import 'orders/order_sent.dart';
import 'orders/report_problem_screen.dart';
import 'platform.dart';
import 'profile/complete_profile_screen.dart';
import 'profile/profile.dart';
import 'profile/profile_screen.dart';
import 'search/search_screen.dart';
import 'search/suggest_screen.dart';
import 'sign_in/hold.dart';
import 'sign_in/sign_in_screen.dart';
import 'starting_screen.dart';
import 'terms.dart';

/// Where a screen that needs sign-in sends a guest: the sign-in screen, then
/// back to [from] (CU §5.1). [restaurant] is the name of the one whose heart
/// was tapped, for the screen's title.
String signInFrom(String from, {String? restaurant}) => Uri(
  path: '/sign-in',
  queryParameters: {'from': from, 'restaurant': ?restaurant},
).toString();

// Only a path of this app, never another address.
String _safeFrom(String? from) =>
    from != null &&
        from.startsWith('/') &&
        !from.startsWith('//') &&
        Uri.tryParse(from) != null
    ? from
    : '/';

/// Goes to [from] with home under it, so that the customer has a way back
/// from it: «أكمل بياناتك» replaced every place there was. A tab stands beside
/// home, whose bar is the way back.
void returnTo(GoRouter router, String from) {
  if (HomeTab.isPath(Uri.parse(from).path)) return router.go(from);
  router.go('/');
  unawaited(router.push<void>(from));
}

/// «تعديل السلة» of checkout (CU §10.2): the cart it was opened from, or,
/// after «أكمل بياناتك», one with home under it.
void backToCart(GoRouter router) =>
    placeUnder(router) == '/cart' ? router.pop() : returnTo(router, '/cart');

/// Closes what stands over an open cart, down to it. False when none is open:
/// a second one over it would keep the first and its old quote.
bool uncoverCart(GoRouter router) {
  final places = router.routerDelegate.currentConfiguration.matches;
  final at = places.lastIndexWhere((place) => place.matchedLocation == '/cart');
  if (at == -1) return false;
  for (var over = places.length - 1 - at; over > 0; over--) {
    router.pop();
  }
  return true;
}

/// The path of the screen on top, a pushed one included; null before the
/// first.
String? placeOnTop(GoRouter router) {
  final places = router.routerDelegate.currentConfiguration;
  return places.isEmpty ? null : places.last.matchedLocation;
}

/// The path of the screen under the one on top, or null when there is none.
/// The tabs are one screen, whose path is the open tab's.
String? placeUnder(GoRouter router) {
  final places = router.routerDelegate.currentConfiguration.matches;
  if (places.length < 2) return null;
  var under = places[places.length - 2];
  while (under is ShellRouteMatch) {
    under = under.matches.last;
  }
  return under.matchedLocation;
}

/// The place on the screen when a sign-in or a profile makes the router look
/// again: [asked] is then the lowest place, with the others pushed over it.
Uri _shownPlace(GoRouter router, Uri asked) {
  final places = router.routerDelegate.currentConfiguration;
  if (places.isEmpty || places.uri != asked) return asked;
  for (final place in places.matches.reversed) {
    if (place is! ImperativeRouteMatch) break;
    // The sign-in on its way out and the terms, which stand over the place of
    // every new account, are none to come back to.
    if (!const {'/sign-in', '/terms'}.contains(place.matchedLocation)) {
      return place.matches.uri;
    }
  }
  return asked;
}

/// The tabs' page: Material's own, which comes with no movement of its own
/// while the opening scene brings it (`opening_ride/`).
class _TabsPage extends MaterialPage<void> {
  const _TabsPage({
    required super.child,
    required this.still,
    super.key,
    super.name,
    super.restorationId,
  });

  final bool Function() still;

  @override
  Route<void> createRoute(BuildContext context) => _TabsRoute(this);
}

class _TabsRoute extends PageRoute<void> with MaterialRouteTransitionMixin {
  _TabsRoute(_TabsPage page) : _still = page.still(), super(settings: page);

  final bool _still;

  @override
  Widget buildContent(BuildContext context) => (settings as _TabsPage).child;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      _still ? Duration.zero : super.transitionDuration;
}

/// Guests browse (CU §5.1); a signed-in customer leaves the sign-in screen
/// for where they were once its verified step ends (`SignInHold`), through
/// «أكمل بياناتك» while the profile is not completed (CU §5.3). A required
/// update or maintenance leads to `/blocked`, except an order's screen (CU
/// §4.2, §4.7). A new version of the terms is pushed by `termsPromptProvider`
/// (`terms.dart`).
///
/// The four tabs are one screen (`HomeShell`, CU §6.1). What opens over them
/// is on the root navigator, so it covers the bar; an order, the codes and a
/// restaurant, which a notification opens by address, have home under them.
final routerProvider = Provider<GoRouter>((ref) {
  final root = GlobalKey<NavigatorState>();
  final changes = ValueNotifier(0);
  void changed(Object? previous, Object? next) => changes.value++;
  ref.listen(customerAuth.session, changed);
  ref.listen(profileProvider, changed);
  final platform = ref.watch(platformCheckProvider);
  late final GoRouter router;
  String? toSignIn(BuildContext context, GoRouterState state) =>
      ref.read(customerAuth.session).value is SignedIn
      ? null
      : signInFrom(state.uri.toString());
  router = GoRouter(
    navigatorKey: root,
    // The app starts at home whatever started it: another app on the phone
    // could name the first screen, such as the sign-in with its own words.
    initialLocation: '/',
    overridePlatformDefaultLocation: true,
    refreshListenable: Listenable.merge([changes, platform]),
    redirect: (context, state) {
      final session = ref.read(customerAuth.session);
      final at = state.matchedLocation;
      final from = _safeFrom(state.uri.queryParameters['from']);
      if (!session.hasValue) {
        return at == '/starting'
            ? null
            : Uri(
                path: '/starting',
                queryParameters: {'from': state.uri.toString()},
              ).toString();
      }
      if (platform.status.blocks) {
        return at == '/blocked' || at.startsWith('/orders/')
            ? null
            : '/blocked';
      }
      if (at == '/blocked') return '/';
      // The sign-in screen says that the number is verified, then leaves by
      // itself; the place under it waits too.
      if (ref.read(signInHoldProvider).on) return null;
      final signedIn = session.value is SignedIn;
      if (at == '/sign-in' && signedIn) return from;
      final profile = ref.read(profileProvider).value;
      final completing = signedIn && profile != null && !profile.completed;
      if (completing && at != '/complete-profile' && at != '/terms') {
        final next = at == '/starting'
            ? from
            : _shownPlace(router, state.uri).toString();
        return Uri(
          path: '/complete-profile',
          queryParameters: {'from': next},
        ).toString();
      }
      if (at == '/starting') return from;
      if (at == '/complete-profile' && !completing) return from;
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, tabs) => _TabsPage(
          key: state.pageKey,
          name: state.name ?? state.path,
          restorationId: state.pageKey.value,
          still: () => ref.read(openingRideProvider).on,
          child: Covered(child: HomeShell(tabs: tabs)),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const Covered(child: HomeScreen()),
                routes: [
                  GoRoute(
                    path: 'restaurants/:id',
                    parentNavigatorKey: root,
                    // It grows out of the card that opened it.
                    pageBuilder: (context, state) => openedPage(
                      state,
                      Covered(
                        child: RestaurantScreen(
                          restaurantId: state.pathParameters['id']!,
                        ),
                      ),
                    ),
                    routes: [
                      // CU §9.4: the item's page. «تعديل» in the cart opens it
                      // on a line, by its key (`?line=`, CU §10.1).
                      GoRoute(
                        path: 'items/:itemId',
                        parentNavigatorKey: root,
                        pageBuilder: (context, state) => itemPage(
                          state,
                          ItemScreen(
                            restaurantId: state.pathParameters['id']!,
                            itemId: state.pathParameters['itemId']!,
                            lineKey: state.uri.queryParameters['line'],
                          ),
                        ),
                      ),
                    ],
                  ),
                  // CU §12.4 «أكوادي»: the account's, so a guest signs in
                  // first. A banner's code opens it on that code (`?code=`,
                  // CU §8.1).
                  GoRoute(
                    path: 'codes',
                    parentNavigatorKey: root,
                    redirect: toSignIn,
                    builder: (context, state) =>
                        MyCodesScreen(shown: state.uri.queryParameters['code']),
                  ),
                  GoRoute(
                    path: 'orders/:id',
                    parentNavigatorKey: root,
                    // It grows out of its card or its bar on the home.
                    pageBuilder: (context, state) => openedPage(
                      state,
                      OrderScreen(
                        orderId: state.pathParameters['id']!,
                        sent: switch (state.extra) {
                          final JustSent sent => sent,
                          _ => null,
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          // CU §8.3 «البحث», open to guests, and «لم تجده؟ أخبرنا» (slice
          // 2.28a).
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) => const SearchScreen(),
                routes: [
                  GoRoute(
                    path: 'suggest',
                    parentNavigatorKey: root,
                    builder: (context, state) =>
                        SuggestScreen(query: state.uri.queryParameters['q']),
                  ),
                ],
              ),
            ],
          ),
          // CU §12.3 «طلباتي», and §13 «حسابي»: a guest is invited to sign in
          // inside them (CU §5.1).
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/orders',
                builder: (context, state) => const MyOrdersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/account',
                builder: (context, state) => const MyAccountScreen(),
                // Its pages are for signed-in customers only.
                routes: [
                  GoRoute(
                    path: 'profile',
                    parentNavigatorKey: root,
                    redirect: toSignIn,
                    builder: (context, state) => const ProfileScreen(),
                  ),
                  // CU §7.3 «عناويني» (slice 2.29a).
                  GoRoute(
                    path: 'addresses',
                    parentNavigatorKey: root,
                    redirect: toSignIn,
                    builder: (context, state) => const AddressesScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: root,
                        builder: (context, state) => const AddressFormScreen(),
                      ),
                      GoRoute(
                        path: ':addressId',
                        parentNavigatorKey: root,
                        builder: (context, state) => AddressFormScreen(
                          addressId: state.pathParameters['addressId'],
                        ),
                      ),
                    ],
                  ),
                  // CU §9.6 «المفضلة» (slice 2.28b).
                  GoRoute(
                    path: 'favourites',
                    parentNavigatorKey: root,
                    redirect: toSignIn,
                    builder: (context, state) => const FavouritesScreen(),
                  ),
                  // CU §5.6 «حذف الحساب» (slice 2.25c).
                  GoRoute(
                    path: 'delete',
                    parentNavigatorKey: root,
                    redirect: toSignIn,
                    builder: (context, state) => const DeleteAccountScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/starting',
        builder: (context, state) => const StartingScreen(),
      ),
      // CU §5.2: it rises over the place the guest was in.
      GoRoute(
        path: '/sign-in',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          transitionDuration: FoxMotion.close,
          reverseTransitionDuration: FoxMotion.swap,
          transitionsBuilder: (context, shown, _, child) =>
              MediaQuery.disableAnimationsOf(context)
              ? child
              : SlideTransition(
                  position: shown.drive(
                    Tween(
                      begin: const Offset(0, 1),
                      end: Offset.zero,
                    ).chain(CurveTween(curve: FoxMotion.out)),
                  ),
                  child: child,
                ),
          child: SignInScreen(
            from: _safeFrom(state.uri.queryParameters['from']),
            restaurant: state.uri.queryParameters['restaurant'],
          ),
        ),
      ),
      // A banner's list of restaurants (AP §9.11.2, slice 2.27c).
      GoRoute(
        path: '/banners/:id',
        pageBuilder: (context, state) => openedPage(
          state,
          BannerListScreen(bannerId: state.pathParameters['id']!),
        ),
      ),
      // «عرض الكل» of a home section (CU §8.1).
      GoRoute(
        path: '/sections/:kind',
        pageBuilder: (context, state) => openedPage(
          state,
          SectionScreen(
            kind: state.pathParameters['kind']!,
            title: state.uri.queryParameters['title'],
          ),
        ),
      ),
      GoRoute(
        path: '/blocked',
        builder: (context, state) => const BlockedScreen(),
      ),
      GoRoute(
        path: '/cart',
        pageBuilder: (context, state) =>
            openedPage(state, const Covered(child: CartScreen())),
      ),
      // CU §7.1, §7.4 «اختر على الخريطة»: answers the confirmed point.
      GoRoute(
        path: '/pin',
        builder: (context, state) =>
            PinScreen(initial: pinCameraOf(state.uri.queryParameters)),
      ),
      GoRoute(path: '/faq', builder: (context, state) => const FaqScreen()),
      // CU §13 «الشروط والخصوصية», and the pending version (CU §4.7).
      GoRoute(
        path: '/terms',
        builder: (context, state) => TermsScreen(
          check: ref.read(termsCheckProvider),
          onAccepted: () => context.canPop() ? context.pop() : context.go('/'),
        ),
      ),
      // CU §13 «الإشعارات»: the account's, so a guest signs in first.
      GoRoute(
        path: '/notifications',
        redirect: toSignIn,
        pageBuilder: (context, state) =>
            openedPage(state, const NotificationsScreen()),
      ),
      GoRoute(
        path: '/checkout',
        // It grows out of the cart's button, and stays under the sign-in and
        // the map.
        pageBuilder: (context, state) =>
            openedPage(state, const Covered(child: CheckoutScreen())),
      ),
      // CU §9.5 «أبلغ عن سعر مختلف»: signed-in customers only.
      GoRoute(
        path: '/restaurants/:id/price-report',
        redirect: toSignIn,
        builder: (context, state) =>
            PriceReportScreen(restaurantId: state.pathParameters['id']!),
      ),
      // CU §12.2 «الإبلاغ عن مشكلة»: reached from a signed-in order screen.
      GoRoute(
        path: '/orders/:id/report',
        builder: (context, state) =>
            ReportProblemScreen(orderId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/complete-profile',
        builder: (context, state) => CompleteProfileScreen(
          from: _safeFrom(state.uri.queryParameters['from']),
        ),
      ),
    ],
    errorBuilder: (context, state) => const NotFoundScreen(),
  );
  // Leaving an order while the app is blocked uncovers what is under it, and
  // the router does not look again by itself.
  void uncovered() {
    final top = placeOnTop(router);
    if (platform.status.blocks && top != null && HomeTab.isPath(top)) {
      scheduleMicrotask(() {
        if (ref.mounted) router.go('/');
      });
    }
  }

  router.routerDelegate.addListener(uncovered);
  ref.onDispose(() {
    router.routerDelegate.removeListener(uncovered);
    router.dispose();
    changes.dispose();
  });
  return router;
});
