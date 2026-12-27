import 'dart:async';

import 'package:core_api/core_api.dart';
import 'package:core_auth/core_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account/addresses.dart';
import '../api.dart';
import '../auth.dart';
import '../checkout/checkout.dart' show SavedAddress, savedAddressesProvider;
import 'last_place.dart';
import 'position.dart';

export 'last_place.dart' show AddressName;

/// How long the app waits for the phone's first position.
const locateTimeLimit = Duration(seconds: 15);

/// A pin is accurate enough for an address within this many metres (CU
/// §7.4, fixed).
const accurateMetres = 100.0;

/// The zone check's answer (CU §7.1).
enum PointCoverage { served, noRestaurants, outsideZones }

sealed class DeliveryPointState {
  const DeliveryPointState();
}

/// How the vote for a point outside the zones stands (CU §7.2).
enum PointVote { none, sending, sent, failed }

/// The place kept on the device is being read; it takes no time to speak of.
class PointRestoring extends DeliveryPointState {
  const PointRestoring();
}

/// «أين نوصل طلبك؟»: no point chosen yet.
class PointUnset extends DeliveryPointState {
  const PointUnset();
}

class PointLocating extends DeliveryPointState {
  const PointLocating({this.before = const PointUnset(), this.byPhone = true});

  /// What the customer was looking at when they asked, never another
  /// [PointLocating].
  final DeliveryPointState before;

  /// Whether the phone is asked for its position, not a chosen point checked.
  final bool byPhone;
}

/// No position, or the server did not answer the zone check.
class PointUnavailable extends DeliveryPointState {
  const PointUnavailable(this.failure);

  /// Null when the zone check failed.
  final PositionFailure? failure;
}

/// The point the customer browses with, and its zone check.
class PointChecked extends DeliveryPointState {
  const PointChecked({
    required this.point,
    required this.accuracyMetres,
    required this.coverage,
    required this.zoneName,
    this.addressId,
    this.addressName,
    this.vote = PointVote.none,
  });

  final GeoPoint point;

  /// Null for a pin set on the map or a saved address's pin.
  final double? accuracyMetres;
  final PointCoverage coverage;
  final String? zoneName;

  /// The saved address the point came from (CU §10.3 item 1).
  final String? addressId;

  /// What that address is called, when whoever chose it knew.
  final AddressName? addressName;
  final PointVote vote;

  PointChecked withVote(PointVote vote) => PointChecked(
    point: point,
    accuracyMetres: accuracyMetres,
    coverage: coverage,
    zoneName: zoneName,
    addressId: addressId,
    addressName: addressName,
    vote: vote,
  );

  PointChecked withAddress(String? id, AddressName? name) => PointChecked(
    point: point,
    accuracyMetres: accuracyMetres,
    coverage: coverage,
    zoneName: zoneName,
    addressId: id,
    addressName: name,
    vote: vote,
  );
}

/// What the customer looks at: while another place is looked for, the one
/// before it.
DeliveryPointState shownPlace(DeliveryPointState state) =>
    state is PointLocating ? state.before : state;

/// The point to browse with, or null when no restaurant serves one.
GeoPoint? servedPoint(DeliveryPointState state) => switch (shownPlace(state)) {
  PointChecked(:final point, coverage: PointCoverage.served) => point,
  _ => null,
};

/// What was asked for last, which [DeliveryPointController.retry] repeats:
/// the phone's position when [point] is null.
class _Asked {
  _Asked({this.point, this.addressId, this.addressName});

  final GeoPoint? point;

  /// Cleared when the address is deleted or its account leaves, also while
  /// the check runs.
  String? addressId;
  AddressName? addressName;
}

/// The delivery point for browsing and checkout (CU §7.1, §7.2): the
/// phone's location, a pin set on the map or a saved address's pin. The last
/// one served is kept on the device (`last_place.dart`): the next opening
/// shows it at once, and the zone check runs again behind it.
class DeliveryPointController extends Notifier<DeliveryPointState> {
  /// Each request's number: a result that finishes after a newer request
  /// started is dropped, so the point is always the last one asked for.
  int _request = 0;
  _Asked? _asked;

  /// The kept place shows, and the server has not said yet that it still
  /// serves it.
  bool _unconfirmed = false;

  /// [_asked] and [_unconfirmed] of what shows, while a choice is on its way:
  /// they return when a choice that keeps it fails or is called off.
  (_Asked?, bool)? _held;

  /// Whose account the point's saved address belongs to.
  String? _owner;

