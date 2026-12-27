import 'dart:convert';

import 'package:core_storage/core_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../device.dart';
import 'position.dart';

const lastPlaceKey = 'last_place';

/// The server rounds a pin it keeps: within this it is the same pin.
const samePinMetres = 1.0;

/// What a saved address is called (CU §7.3): the API's `home`, `work` or
/// `other`, the last with its own name.
typedef AddressName = ({String label, String? custom});

/// The last place that was served (CU §7.1), kept on the device so the next
/// opening asks nothing. The address belongs to [accountId]: nobody else on
/// the phone sees it or its name, while the point stays for everyone.
class LastPlace {
  const LastPlace({
    required this.point,
    required this.accuracyMetres,
    required this.zoneName,
    this.addressId,
    this.addressName,
    this.accountId,
  });

  final GeoPoint point;

  /// Null for a point that is exact: a pin, or a saved address's.
  final double? accuracyMetres;
  final String? zoneName;
  final String? addressId;
  final AddressName? addressName;
  final String? accountId;

  /// Its address has another pin or name. A pin that moved is in a zone the
  /// next check names.
  LastPlace following(GeoPoint pin, AddressName name) {
    final moved = pin.metresTo(point) > samePinMetres;
    if (!moved && name == addressName) return this;
    return LastPlace(
      point: moved ? pin : point,
      accuracyMetres: moved ? null : accuracyMetres,
      zoneName: moved ? null : zoneName,
      addressId: addressId,
      addressName: name,
      accountId: accountId,
    );
  }

  LastPlace get withoutAddress => LastPlace(
    point: point,
    accuracyMetres: accuracyMetres,
    zoneName: zoneName,
  );

  String encode() => jsonEncode({
    'point': [point.latitude, point.longitude],
    'accuracyMetres': accuracyMetres,
    'zoneName': zoneName,
    if (addressId != null) ...{
      'addressId': addressId,
      'addressLabel': addressName?.label,
      'addressCustom': addressName?.custom,
      'accountId': accountId,
    },
  });

  /// Null for a value this version cannot read, as if there were none.
  static LastPlace? decode(String? value) {
    if (value == null) return null;
    try {
      final json = jsonDecode(value) as Map<String, Object?>;
      final point = json['point']! as List<Object?>;
      final latitude = (point[0]! as num).toDouble();
      final longitude = (point[1]! as num).toDouble();
      if (latitude.abs() > 90 || longitude.abs() > 180) return null;
      final label = json['addressLabel'] as String?;
      return LastPlace(
        point: GeoPoint(latitude, longitude),
        accuracyMetres: (json['accuracyMetres'] as num?)?.toDouble(),
        zoneName: json['zoneName'] as String?,
        addressId: json['addressId'] as String?,
        addressName: label == null
            ? null
            : (label: label, custom: json['addressCustom'] as String?),
        accountId: json['accountId'] as String?,
      );
    } on Object {
      return null;
    }
  }
}

/// The last place in the device store. Its writes follow one another, so the
/// last one asked for is the one that stays. A store that fails costs the next
/// opening a question, never this one.
class LastPlaceStore {
  LastPlaceStore(this._store);

  final DeviceStore _store;
  Future<void> _writes = Future.value();

  Future<LastPlace?> read() async {
    try {
      return LastPlace.decode(await _store.read(lastPlaceKey));
    } on Object {
      return null;
    }
  }

  Future<void> keep(LastPlace place) =>
      _next(() => _store.write(lastPlaceKey, place.encode()));

  /// The server no longer serves [point]: it is not the place to open on.
  Future<void> drop(GeoPoint point) => _next(() async {
    if ((await read())?.point == point) await _store.delete(lastPlaceKey);
  });

  /// Its account is no longer the one here.
  Future<void> forgetAddress() => changeAddress((kept) => kept.withoutAddress);

  /// What became of the address it came from; nothing without one.
  Future<void> changeAddress(LastPlace Function(LastPlace kept) change) =>
      _next(() async {
        final kept = await read();
        if (kept?.addressId == null) return;
        final next = change(kept!);
        if (identical(next, kept)) return;
        await _store.write(lastPlaceKey, next.encode());
      });

  Future<void> _next(Future<void> Function() write) =>
      _writes = _writes.then((_) => write()).catchError((Object _) {});
}

final lastPlaceProvider = Provider<LastPlaceStore>(
  (ref) => LastPlaceStore(ref.watch(deviceStoreProvider)),
);
