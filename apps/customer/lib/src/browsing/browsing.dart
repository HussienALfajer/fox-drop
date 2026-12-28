import 'package:core_api/core_api.dart';
import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../auth.dart';
import '../home/parts.dart' show fromLeft;
import '../location/delivery_point.dart';
import '../location/position.dart';
import 'browse_cache.dart';
import 'categories.dart';
import 'favourites.dart';

export 'browse_cache.dart' show Browsed;

/// The browsing point, or null before the zone check found one. The list
/// and the page also follow the account, since an admin test account sees
/// the restaurants in test mode (AP §9.8) and a session ended elsewhere must
/// read them again as a guest.
GeoPoint? browsingPoint(Ref ref) {
  ref.watch(
    customerAuth.session.select(
      (session) => switch (session.value) {
        SignedIn(:final accountId) => accountId,
        _ => null,
      },
    ),
  );
  return ref.watch(deliveryPointProvider.select(servedPoint));
}

typedef RestaurantCard = CustomerRestaurantListDtoOutputRestaurantsInner;

typedef HomeSection = CustomerRestaurantListDtoOutputSectionsInner;
typedef HomeSectionKind = CustomerRestaurantListDtoOutputSectionsInnerKindEnum;

typedef HomeBanner = CustomerRestaurantListDtoOutputBannersInner;
typedef HomeBannerTarget =
    CustomerRestaurantListDtoOutputBannersInnerTargetEnum;

/// The home (CU §8.1, slice 2.27b): every card for the point in the list's
/// order, and the sections the panel shows, in its order, each naming its
/// cards, and the banners in the panel's order (slice 2.27c).
class HomeView {
  const HomeView({
    required this.restaurants,
    required this.sections,
    this.banners = const [],
    this.offline = false,
    this.pending = false,
    this.accountId,
    this.point,
  });

  final List<RestaurantCard> restaurants;
  final List<HomeSection> sections;
  final List<HomeBanner> banners;

  /// Shown from the last kept read while the server cannot be reached (CU
  /// §4.5): «لا يوجد اتصال بالإنترنت» over it.
  final bool offline;

  /// The kept read, shown while the live read runs.
  final bool pending;

  /// Whose read it is, and for which place.
  final String? accountId;
  final GeoPoint? point;

  static const empty = HomeView(restaurants: [], sections: []);

  /// A section's cards in the section's order.
  List<RestaurantCard> cardsOf(HomeSection section) =>
      _cards(section.restaurantIds);

  /// A banner's list of restaurants in its order (open first, closed last).
  List<RestaurantCard> cardsOfBanner(HomeBanner banner) =>
      _cards(banner.restaurantIds);

  /// The first section of [kind] under [title]: the built-in ones have none.
  HomeSection? sectionOf(String kind, String? title) => sections
      .where((section) => section.kind.name == kind && section.title == title)
      .firstOrNull;

  /// The restaurants of «العروض», when the panel shows it.
  Set<String> get offers => {
    for (final section in sections)
      if (section.kind == HomeSectionKind.offers) ...section.restaurantIds,
  };

  /// Those of [filters] that are shown: «عروض» goes with its section.
  Set<HomeFilter> shown(Set<HomeFilter> filters) =>
      offers.isEmpty ? filters.difference(const {HomeFilter.offers}) : filters;

  /// The restaurants of [category] (every one when null) that pass the shown
  /// ones of [filters], in the server's order (CU §8.2): a filter never
  /// reorders.
  List<RestaurantCard> list(String? category, Set<HomeFilter> filters) => [
    for (final card in restaurants)
      if ((category == null ||
              card.categories.any((each) => each?.id == category)) &&
          shown(filters).every(
            (filter) => switch (filter) {
              // Busy and paused restaurants take no orders (CU §9.2).
              HomeFilter.open => RestaurantState.ofCard(card.state).takesOrders,
              HomeFilter.free => card.deliveryFee?.free ?? false,
              HomeFilter.offers => offers.contains(card.id),
            },
          ))
        card,
  ];

  HomeBanner? bannerById(String id) =>
      banners.where((banner) => banner.id == id).firstOrNull;

  List<RestaurantCard> _cards(Iterable<String> ids) {
    final byId = {for (final card in restaurants) card.id: card};
    return [for (final id in ids) ?byId[id]];
  }
}

/// Where a banner's tap goes (CU §8.1): the restaurant's page, the banner's own
/// list under its title, or «أكوادي» on its code; null for a category, which
/// filters the home in place.
String? bannerPath(HomeBanner banner) => switch (banner.target) {
  HomeBannerTarget.restaurant => '/restaurants/${banner.restaurantIds.first}',
  HomeBannerTarget.category => null,
  HomeBannerTarget.code => Uri(
    path: '/codes',
    queryParameters: {'code': banner.code},
  ).toString(),
  _ => '/banners/${banner.id}',
};

