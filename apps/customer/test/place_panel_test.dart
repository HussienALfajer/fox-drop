import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/home/place_panel.dart';
import 'package:customer/src/location/last_place.dart';
import 'package:customer/src/location/position.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

const _location = '/v1/customer/location';
const _street = GeoPoint(36.5901, 37.0412);

/// The home on a kept place, with the panel open.
Future<(TestApp, FakePositionSource)> _open(
  WidgetTester tester, {
  bool signedIn = true,
  PositionResult? position,
  void Function(TestApp app)? before,
}) async {
  final source = FakePositionSource(position);
  final app =
      TestApp(
          signedIn: signedIn,
          overrides: [positionSourceProvider.overrideWithValue(source)],
        )
        ..keepPlace(zone: 'حي المحطة')
        ..addresses(threeAddresses);
  before?.call(app);
  await app.pump(tester);
  await _press(tester, 'place-pill');
  return (app, source);
}

Future<void> _press(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

final _panel = find.byType(PlacePanel);

Finder _in(String key, Finder what) =>
    find.descendant(of: find.byKey(Key(key)), matching: what);

Finder _place(String name) => _in('place-pill', find.text(name));

/// The icon at a line's end that says it is the chosen one.
Finder _tick(String key) => _in(
  key,
  find.byWidgetPredicate((w) => w is FoxIcon && w.glyph == FoxGlyph.check),
);

// CU §7.2, §7.3: the place's panel.
void main() {
  testWidgets('a saved address becomes the place, with its name', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    expect(find.text('عناويني'), findsOneWidget);
    expect(find.text('حي المحطة، قرب جامع النور'), findsNWidgets(2));
    app.server.on(_location, [zoneAnswer('served', zone: 'حي السوق')]);
    await _press(tester, 'place-address-$workAddressId');
    expect(_panel, findsNothing);
    expect(_place('العمل، حي السوق'), findsOneWidget);
    expect(
      app.server.to(_location).last.uri.queryParameters['latitude'],
      '36.5901',
    );
    final kept = LastPlace.decode(app.device.values[lastPlaceKey])!;
    expect(kept.addressId, workAddressId);
    expect(kept.accountId, accountId);

    // Opened again, it is the chosen one.
    await _press(tester, 'place-pill');
    expect(_tick('place-address-$workAddressId'), findsOneWidget);
    expect(_tick('place-address-$homeAddressId'), findsNothing);
  });

  testWidgets('an address outside every zone cannot be chosen', (tester) async {
    final (app, _) = await _open(tester);
    expect(find.text('خارج منطقة التوصيل حالياً'), findsOneWidget);
    final checks = app.server.to(_location).length;
    await _press(tester, 'place-address-$farAddressId');
    expect(_panel, findsOneWidget);
    expect(app.server.to(_location), hasLength(checks));
    expect(
      tester.getSemantics(find.byKey(const Key('place-address-$farAddressId'))),
      isSemantics(hasEnabledState: true, isEnabled: false),
    );
  });

  testWidgets('the current location, then the map', (tester) async {
    final (app, position) = await _open(tester);
    app.server.on(_location, [zoneAnswer('served', zone: 'حي السوق')]);
    await _press(tester, 'place-here');
    expect(position.calls, hasLength(1));
    expect(_place('حي السوق'), findsOneWidget);

    app.server.on(_location, [zoneAnswer('served', zone: 'حي القلعة')]);
    await _press(tester, 'place-pill');
    await _press(tester, 'place-map');
    // It opens at the place there is.
    expect(app.pinMap.initial!.centre, azaz);
    app.pinMap.move(const MapCamera(_street, 17));
    await tester.pump();
    await _press(tester, 'confirm-pin');
    expect(_panel, findsNothing);
    expect(_place('حي القلعة'), findsOneWidget);
  });

  testWidgets('leaving the map leaves the panel as it was', (tester) async {
    await _open(tester);
    await _press(tester, 'place-map');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(_panel, findsOneWidget);
    expect(_place('حي المحطة'), findsOneWidget);
  });

  testWidgets('what fails is said in the panel, and the place stays', (
    tester,
  ) async {
    final (app, position) = await _open(
      tester,
      position: (fix: null, failure: PositionFailure.serviceOff),
    );
    await _press(tester, 'place-here');
    expect(_panel, findsOneWidget);
    expect(find.text('خدمة الموقع متوقفة'), findsOneWidget);
    expect(_place('حي المحطة'), findsOneWidget);
    await _press(tester, 'place-setting');
    expect(position.opened, [PositionFailure.serviceOff]);

    app.server.on(_location, [const FakeAnswer.none()]);
    await _press(tester, 'place-address-$homeAddressId');
    expect(
      find.text(
        'تعذّر الاتصال بالخادم. تأكد من اتصالك بالإنترنت ثم حاول مرة أخرى.',
      ),
      findsOneWidget,
    );
    expect(find.text('خدمة الموقع متوقفة'), findsNothing);
    expect(
      LastPlace.decode(app.device.values[lastPlaceKey])!.addressId,
      isNull,
    );

    app.server.on(_location, [zoneAnswer('served')]);
    await _press(tester, 'place-address-$homeAddressId');
    expect(_place('البيت، حي المحطة'), findsOneWidget);
  });

  testWidgets('no position: the panel says it, before what to do', (
    tester,
  ) async {
    await _open(tester, position: (fix: null, failure: PositionFailure.failed));
    await _press(tester, 'place-here');
    expect(find.text('تعذّر تحديد موقعك الآن. حاول مجدداً.'), findsOneWidget);
    expect(_place('حي المحطة'), findsOneWidget);
  });

  testWidgets('one choice at a time, and the place stays meanwhile', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    final gate = app.server.gate = Completer<void>();
    final checks = app.server.to(_location).length;
    await tester.tap(find.byKey(const Key('place-address-$homeAddressId')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      _in('place-address-$homeAddressId', find.byType(FoxLoader)),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('place-address-$workAddressId')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.server.to(_location), hasLength(checks + 1));
    expect(_place('حي المحطة'), findsOneWidget);
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(_place('البيت، حي المحطة'), findsOneWidget);
  });

  testWidgets('an answer after a newer choice is dropped', (tester) async {
    final (app, position) = await _open(tester);
    position.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('place-here')));
    await tester.pump(const Duration(milliseconds: 100));
    // They close the panel, open it again and choose an address.
    await tester.tap(find.bySemanticsLabel('إغلاق').first);
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    app.server.on(_location, [zoneAnswer('served', zone: 'حي السوق')]);
    await _press(tester, 'place-pill');
    await _press(tester, 'place-address-$workAddressId');
    final checks = app.server.to(_location).length;
    position.gate!.complete();
    await tester.pumpAndSettle();
    expect(app.server.to(_location), hasLength(checks));
    expect(_place('العمل، حي السوق'), findsOneWidget);
  });

  testWidgets('a place that arrives once the panel is closed changes nothing', (
    tester,
  ) async {
    final (app, position) = await _open(tester);
    app.server.on(_location, [zoneAnswer('outside_zones')]);
    position.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('place-here')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.bySemanticsLabel('إغلاق').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    // The panel is on its way out: the home under it stays.
    position.gate!.complete();
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(placeOnTop(app.container.read(routerProvider)), '/');
    expect(_place('حي المحطة'), findsOneWidget);
    expect(find.text('قريباً في منطقتك'), findsNothing);
  });

  testWidgets('closed while the tick shows, it closes once', (tester) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byKey(const Key('place-address-$homeAddressId')));
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(_tick('place-address-$homeAddressId'), findsOneWidget);
    await tester.tapAt(const Offset(400, 590));
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(placeOnTop(app.container.read(routerProvider)), '/');
    expect(_place('البيت، حي المحطة'), findsOneWidget);
  });

  testWidgets('a place that arrives under another page closes the panel only', (
    tester,
  ) async {
    final (app, position) = await _open(tester);
    app.server.on(_location, [zoneAnswer('served', zone: 'حي السوق')]);
    position.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('place-here')));
    await tester.pump(const Duration(milliseconds: 100));
    unawaited(app.container.read(routerProvider).push<void>('/cart'));
    await tester.pumpAndSettle();
    position.gate!.complete();
    await tester.pumpAndSettle();
    expect(placeOnTop(app.container.read(routerProvider)), '/cart');
    app.container.read(routerProvider).pop();
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(_place('حي السوق'), findsOneWidget);
  });

  testWidgets('the sign-in calls off the choice before it', (tester) async {
    final (app, position) = await _open(
      tester,
      signedIn: false,
      before: (app) => app.signInAnswers(),
    );
    final checks = app.server.to(_location).length;
    position.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('place-here')));
    await tester.pump(const Duration(milliseconds: 100));
    await _press(tester, 'place-sign-in');
    position.gate!.complete();
    await tester.pumpAndSettle();
    expect(
      placeOnTop(app.container.read(routerProvider)),
      startsWith('/sign-in'),
    );
    expect(app.server.to(_location), hasLength(checks));
    await app.signIn(tester);
    await app.leaveSignIn(tester);
    expect(_panel, findsOneWidget);
    expect(find.text('عناويني'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('a new place outside every zone shows its own view', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    app.server.on(_location, [zoneAnswer('outside_zones')]);
    await _press(tester, 'place-here');
    expect(_panel, findsNothing);
    expect(find.text('قريباً في منطقتك'), findsOneWidget);
    expect(_place('موقعك الحالي'), findsOneWidget);
  });

  testWidgets('a guest is offered the sign-in, and meets the addresses', (
    tester,
  ) async {
    final (app, _) = await _open(
      tester,
      signedIn: false,
      before: (app) => app.signInAnswers(),
    );
    expect(find.text('عناويني'), findsNothing);
    expect(find.text('سجّل الدخول لتختار من عناوينك'), findsOneWidget);
    await _press(tester, 'place-sign-in');
    await app.signIn(tester);
    await app.leaveSignIn(tester);
    expect(_panel, findsOneWidget);
    expect(find.text('عناويني'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('addresses that do not come say so, and the rest works', (
    tester,
  ) async {
    final (app, _) = await _open(
      tester,
      before: (app) =>
          app.server.on('/v1/customer/addresses', [const FakeAnswer(500)]),
    );
    expect(find.text('تعذّر تحميل عناوينك'), findsOneWidget);
    app.addresses(threeAddresses);
    await _press(tester, 'addresses-retry');
    expect(find.text('البيت'), findsOneWidget);

    app.server.on(_location, [zoneAnswer('served', zone: 'حي السوق')]);
    await _press(tester, 'place-here');
    expect(_place('حي السوق'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('it grows out of the pill, and goes back into it', (
    tester,
  ) async {
    final app = TestApp()..keepPlace();
    await app.pump(tester, size: const Size(390, 844));
    final pill = tester.getRect(find.byKey(const Key('place-pill')));
    await tester.tap(find.byKey(const Key('place-pill')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();
    final open = tester.getRect(_panel);
    expect(open.width, 390 - 2 * FoxSpace.md);
    expect(open.height, greaterThan(pill.height));
    // A tap beside it closes it.
    await tester.tapAt(const Offset(195, 800));
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(tester.getRect(find.byKey(const Key('place-pill'))), pill);
  });

  testWidgets('the phone’s back closes it and stays in the app', (
    tester,
  ) async {
    await _open(tester);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(_panel, findsNothing);
    expect(_place('حي المحطة'), findsOneWidget);
  });
}