  /// An address saved here that no list has named yet.
  String? _adopted;

  /// Their addresses as read while a choice was on its way.
  List<SavedAddress>? _heard;

  @override
  DeliveryPointState build() {
    // What is kept may be of an earlier place, with an address of theirs.
    ref.listen(customerAuth.session, (before, next) {
      final was = _owner ?? _accountOf(before?.value);
      if (next.hasValue && was != null && _accountOf(next.value) != was) {
        forgetAddress();
      }
    });
    // Whoever reads the addresses, the point follows its own: it may have been
    // edited or deleted on another phone.
    ref.listen(savedAddressesProvider, weak: true, (_, next) {
      if (next case AsyncData(isLoading: false, :final value)) _follow(value);
    });
    unawaited(_restore());
    return const PointRestoring();
  }

  LastPlaceStore get _kept => ref.read(lastPlaceProvider);

  CustomerApi get _api => ref.read(coreApiProvider).getCustomerApi();

  Future<void> _restore() async {
    final request = _request;
    final kept = await _kept.read();
    final account = await _account();
    if (!_latest(request)) return;
    if (kept == null) {
      state = const PointUnset();
      return;
    }
    // Another account's address is not shown, nor kept any longer.
    final own = kept.addressId != null && kept.accountId == account;
    if (kept.addressId != null && !own) unawaited(_kept.forgetAddress());
    _owner = own ? account : null;
    _asked = _Asked(
      point: kept.point,
      addressId: own ? kept.addressId : null,
      addressName: own ? kept.addressName : null,
    );
    state = PointChecked(
      point: kept.point,
      accuracyMetres: kept.accuracyMetres,
      coverage: PointCoverage.served,
      zoneName: kept.zoneName,
      addressId: _asked!.addressId,
      addressName: _asked!.addressName,
    );
    _unconfirmed = true;
    await _confirm();
  }

  Future<String?> _account() async {
    try {
      return _accountOf(await ref.read(customerAuth.session.future));
    } on Object {
      return null;
    }
  }

  static String? _accountOf(SessionState? session) =>
      session is SignedIn ? session.accountId : null;

  bool _latest(int request) => ref.mounted && request == _request;

  /// Asks again about the kept place while it shows. An answer that it is no
  /// longer served takes its place on the screen; no answer changes nothing.
  Future<void> _confirm() async {
    final request = ++_request;
    final shown = state;
    if (shown is! PointChecked) return;
    final answer = await _answer(shown.point);
    if (!_latest(request) || answer == null) return;
    _unconfirmed = false;
    final now = state;
    if (now is! PointChecked) return;
    // The same answer changes nothing: a new state would read the home again.
    if (answer.coverage == now.coverage && answer.zoneName == now.zoneName) {
      return _keep(now);
    }
    _settle(
      PointChecked(
        point: now.point,
        accuracyMetres: now.accuracyMetres,
        coverage: answer.coverage,
        zoneName: answer.zoneName,
        addressId: now.addressId,
        addressName: now.addressName,
      ),
    );
  }

  /// «استخدم موقعي الحالي». With [keep], as for the other two ways to choose,
  /// what shows stays until there is a point, and a failure is only answered
  /// to the caller. Null when a newer choice took over.
  Future<DeliveryPointState?> useCurrentLocation({bool keep = false}) async {
    final asked = _Asked();
    final request = _ask(asked, keep: keep);
    final result = await ref
        .read(positionSourceProvider)
        .current(timeLimit: locateTimeLimit);
    if (!_latest(request)) return null;
    final fix = result.fix;
    if (fix == null) return _fail(PointUnavailable(result.failure), keep: keep);
    return _check(
      request,
      asked,
      fix.point,
      accuracyMetres: fix.accuracyMetres,
      keep: keep,
    );
  }

  /// A point the customer set on the map (CU §7.1, §7.4): exact, so no
  /// accuracy to ask about.
  Future<DeliveryPointState?> usePin(GeoPoint point, {bool keep = false}) =>
      _use(_Asked(point: point), point, keep: keep);

  /// A saved address's pin (CU §10.3 item 1: changing the address at
  /// checkout changes the point used for browsing).
  Future<DeliveryPointState?> useAddress(
    String addressId,
    GeoPoint point, {
    AddressName? name,
    bool keep = false,
  }) => _use(
    _Asked(point: point, addressId: addressId, addressName: name),
    point,
    keep: keep,
  );