/// CU §8.1: the home's cards and sections for the point. Pull to refresh
/// reads it again. CU §4.5: the last good read is kept and shown first, and
/// offline (`browse_cache.dart`).
final homeProvider = StreamProvider.autoDispose<HomeView>((ref) async* {
  // Disposed before its first turn.
  if (!ref.mounted) return;
  final account = browsingAccount(ref);
  final api = ref.watch(coreApiProvider).getCustomerApi();
  final place = await browsingPlace(ref);
  if (!ref.mounted) return;
  if (place == null) {
    yield HomeView(
      restaurants: const [],
      sections: const [],
      accountId: account,
    );
    return;
  }
  final point = place.point;
  final answers = browse<CustomerRestaurantListDtoOutput>(
    ref,
    key: browseHomeKey,
    accountId: account,
    point: point,
    offline: place.offline,
    read: () async => (await api.customerBrowsingList(
      latitude: '${point.latitude}',
      longitude: '${point.longitude}',
      home: 'true',
    )).data!,
    encode: (body) => standardSerializers.serializeWith(
      CustomerRestaurantListDtoOutput.serializer,
      body,
    ),
    decode: (json) => standardSerializers.deserializeWith(
      CustomerRestaurantListDtoOutput.serializer,
      json,
    )!,
    seen: (body, since) =>
        heartsRead(ref, body.restaurants.map((card) => card.id), since),
  );
  await for (final answer in answers) {
    final data = answer.body;
    yield HomeView(
      restaurants: data.restaurants.toList(),
      sections: data.sections?.toList() ?? const [],
      banners: data.banners?.toList() ?? const [],
      offline: answer.offline,
      pending: answer.pending,
      accountId: account,
      point: point,
    );
  }
});

/// [homeProvider] for the place and the account that show now. A provider that
/// reads again keeps its last value, also when the new read fails; after a
/// change of the place that is another place's restaurants, with its fees, so
/// it counts as none.
final homeHereProvider = Provider.autoDispose<AsyncValue<HomeView>>((ref) {
  final home = ref.watch(homeProvider);
  final view = home.value;
  if (view == null) return home;
  final account = browsingAccount(ref);
  final point = ref.watch(deliveryPointProvider.select(servedPoint));
  // Without a checked place, the kept home at its own point (CU §4.5).
  if (view.accountId == account && (point == null || view.point == point)) {
    return home;
  }
  return switch (home) {
    // The last place's failure is not this one's either.
    AsyncError(:final error, :final stackTrace) => AsyncError(
      error,
      stackTrace,
    ),
    _ => const AsyncLoading(),
  };
});

/// A card's or a page's categories (AP §9.13), as one line.
String? categoriesText(AppLocalizations l10n, Iterable<String> names) =>
    names.isEmpty ? null : names.join(l10n.listSeparator);

typedef RestaurantPage = CustomerRestaurantPageDtoOutput;
typedef MenuCategory = CustomerRestaurantPageDtoOutputMenuInner;
typedef MenuWindow = CustomerRestaurantPageDtoOutputMenuInnerWindow;

/// A restaurant's page and menu for the point (CU §9.1–9.3), or null with
/// no point. CU §4.5: the last [browseCachePages] pages read are kept and
/// shown first, and offline (`browse_cache.dart`).
final restaurantPageProvider = StreamProvider.autoDispose
    .family<Browsed<RestaurantPage>?, String>((ref, id) async* {
      // Disposed before its first turn.
      if (!ref.mounted) return;
      final account = browsingAccount(ref);
      final api = ref.watch(coreApiProvider).getCustomerApi();
      final place = await browsingPlace(ref);
      if (!ref.mounted) return;
      if (place == null) {
        yield null;
        return;
      }
      final point = place.point;
      yield* browse<RestaurantPage>(
        ref,
        key: browsePageKey(id),
        accountId: account,
        point: point,
        offline: place.offline,
        read: () async => (await api.customerBrowsingPage(
          restaurantId: id,
          latitude: '${point.latitude}',
          longitude: '${point.longitude}',
        )).data!,
        encode: (body) =>
            standardSerializers.serializeWith(RestaurantPage.serializer, body),
        decode: (json) => standardSerializers.deserializeWith(
          RestaurantPage.serializer,
          json,
        )!,
        seen: (body, since) => heartsRead(ref, [body.id], since),
        save: (cache, entry) => cache.writePage(id, entry),
      );
    });

