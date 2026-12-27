import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account/addresses_screen.dart';
import '../auth.dart';
import '../browsing/browsing.dart';
import '../checkout/checkout.dart';
import '../location/delivery_point.dart';
import '../location/position.dart';

/// What «الرئيسية» shows (CU §7.1, §7.2, §8.1).
sealed class HomeShows {
  const HomeShows();
}

/// The place kept on the phone is being read.
class HomeWaits extends HomeShows {
  const HomeWaits();
}

/// The restaurants, live or as last kept (CU §4.5).
class HomeOpens extends HomeShows {
  const HomeOpens();
}

/// Something is needed from the customer first.
class HomeAsks extends HomeShows {
  const HomeAsks(this.ask, {this.busy, this.vote = PointVote.none});

  final Ask ask;

  /// What they pressed and is on its way.
  final AskWay? busy;
  final PointVote vote;
}

enum Ask {
  /// «أين نوصل طلبك؟».
  first,

  /// No permission; the phone asks for it again.
  denied,

  /// No permission, and only the phone's settings give it.
  blocked,

  /// The phone's location service is off.
  serviceOff,

  /// The phone gave no position.
  noPosition,

  /// The server did not answer the zone check, and no home is kept.
  noAnswer,

  /// The place is known, and its restaurants did not come.
  noHome,

  /// Outside every zone (CU §7.2).
  outside,

  /// Inside a zone, and no restaurant delivers there.
  noRestaurants;

  /// Whether the place has a name to show over it.
  bool get hasPlace => index >= noHome.index;
}

/// A way out of a question.
enum AskWay { here, map, reload }

final homeShowsProvider =
    NotifierProvider.autoDispose<HomeShowsNotifier, HomeShows>(
      HomeShowsNotifier.new,
    );

class HomeShowsNotifier extends Notifier<HomeShows> {
  /// What it showed last.
  HomeShows? _last;

  @override
  HomeShows build() => _last = _shows(ref, _last);
}

HomeShows _shows(Ref ref, HomeShows? last) {
  final state = ref.watch(deliveryPointProvider);
  final busy = switch (state) {
    PointLocating(byPhone: true) => AskWay.here,
    PointLocating() => AskWay.map,
    _ => null,
  };
  switch (shownPlace(state)) {
    case PointRestoring() when busy == null:
      return const HomeWaits();
    case PointRestoring() || PointUnset() || PointLocating():
      return HomeAsks(Ask.first, busy: busy);
    // CU §4.5: the last kept home at its point, offline (owner decision
    // 2026-11-21).
    case PointUnavailable(failure: null):
      return switch (ref.watch(homeHereProvider)) {
        AsyncValue(value: HomeView(offline: true)) => const HomeOpens(),
        AsyncLoading(hasValue: false) => const HomeWaits(),
        _ => HomeAsks(Ask.noAnswer, busy: busy == null ? null : AskWay.reload),
      };
    case PointUnavailable(:final failure?):
      return HomeAsks(switch (failure) {
        PositionFailure.denied => Ask.denied,
        PositionFailure.blocked => Ask.blocked,
        PositionFailure.serviceOff => Ask.serviceOff,
        PositionFailure.failed => Ask.noPosition,
      }, busy: busy);
    case PointChecked(coverage: PointCoverage.served):
      // An answer with an error is one also over the list read before it.
      final home = ref.watch(homeHereProvider);
      final reads = ref.watch(homeProvider.select((home) => home.isLoading));
      if (home.hasError) {
        return HomeAsks(Ask.noHome, busy: reads ? AskWay.reload : null);
      }
      // Asked for again, the kept list comes first: it would show for a moment
      // and go when the server fails again.
      return last is HomeAsks &&
              last.ask == Ask.noHome &&
              (home.value?.pending ?? false)
          ? const HomeAsks(Ask.noHome, busy: AskWay.reload)
          : const HomeOpens();
    case PointChecked(coverage: PointCoverage.noRestaurants):
      return HomeAsks(Ask.noRestaurants, busy: busy);
    case PointChecked(:final vote):
      return HomeAsks(Ask.outside, busy: busy, vote: vote);
  }
}

/// The name of the place that shows: its saved address and its
/// neighbourhood, or what it is outside every zone.
String placeName(AppLocalizations l10n, PointChecked place) {
  final zone = place.zoneName;
  final address = switch (place.addressName) {
    final name? => addressNameText(l10n, name),
    null => null,
  };
  if (address != null || zone != null) {
    return [?address, ?zone].join(l10n.customerPlaceJoin);
  }
  return place.accuracyMetres == null
      ? l10n.customerChosenPoint
      : l10n.customerHere;
}

/// Whether the customer is signed in.
final signedInProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(
    customerAuth.session.select((session) => session.value is SignedIn),
  ),
);

/// Whether the customer has an address to choose; false for a guest and until
/// the addresses are read.
final hasAddressesProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(signedInProvider) &&
      (ref.watch(savedAddressesProvider).value?.isNotEmpty ?? false),
);

/// Opens the phone's own setting for a [PositionFailure], and tries again once
/// when the customer is back from it.
class PhoneSetting {
  PhoneSetting() {
    _app = AppLifecycleListener(onResume: _back);
  }

  late final AppLifecycleListener _app;
  VoidCallback? _again;

  Future<void> open(
    PositionSource source,
    PositionFailure failure,
    VoidCallback again,
  ) async {
    _again = again;
    // Nothing opened, so there is nothing to come back from.
    if (!await source.openSettings(failure)) _back();
  }

  void _back() {
    final again = _again;
    _again = null;
    again?.call();
  }

  void dispose() {
    _again = null;
    _app.dispose();
  }
}