  Future<DeliveryPointState?> _use(
    _Asked asked,
    GeoPoint point, {
    bool keep = false,
  }) => _check(_ask(asked, keep: keep), asked, point, keep: keep);

  /// The customer left before a choice that kept what shows had its answer: it
  /// changes nothing any more.
  void callOff() {
    if (_held == null || state is PointLocating) return;
    ++_request;
    _giveBack();
    if (_unconfirmed) unawaited(_confirm());
  }

  void _giveBack() {
    if (_held case (final asked, final unconfirmed)) {
      _asked = asked;
      _unconfirmed = unconfirmed;
      _held = null;
      if (_heard case final heard?) _follow(heard);
    }
  }

  /// The zone check failed (no connection, CU §4.5): pull to refresh and
  /// the app's return to the foreground ask the last request again, and ask
  /// about the kept place until the server has answered.
  Future<void> retry() async {
    final asked = _asked;
    if (asked == null) return;
    if (_unconfirmed) return _confirm();
    if (state case PointUnavailable(failure: null)) {
      await switch (asked.point) {
        null => useCurrentLocation(),
        final point => _use(asked, point),
      };
    }
  }

  /// «احفظ هذا العنوان» saved [point] as [addressId]: the point is now that
  /// address, so a retry never saves it twice. Another one chosen meanwhile
  /// is not.
  void adoptAddress(String addressId, GeoPoint point, {AddressName? name}) {
    final checked = state;
    if (checked is! PointChecked || checked.point != point) return;
    _owner = _accountOf(ref.read(customerAuth.session).value);
    _adopted = addressId;
    _asked = _Asked(
      point: checked.point,
      addressId: addressId,
      addressName: name,
    );
    state = PointChecked(
      point: checked.point,
      accuracyMetres: checked.accuracyMetres,
      coverage: checked.coverage,
      zoneName: checked.zoneName,
      addressId: addressId,
      addressName: name,
    );
    _keep(state as PointChecked);
  }

  /// The saved address [id] was deleted (CU §7.3), or, without one, its
  /// account left the phone: a point that came from it stays, as an unsaved
  /// address.
  void forgetAddress([String? id]) {
    bool gone(String? of) => of != null && (id == null || of == id);
    for (final asked in [?_asked, ?_held?.$1]) {
      if (gone(asked.addressId)) {
        asked
          ..addressId = null
          ..addressName = null;
      }
    }
    if (id == null) _owner = null;
    unawaited(
      _kept.changeAddress(
        (kept) => gone(kept.addressId) ? kept.withoutAddress : kept,
      ),
    );
    switch (state) {
      case final PointChecked checked when gone(checked.addressId):
        state = checked.withAddress(null, null);
      case PointLocating(before: final PointChecked before, :final byPhone)
          when gone(before.addressId):
        state = PointLocating(
          before: before.withAddress(null, null),
          byPhone: byPhone,
        );
      default:
    }
  }

  /// The saved address [id] has this pin and name now: a point that came from
  /// it moves with it, and is checked there behind what shows.
  Future<void> followAddress(String id, GeoPoint pin, AddressName name) async {
    unawaited(
      _kept.changeAddress(
        (kept) => kept.addressId == id ? kept.following(pin, name) : kept,
      ),
    );
    final shown = state;
    // A choice on its way is newer than the address's change.
    if (shown is! PointChecked || shown.addressId != id || _held != null) {
      return;
    }
    if (pin.metresTo(shown.point) > samePinMetres) {
      _asked = _Asked(point: pin, addressId: id, addressName: name);
      state = PointChecked(
        point: pin,
        accuracyMetres: null,
        coverage: shown.coverage,
        zoneName: shown.zoneName,
        addressId: id,
        addressName: name,
      );
      _unconfirmed = true;
      await _confirm();
    } else if (name != shown.addressName) {
      _asked?.addressName = name;
      state = shown.withAddress(id, name);
    }
  }

  void _follow(List<SavedAddress> saved) {
    _heard = _held == null ? null : saved;
    final ids = {for (final address in saved) address.id};
    if (ids.contains(_adopted)) _adopted = null;
    final account = _accountOf(ref.read(customerAuth.session).value);
    unawaited(
      _kept.changeAddress(
        (kept) =>
            kept.accountId != account ||
                ids.contains(kept.addressId) ||
                kept.addressId == _adopted
            ? kept
            : kept.withoutAddress,
      ),
    );
    if (state case PointChecked(
      :final addressId?,
    ) when !ids.contains(addressId) && addressId != _adopted) {
      forgetAddress(addressId);
    }
    for (final address in saved) {
      unawaited(followAddress(address.id, pinOf(address), nameOf(address)));
    }
  }

