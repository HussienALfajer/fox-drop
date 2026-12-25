import 'package:core_storage/core_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_scope.dart';
import 'phone_rules.dart';

const _lastCountryKey = 'sign_in.country';

/// The country (ISO) of the last number a code was sent to on this device,
/// or null: the phone field starts with it, and the country picker lists it
/// after Syria and Turkey (CU §5.2 item 1). Not a secret, and no part of the
/// session, so it outlives a sign-out.
class LastCountry extends AsyncNotifier<String?> {
  LastCountry(this._scope);

  final AuthScope _scope;

  @override
  Future<String?> build() async {
    try {
      final stored = await _store.read(_lastCountryKey);
      return stored != null && foxCallingCode(stored) != null ? stored : null;
    } on Object {
      // A store that cannot be read holds no country.
      return null;
    }
  }

  DeviceStore get _store => ref.read(_scope.device);

  /// A code was sent to a number of [country]. Never fails: the next sign-in
  /// starts with another country at worst.
  Future<void> use(String country) async {
    try {
      await future;
      if (!ref.mounted) return;
      state = AsyncData(country);
      await _store.write(_lastCountryKey, country);
    } on Object {
      // Kept until the app closes.
    }
  }
}