/// The restaurant's state as the list and the page give it.
class RestaurantState {
  const RestaurantState({
    required this.state,
    required this.busyMode,
    required this.until,
    required this.opensAt,
    required this.message,
  });

  factory RestaurantState.ofCard(
    CustomerRestaurantListDtoOutputRestaurantsInnerState s,
  ) => RestaurantState(
    state: s.state.name,
    busyMode: s.busyMode,
    until: s.until,
    opensAt: s.opensAt,
    message: s.message,
  );

  factory RestaurantState.ofQuote(CustomerQuoteDtoOutputRestaurant s) =>
      RestaurantState(
        state: s.state.name,
        busyMode: s.busyMode,
        until: s.until,
        opensAt: s.opensAt,
        message: s.message,
      );

  factory RestaurantState.ofPage(RestaurantPage page) => RestaurantState(
    state: page.state.state.name,
    busyMode: page.state.busyMode,
    until: page.state.until,
    opensAt: page.state.opensAt,
    message: page.state.message,
  );

  /// The same without the restaurant's or the team's own words.
  RestaurantState get withoutMessage => RestaurantState(
    state: state,
    busyMode: busyMode,
    until: until,
    opensAt: opensAt,
    message: null,
  );

  /// `open`, `busy`, `paused`, `closed` or `holiday` (RA §7.1).
  final String state;
  final bool busyMode;
  final DateTime? until;
  final DateTime? opensAt;

  /// The holiday's or operations' message (AP §9.6.5).
  final String? message;

  /// Items can go in the cart only while it is open (CU §9.2).
  bool get takesOrders => state == 'open';
}

/// The state's message of CU §9.2, or null while open without busy mode.
String? restaurantStateText(
  AppLocalizations l10n,
  RestaurantState s,
  DateTime now,
) {
  final extra = s.message == null ? '' : '\n${s.message}';
  final until = s.until;
  final opensAt = s.opensAt;
  return switch (s.state) {
    'open' => s.busyMode ? l10n.customerRestaurantBusyMode : null,
    'busy' => l10n.customerRestaurantBusy,
    'paused' =>
      (until == null
              ? l10n.customerRestaurantPausedSoon
              : l10n.customerRestaurantPausedFor(
                  l10n.durationMinutes(_minutesUntil(now, until)),
                )) +
          extra,
    'holiday' =>
      (until == null
              ? l10n.customerRestaurantClosed
              : l10n.customerRestaurantClosedUntil(l10n.formatDate(until))) +
          extra,
    _ =>
      opensAt == null
          ? l10n.customerRestaurantClosed
          : l10n.customerRestaurantOpensAt(
              l10n.weekdayOf(opensAt),
              l10n.formatTime(opensAt),
            ),
  };
}

/// Why nothing can be ordered from the restaurant's page now, or null (CU
/// §9.2): it takes no orders, or does not deliver here. Its menu stays open for
/// reading.
String? restaurantBlock(
  AppLocalizations l10n,
  RestaurantPage page,
  DateTime now,
) {
  // The team's own words stand on the restaurant's page.
  final state = RestaurantState.ofPage(page).withoutMessage;
  if (!state.takesOrders) return restaurantStateText(l10n, state, now);
  return page.deliversHere ? null : l10n.customerNotCovered;
}

/// Why [item] cannot be ordered now, or null (CU §9.3); [window] is its
/// category's.
String? itemBlock(
  AppLocalizations l10n,
  CustomerRestaurantPageDtoOutputMenuInnerItemsInner item,
  CustomerRestaurantPageDtoOutputMenuInnerWindow? window,
) => item.available
    ? null
    : switch (item.unavailableReason?.name) {
        'tomorrow' => l10n.customerAvailableTomorrow,
        'window' when window != null => l10n.customerAvailableFrom(
          l10n.formatMinuteOfDay(window.startsAt),
        ),
        _ => l10n.customerUnavailable,
      };

/// A card's badge (CU §8.2), or null while open.
String? restaurantBadge(
  AppLocalizations l10n,
  RestaurantState s,
  DateTime now,
) => switch (s.state) {
  'open' => null,
  'busy' => l10n.customerBadgeBusy,
  'paused' => l10n.customerBadgePaused,
  _ => restaurantStateText(l10n, s, now),
};

int _minutesUntil(DateTime now, DateTime until) {
  final seconds = until.difference(now).inSeconds;
  return seconds <= 0 ? 1 : (seconds + 59) ~/ 60;
}

/// «30–40 د» (CU §8.4).
String estimateText(AppLocalizations l10n, int fromMin, int toMin) => l10n
    .customerEstimate(fromMin, toMin)
    .replaceFirst('$fromMin–$toMin', fromLeft('$fromMin–$toMin'));
