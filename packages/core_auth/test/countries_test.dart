import 'package:core_auth/core_auth.dart';
import 'package:core_auth/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 12, 25, 12);

/// A store that answers nothing, such as one the platform cannot open.
class _BrokenStore implements DeviceStore {
  @override
  Future<String?> read(String key) => throw StateError('unreadable');

  @override
  Future<void> write(String key, String value) => throw StateError('full');

  @override
  Future<void> delete(String key) => throw StateError('unreadable');
}

/// The customer's sign-in on this device: [store] and [secure] outlive one
/// container, as they outlive the app's run.
class _Run {
  _Run(this.store, {String? given, MemorySecureStore? secure})
    : secure = secure ?? MemorySecureStore() {
    scope = AuthScope(
      party: (ref) => CustomerAuth(server.client()),
      clock: () => _now,
    );
    container = appContainer(
      overrides: [
        scope.store.overrideWithValue(this.secure),
        scope.device.overrideWithValue(store),
        scope.defaultCountry.overrideWith((ref) => ref.watch(_given)),
      ],
    );
    container.read(_given.notifier).set(given);
    container.listen(scope.signIn, (previous, next) {});
  }

  final server = FakeServer();
  final DeviceStore store;
  final MemorySecureStore secure;
  late final AuthScope scope;
  late final ProviderContainer container;

  SignInController get controller => container.read(scope.signIn.notifier);

  String get country => container.read(scope.signIn).country;

  /// The stored country was read.
  Future<void> ready() async {
    await container.read(scope.lastCountry.future);
    await container.pump();
  }
}

/// The country of the selected point's city, which may arrive late.
class _Given extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? country) => state = country;
}

final _given = NotifierProvider<_Given, String?>(_Given.new);

void main() {
  _Run run(DeviceStore store, {String? given, MemorySecureStore? secure}) {
    final made = _Run(store, given: given, secure: secure);
    addTearDown(made.container.dispose);
    return made;
  }

  Future<void> sendCode(_Run r, String number) async {
    r.server.on('/v1/customer/auth/code', [
      FakeAnswer(200, {
        'channel': 'whatsapp',
        'resendAfterSec': 60,
        'expiresAt': _now.add(const Duration(minutes: 5)).toIso8601String(),
      }),
    ]);
    r.controller.typePhone(number);
    await r.controller.requestCode();
    // The country is stored beside the code step, never awaited by it.
    await pumpEventQueue();
  }

  group('the starting country (CU §5.2 item 1)', () {
    test('is Syria with nothing stored and nothing given', () async {
      final r = run(MemoryDeviceStore());
      expect(r.country, 'SY');
      await r.ready();
      expect(r.country, 'SY');
    });

    test('is the one the app was given, before Syria', () async {
      final r = run(MemoryDeviceStore(), given: 'TR');
      await r.ready();
      expect(r.country, 'TR');
    });

    test('is the last one used, before the one given', () async {
      final store = MemoryDeviceStore();
      final first = run(store);
      await sendCode(first, '+49 151 23456789');

      final second = run(store, given: 'TR');
      await second.ready();
      expect(second.country, 'DE');
      expect(second.container.read(second.scope.lastCountry).value, 'DE');
    });

    test('follows one given late, while nothing was typed', () async {
      final r = run(MemoryDeviceStore());
      await r.ready();
      expect(r.country, 'SY');
      r.container.read(_given.notifier).set('TR');
      await r.container.pump();
      expect(r.country, 'TR');
    });

    test('never moves under a number being typed or a picked one', () async {
      final typing = run(MemoryDeviceStore());
      await typing.ready();
      typing.controller.typePhone('09');
      typing.container.read(_given.notifier).set('TR');
      await typing.container.pump();
      expect(typing.country, 'SY');

      final picked = run(MemoryDeviceStore());
      await picked.ready();
      picked.controller.selectCountry('LB');
      picked.container.read(_given.notifier).set('TR');
      await picked.container.pump();
      expect(picked.country, 'LB');
    });
  });

  group('the last country used', () {
    test('is kept when a code is sent, not when a number is typed', () async {
      final store = MemoryDeviceStore();
      final r = run(store);
      await r.ready();
      r.controller.typePhone('+49 151 23456789');
      r.controller.selectCountry('LB');
      await r.container.pump();
      expect(store.values, isEmpty);
      await sendCode(r, '+90 532 123 4567');
      expect(store.values.values, ['TR']);
    });

    test('outlives a sign-out', () async {
      final store = MemoryDeviceStore();
      final secure = MemorySecureStore();
      final r = run(store, secure: secure);
      await sendCode(r, '+90 532 123 4567');
      r.server.on('/v1/customer/auth/sign-in', [
        FakeAnswer(200, {
          'accountId': '00000000-0000-4000-8000-000000000001',
          'newAccount': false,
          ...tokens('1', _now.add(const Duration(minutes: 15))),
        }),
      ]);
      await r.controller.submitCode('123456');
      expect(secure.values, contains('session'));
      r.server.on('/v1/customer/auth/sign-out', [const FakeAnswer(204)]);
      await r.container.read(r.scope.session.notifier).signOut();
      expect(secure.values, isNot(contains('session')));

      final again = run(store, secure: secure);
      await again.ready();
      expect(again.country, 'TR');
    });

    test('an unreadable value counts as none', () async {
      final store = MemoryDeviceStore();
      await sendCode(run(store), '+90 532 123 4567');
      final key = store.values.keys.single;
      for (final value in ['', 'XX', 'tr', '{"iso":"TR"}']) {
        store.values[key] = value;
        final r = run(store, given: 'LB');
        await r.ready();
        expect(r.country, 'LB', reason: value);
        expect(r.container.read(r.scope.lastCountry).value, isNull);
      }
    });

    test('a store that fails stops neither the start nor the code', () async {
      final r = run(_BrokenStore(), given: 'TR');
      await r.ready();
      expect(r.country, 'TR');
      await sendCode(r, '0532 123 4567');
      final state = r.container.read(r.scope.signIn);
      expect(state.step, SignInStep.code);
      expect(state.busy, isFalse);
    });
  });
}