  /// Takes the number of a new request.
  int _ask(_Asked asked, {required bool keep}) {
    _held ??= (_asked, _unconfirmed);
    _asked = asked;
    _unconfirmed = false;
    if (asked.addressId != null) {
      _owner = _accountOf(ref.read(customerAuth.session).value);
    }
    if (keep) {
      // It takes the place of a choice that was not to keep what shows.
      if (state case PointLocating(:final before)) state = before;
    } else {
      state = PointLocating(
        before: switch (state) {
          PointLocating(:final before) => before,
          PointRestoring() => const PointUnset(),
          final other => other,
        },
        byPhone: asked.point == null,
      );
    }
    return ++_request;
  }

  DeliveryPointState _fail(PointUnavailable failure, {required bool keep}) {
    if (keep) {
      _giveBack();
      // The server did not fail: what shows is asked about again.
      if (_unconfirmed && failure.failure != null) unawaited(_confirm());
    } else {
      _held = null;
      _heard = null;
      state = failure;
    }
    return failure;
  }

  Future<DeliveryPointState?> _check(
    int request,
    _Asked asked,
    GeoPoint point, {
    double? accuracyMetres,
    bool keep = false,
  }) async {
    final answer = await _answer(point);
    if (!_latest(request)) return null;
    if (answer == null) return _fail(const PointUnavailable(null), keep: keep);
    final checked = PointChecked(
      point: point,
      accuracyMetres: accuracyMetres,
      coverage: answer.coverage,
      zoneName: answer.zoneName,
      addressId: asked.addressId,
      addressName: asked.addressName,
    );
    _settle(checked);
    return checked;
  }

  void _settle(PointChecked checked) {
    _held = null;
    _heard = null;
    if (checked.addressId == null) _owner = null;
    state = checked;
    if (checked.coverage == PointCoverage.served) {
      _keep(checked);
    } else {
      unawaited(_kept.drop(checked.point));
    }
  }

  void _keep(PointChecked place) {
    if (place.coverage != PointCoverage.served) return;
    unawaited(
      _kept.keep(
        LastPlace(
          point: place.point,
          accuracyMetres: place.accuracyMetres,
          zoneName: place.zoneName,
          addressId: place.addressId,
          addressName: place.addressName,
          accountId: _owner,
        ),
      ),
    );
  }

  /// The zone check (CU §7.1), or null when the server gave none.
  Future<({PointCoverage coverage, String? zoneName})?> _answer(
    GeoPoint point,
  ) async {
    try {
      final answer = (await _api.customerProfileLocation(
        latitude: '${point.latitude}',
        longitude: '${point.longitude}',
      )).data!;
      return (
        coverage: switch (answer.state) {
          CustomerLocationDtoOutputStateEnum.served => PointCoverage.served,
          CustomerLocationDtoOutputStateEnum.noRestaurants =>
            PointCoverage.noRestaurants,
          _ => PointCoverage.outsideZones,
        },
        zoneName: answer.zone?.name,
      );
    } on Object {
      return null;
    }
  }

  /// «صوّت لمنطقتك» (CU §7.2): once per point and device, which the server
  /// keeps; a repeat is thanked the same way.
  Future<void> vote() async {
    final checked = state;
    if (checked is! PointChecked ||
        checked.vote == PointVote.sending ||
        checked.vote == PointVote.sent) {
      return;
    }
    final sending = checked.withVote(PointVote.sending);
    state = sending;
    PointVote vote;
    try {
      final deviceId = await ref.read(customerAuth.session.notifier).deviceId();
      await _api.customerProfileVote(
        customerZoneVoteDto: CustomerZoneVoteDto(
          (b) => b
            ..deviceId = deviceId
            ..location.latitude = checked.point.latitude
            ..location.longitude = checked.point.longitude,
        ),
      );
      vote = PointVote.sent;
    } on Object {
      vote = PointVote.failed;
    }
    // The address may have been forgotten meanwhile; another point is not
    // the one voted for.
    if (state case final PointChecked now
        when now.vote == PointVote.sending && now.point == checked.point) {
      state = now.withVote(vote);
    }
  }
}

final deliveryPointProvider =
    NotifierProvider<DeliveryPointController, DeliveryPointState>(
      DeliveryPointController.new,
    );
