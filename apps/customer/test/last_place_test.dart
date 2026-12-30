import 'dart:async';

import 'package:core_auth/core_auth.dart';
import 'package:core_auth/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:customer/src/account/addresses.dart';
import 'package:customer/src/auth.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/checkout/checkout.dart';
import 'package:customer/src/location/delivery_point.dart';
import 'package:customer/src/location/last_place.dart';
import 'package:customer/src/location/position.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

const _home = (label: 'home', custom: null);

Finder _place(String name) => find.descendant(
  of: find.byKey(const Key('place-pill')),
  matching: find.text(name),
);

LastPlace? _kept(TestApp app) =>
    LastPlace.decode(app.device.values[lastPlaceKey]);

// CU §7.1: the app opens on the last place that was served (owner,
// 2026-12-27).
void main() {
  group('the kept value', () {
    test('comes back as it went', () {
      const place = LastPlace(
        point: azaz,
        accuracyMetres: 140.5,
        zoneName: 'حي المحطة',
        addressId: homeAddressId,
        addressName: (label: 'other', custom: 'بيت أهلي'),
        accountId: accountId,
      );
      final back = LastPlace.decode(place.encode())!;
      expect(back.point, azaz);
      expect(back.accuracyMetres, 140.5);
      expect(back.zoneName, 'حي المحطة');
      expect(back.addressId, homeAddressId);
      expect(back.addressName, place.addressName);
      expect(back.accountId, accountId);
      expect(back.withoutAddress.encode(), isNot(contains('بيت أهلي')));
      expect(back.withoutAddress.encode(), isNot(contains(accountId)));
    });

    for (final damaged in [
      'not json',
      '[]',
      '{}',
      '{"point":[36.5]}',
      '{"point":["a","b"]}',
      '{"point":[136.5,37.0]}',
      '{"point":[36.5,37.0],"zoneName":4}',
    ]) {
      test('damaged as «$damaged» is none', () {
        expect(LastPlace.decode(damaged), isNull);
      });
    }

    test('a store that fails is an empty one', () async {
      final store = LastPlaceStore(_BrokenStore());
      expect(await store.read(), isNull);
      await store.keep(
        const LastPlace(point: azaz, accuracyMetres: null, zoneName: null),
      );
      await store.forgetAddress();
      await store.drop(azaz);
    });
  });

  testWidgets('opens on it without a question, and asks the server behind', (
    tester,
  ) async {
    final position = FakePositionSource();
    final app = TestApp(
      overrides: [positionSourceProvider.overrideWithValue(position)],
    )..keepPlace(zone: 'حي المحطة');
    final gate = app.server.gate = Completer<void>();
    // The session needs no server; the zone check waits for it.
    await app.pump(tester, settle: false);
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(_place('حي المحطة'), findsOneWidget);
    expect(find.text('أين نوصل طلبك؟'), findsNothing);
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(_place('حي المحطة'), findsOneWidget);
    expect(app.server.to('/v1/customer/location'), hasLength(1));
    expect(position.calls, isEmpty);
  });

  testWidgets('a damaged value asks, as the first opening does', (
    tester,
  ) async {
    final app = TestApp();
    app.device.values[lastPlaceKey] = '{"point":';
    await app.pump(tester);
    expect(find.text('أين نوصل طلبك؟'), findsOneWidget);
  });

  testWidgets('a place no longer served gives way to its own view', (
    tester,
  ) async {
    final app = TestApp()..keepPlace();
    app.server.on('/v1/customer/location', [zoneAnswer('outside_zones')]);
    await app.pump(tester);
    expect(find.text('قريباً في منطقتك'), findsOneWidget);
    expect(app.device.values.containsKey(lastPlaceKey), isFalse);
  });

  testWidgets('no answer keeps the place, and the next refresh asks again', (
    tester,
  ) async {
    final app = TestApp()..keepPlace(zone: 'حي المحطة');
    app.server.on('/v1/customer/location', [const FakeAnswer.none()]);
    await app.pump(tester);
    expect(_place('حي المحطة'), findsOneWidget);

    app.server.on('/v1/customer/location', [
      zoneAnswer('served', zone: 'حي السوق'),
    ]);
    await pullHome(tester);
    await tester.pumpAndSettle();
    expect(_place('حي السوق'), findsOneWidget);
    expect(_kept(app)!.zoneName, 'حي السوق');
  });

  testWidgets('only a served place is kept', (tester) async {
    final app = TestApp(
      overrides: [
        positionSourceProvider.overrideWithValue(FakePositionSource()),
      ],
    );
    app.server.on('/v1/customer/location', [
      zoneAnswer('no_restaurants'),
      zoneAnswer('served'),
    ]);
    app.server.on('/v1/customer/restaurants', [
      const FakeAnswer(200, {'restaurants': <Object>[]}),
    ]);
    await app.pump(tester);
    await tester.tap(find.text('استخدم موقعي الحالي'));
    await tester.pumpAndSettle();
    expect(app.device.values.containsKey(lastPlaceKey), isFalse);

    unawaited(
      app.container.read(deliveryPointProvider.notifier).useCurrentLocation(),
    );
    await tester.pumpAndSettle();
    expect(_kept(app)!.point, azaz);
    expect(_kept(app)!.accuracyMetres, 12);
  });

  group('the address it came from', () {
    const pin = GeoPoint(36.5866, 37.0463);

    Future<TestApp> open(
      WidgetTester tester, {
      bool signedIn = true,
      String account = accountId,
    }) async {
      final app = TestApp(signedIn: signedIn)
        ..keepPlace(
          point: pin,
          zone: 'حي المحطة',
          accuracyMetres: null,
          addressId: homeAddressId,
          addressName: _home,
          account: account,
        )
        ..addresses(threeAddresses);
      await app.pump(tester);
      return app;
    }

    void expectForgotten(TestApp app) {
      final value = app.device.values[lastPlaceKey]!;
      expect(value, isNot(contains(homeAddressId)));
      expect(value, isNot(contains('home')));
      expect(value, isNot(contains(accountId)));
      expect(_kept(app)!.point, pin);
    }

    testWidgets('names the place', (tester) async {
      await open(tester);
      expect(_place('البيت، حي المحطة'), findsOneWidget);
    });

    testWidgets('is never shown to another account', (tester) async {
      final app = await open(tester, account: 'another');
      expect(_place('حي المحطة'), findsOneWidget);
      expectForgotten(app);
    });

    testWidgets('is never shown to a guest', (tester) async {
      final app = await open(tester, signedIn: false);
      expect(_place('حي المحطة'), findsOneWidget);
      expectForgotten(app);
    });

    testWidgets('goes at sign-out, and the point stays', (tester) async {
      final app = await open(tester);
      unawaited(
        app.container
            .read(customerAuth.session.notifier)
            .end(SessionEndReason.signedOut),
      );
      await tester.pumpAndSettle();
      expect(_place('حي المحطة'), findsOneWidget);
      expectForgotten(app);
    });

    DeliveryPointController point(TestApp app) =>
        app.container.read(deliveryPointProvider.notifier);

    /// Another place shows, outside every zone: the one kept is the address.
    Future<void> leave(WidgetTester tester, TestApp app) async {
      app.server.on('/v1/customer/location', [zoneAnswer('outside_zones')]);
      unawaited(point(app).usePin(const GeoPoint(36.7, 37.2)));
      await tester.pumpAndSettle();
      expect(find.text('قريباً في منطقتك'), findsOneWidget);
      expect(_kept(app)!.addressId, homeAddressId);
    }

    testWidgets('goes at sign-out while another place shows', (tester) async {
      final app = await open(tester);
      await leave(tester, app);
      unawaited(
        app.container
            .read(customerAuth.session.notifier)
            .end(SessionEndReason.signedOut),
      );
      await tester.pumpAndSettle();
      expectForgotten(app);
    });

    testWidgets('goes at sign-out while another place is looked for', (
      tester,
    ) async {
      final app = await open(tester);
      final gate = app.server.gate = Completer<void>();
      unawaited(point(app).usePin(const GeoPoint(36.7, 37.2)));
      await tester.pump(const Duration(milliseconds: 50));
      expect(_place('البيت، حي المحطة'), findsOneWidget);
      unawaited(
        app.container
            .read(customerAuth.session.notifier)
            .end(SessionEndReason.signedOut),
      );
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.textContaining('البيت'), findsNothing);
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      await app.done(tester);
    });

    testWidgets('deleted while another place shows', (tester) async {
      final app = await open(tester);
      await leave(tester, app);
      app.server.on('/v1/customer/addresses/$homeAddressId', [
        const FakeAnswer(200, {'status': 'deleted'}),
      ]);
      app.addresses(threeAddresses.skip(1).toList());
      unawaited(app.container.read(addressBookProvider).delete(homeAddressId));
      await tester.pumpAndSettle();
      expectForgotten(app);
    });

    testWidgets('edited while another place shows: the kept one follows', (
      tester,
    ) async {
      final app = await open(tester);
      await leave(tester, app);
      unawaited(
        point(app).followAddress(
          homeAddressId,
          const GeoPoint(36.5901, 37.0412),
          (label: 'work', custom: null),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('قريباً في منطقتك'), findsOneWidget);
      expect(_kept(app)!.point, const GeoPoint(36.5901, 37.0412));
      expect(_kept(app)!.addressName!.label, 'work');
      expect(_kept(app)!.zoneName, isNull);
    });

    testWidgets('deleted on another phone, it goes when the list is read', (
      tester,
    ) async {
      final app = await open(tester);
      expect(_place('البيت، حي المحطة'), findsOneWidget);
      app.addresses(threeAddresses.skip(1).toList());
      await tester.tap(find.byKey(const Key('place-pill')));
      await tester.pumpAndSettle();
      expect(_place('حي المحطة'), findsOneWidget);
      expectForgotten(app);
    });

    testWidgets('moved and renamed on another phone, the place follows', (
      tester,
    ) async {
      final app = await open(tester);
      app.server.on('/v1/customer/location', [
        zoneAnswer('served', zone: 'حي السوق'),
      ]);
      app.addresses([
        savedAddress(homeAddressId, label: 'work', latitude: 36.5901),
      ]);
      await tester.tap(find.byKey(const Key('place-pill')));
      await tester.pumpAndSettle();
      expect(_place('العمل، حي السوق'), findsOneWidget);
      expect(_kept(app)!.point.latitude, 36.5901);
      expect(_kept(app)!.addressId, homeAddressId);
    });
  });

  testWidgets('moved on another phone without an answer, it still shows', (
    tester,
  ) async {
    final app = TestApp(signedIn: true)
      ..keepPlace(
        accuracyMetres: null,
        zone: 'حي المحطة',
        addressId: homeAddressId,
        addressName: _home,
        account: accountId,
      )
      ..addresses([savedAddress(homeAddressId, latitude: 36.5901)]);
    await app.pump(tester);
    app.server.on('/v1/customer/location', [
      const FakeAnswer.none(),
      zoneAnswer('served', zone: 'حي السوق'),
    ]);
    await tester.tap(find.byKey(const Key('place-pill')));
    await tester.pumpAndSettle();
    expect(_place('البيت، حي المحطة'), findsOneWidget);
    final point = app.container.read(deliveryPointProvider.notifier);
    // The refresh asks about the new pin.
    unawaited(point.retry());
    await tester.pumpAndSettle();
    expect(
      app.server.to('/v1/customer/location').last.uri.queryParameters,
      containsPair('latitude', '36.5901'),
    );
    expect(_place('البيت، حي السوق'), findsOneWidget);
  });

  testWidgets('moved while a choice runs, it follows once that is called off', (
    tester,
  ) async {
    final position = FakePositionSource()..gate = Completer<void>();
    final app =
        TestApp(
            signedIn: true,
            overrides: [positionSourceProvider.overrideWithValue(position)],
          )
          ..keepPlace(
            accuracyMetres: null,
            zone: 'حي المحطة',
            addressId: homeAddressId,
            addressName: _home,
            account: accountId,
          )
          ..addresses([
            savedAddress(homeAddressId, label: 'work', latitude: 36.5901),
          ]);
    await app.pump(tester);
    final point = app.container.read(deliveryPointProvider.notifier);
    unawaited(point.useCurrentLocation(keep: true));
    final list = app.container.listen(savedAddressesProvider, (_, _) {});
    await tester.pumpAndSettle();
    expect(_place('البيت، حي المحطة'), findsOneWidget);
    point.callOff();
    await tester.pumpAndSettle();
    expect(_place('العمل، حي المحطة'), findsOneWidget);
    expect(_kept(app)!.point.latitude, 36.5901);
    list.close();
    position.gate!.complete();
    await tester.pumpAndSettle();
    expect(_place('العمل، حي المحطة'), findsOneWidget);
  });

  testWidgets('an address saved at checkout is not put on a newer place', (
    tester,
  ) async {
    final app = TestApp(signedIn: true)..keepPlace(zone: 'حي المحطة');
    await app.pump(tester);
    app.container
        .read(deliveryPointProvider.notifier)
        .adoptAddress(
          homeAddressId,
          const GeoPoint(36.5901, 37.0412),
          name: _home,
        );
    await tester.pumpAndSettle();
    expect(_place('حي المحطة'), findsOneWidget);
    expect(_kept(app)!.addressId, isNull);
  });

  testWidgets('a loose position still asks to be corrected at checkout', (
    tester,
  ) async {
    final app = await browsingApp(
      tester,
      position: FakePositionSource((
        fix: const PositionFix(azaz, 250),
        failure: null,
      )),
    );
    expect(_kept(app)!.accuracyMetres, 250);
    // The app opened again, with the same device store.
    final again = TestApp()..keepPlace(accuracyMetres: 250);
    again.device.values.addAll(app.device.values);
    again.server.routes.addAll(app.server.routes);
    await app.done(tester);
    await again.pump(tester);
    await openSham(tester);
    await addShawarma(tester);
    // A sum that failed would be said before it.
    final lines = again.container.read(cartProvider).value!.cart!.lines;
    again.server.on(quotePath, [FakeAnswer(200, quoteFor(lines))]);
    again.container.read(routerProvider).go('/checkout');
    await tester.pumpAndSettle();
    expect(find.textContaining('دقة موقعك'), findsOneWidget);
    await again.done(tester);
  });
}

class _BrokenStore implements DeviceStore {
  @override
  Never noSuchMethod(Invocation invocation) => throw StateError('broken');
}
