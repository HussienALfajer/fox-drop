import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:customer/src/location/position.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

const _street = GeoPoint(36.5901, 37.0412);

Future<(TestApp, FakePositionSource)> _open(
  WidgetTester tester, {
  bool signedIn = false,
  PositionFailure? failure,
  List<FakeAnswer>? zone,
  void Function(TestApp app)? before,
}) async {
  final position = FakePositionSource(
    failure == null ? null : (fix: null, failure: failure),
  );
  final app = TestApp(
    signedIn: signedIn,
    overrides: [positionSourceProvider.overrideWithValue(position)],
  );
  app.server.on('/v1/customer/location', zone ?? [zoneAnswer('served')]);
  app.server.on('/v1/customer/restaurants', [
    const FakeAnswer(200, {'restaurants': <Object>[]}),
  ]);
  before?.call(app);
  await app.pump(tester);
  return (app, position);
}

Future<void> _press(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

FoxScene _scene(WidgetTester tester) => tester.widget<Fox>(_fox).scene;

final _fox = find.byType(Fox);

FoxButton _button(WidgetTester tester, String key) =>
    tester.widget<FoxButton>(find.byKey(Key(key)));

/// The customer comes back to the app from another.
void _resume(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

final _served = find.byKey(const Key('home-search'));
final _pillWaits = find.descendant(
  of: find.byKey(const Key('place-pill')),
  matching: find.byType(FoxLoader),
);

// CU §7.1, §7.2, CU-1 and CU-4: the question, each answer, and each failure
// with its own way out.
void main() {
  testWidgets('a guest by location: busy, then the restaurants', (
    tester,
  ) async {
    final (app, position) = await _open(tester);
    expect(_scene(tester), FoxScene.locate);
    expect(find.text('لنعرض لك المطاعم التي توصل إليك.'), findsOneWidget);
    expect(find.byKey(const Key('place-pill')), findsNothing);

    position.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('ask-here')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_button(tester, 'ask-here').busyLabel, 'جارٍ تحديد موقعك');
    // The question stays under what is awaited.
    expect(find.text('أين نوصل طلبك؟'), findsOneWidget);

    position.gate!.complete();
    await tester.pumpAndSettle();
    expect(_served, findsOneWidget);
    expect(app.server.to('/v1/customer/location'), hasLength(1));
  });

  testWidgets('the map does not wait for the phone: the pin is the place, '
      'also when the position came first', (tester) async {
    final (app, position) = await _open(tester);
    position.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('ask-here')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('ask-map')));
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('confirm-pin')), findsOneWidget);
    // The home opens under the map.
    position.gate!.complete();
    await tester.pumpAndSettle();
    expect(app.server.to('/v1/customer/location'), hasLength(1));

    app.pinMap.move(const MapCamera(_street, 17));
    await tester.pump();
    final gate = app.server.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('confirm-pin')));
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // The first place shows meanwhile, and its pill says what is awaited.
    expect(_served, findsOneWidget);
    expect(tester.widget<FoxLoader>(_pillWaits).label, 'جارٍ التحقق من المكان');
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(_pillWaits, findsNothing);
    final asked = app.server.to('/v1/customer/location');
    expect(asked, hasLength(2));
    expect(asked.last.uri.queryParameters['latitude'], '${_street.latitude}');
    expect(_served, findsOneWidget);
  });

  testWidgets('a position that comes after the pin changes nothing', (
    tester,
  ) async {
    final (app, position) = await _open(tester);
    position.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('ask-here')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const Key('ask-map')));
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    app.pinMap.move(const MapCamera(_street, 17));
    await tester.pump();
    await _press(tester, 'confirm-pin');
    expect(_served, findsOneWidget);
    position.gate!.complete();
    await tester.pumpAndSettle();
    final asked = app.server.to('/v1/customer/location').single;
    expect(asked.uri.queryParameters['latitude'], '${_street.latitude}');
  });

  testWidgets('a guest by the map: its own button waits', (tester) async {
    final (app, position) = await _open(tester);
    await _press(tester, 'ask-map');
    app.pinMap.move(const MapCamera(_street, 17));
    await tester.pump();
    final gate = app.server.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('confirm-pin')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(_button(tester, 'ask-map').busyLabel, 'جارٍ التحقق من المكان');
    expect(_button(tester, 'ask-here').busyLabel, isNull);
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(_served, findsOneWidget);
    expect(position.calls, isEmpty);
  });

  testWidgets('no permission: the map first, and asking again', (tester) async {
    final (_, position) = await _open(tester, failure: PositionFailure.denied);
    await _press(tester, 'ask-here');
    expect(find.text('لم تسمح للتطبيق بمعرفة موقعك'), findsOneWidget);
    expect(_scene(tester), FoxScene.locationOff);
    expect(_button(tester, 'ask-map').kind, FoxButtonKind.main);
    expect(_button(tester, 'ask-here').label, 'إعادة المحاولة');
    expect(find.text('لديك عنوان محفوظ في حسابك؟'), findsOneWidget);

    position.result = (fix: const PositionFix(azaz, 12), failure: null);
    await _press(tester, 'ask-here');
    expect(position.opened, isEmpty);
    expect(_served, findsOneWidget);
  });

  testWidgets('a permission the phone no longer asks for: its settings', (
    tester,
  ) async {
    final (_, position) = await _open(tester, failure: PositionFailure.blocked);
    await _press(tester, 'ask-here');
    expect(_button(tester, 'ask-here').label, 'فتح إعدادات التطبيق');
    await _press(tester, 'ask-here');
    expect(position.opened, [PositionFailure.blocked]);
    expect(position.calls, hasLength(1));
    position.result = (fix: const PositionFix(azaz, 12), failure: null);
    _resume(tester);
    await tester.pumpAndSettle();
    expect(_served, findsOneWidget);
  });

  testWidgets('the location service off: its setting, then once again', (
    tester,
  ) async {
    final (_, position) = await _open(
      tester,
      failure: PositionFailure.serviceOff,
    );
    await _press(tester, 'ask-here');
    expect(find.text('خدمة الموقع متوقفة'), findsOneWidget);
    // Coming back by itself tries nothing.
    _resume(tester);
    await tester.pumpAndSettle();
    expect(position.calls, hasLength(1));

    expect(_button(tester, 'ask-here').label, 'تشغيل خدمة الموقع');
    await _press(tester, 'ask-here');
    expect(position.opened, [PositionFailure.serviceOff]);
    expect(position.calls, hasLength(1));
    _resume(tester);
    await tester.pumpAndSettle();
    expect(position.calls, hasLength(2));
    // Still off: once is enough.
    _resume(tester);
    await tester.pumpAndSettle();
    expect(position.calls, hasLength(2));
  });

  testWidgets('a phone that cannot open its setting tries at once', (
    tester,
  ) async {
    final (_, position) = await _open(
      tester,
      failure: PositionFailure.serviceOff,
    );
    position.opens = false;
    await _press(tester, 'ask-here');
    await _press(tester, 'ask-here');
    expect(position.calls, hasLength(2));
  });

  testWidgets('no position: again, or the map', (tester) async {
    final (_, position) = await _open(tester, failure: PositionFailure.failed);
    await _press(tester, 'ask-here');
    expect(find.text('تعذّر تحديد موقعك الآن'), findsOneWidget);
    expect(_button(tester, 'ask-map').kind, FoxButtonKind.outline);
    position.result = (fix: const PositionFix(azaz, 12), failure: null);
    await _press(tester, 'ask-here');
    expect(_served, findsOneWidget);
  });

  testWidgets('no answer from the server: the same point again', (
    tester,
  ) async {
    final (app, position) = await _open(
      tester,
      zone: [const FakeAnswer.none()],
    );
    await _press(tester, 'ask-map');
    app.pinMap.move(const MapCamera(_street, 17));
    await tester.pump();
    await _press(tester, 'confirm-pin');
    expect(find.text('تعذّر الاتصال بالخادم'), findsOneWidget);
    expect(_scene(tester), FoxScene.offline);
    expect(find.byKey(const Key('ask-map')), findsNothing);
    expect(find.byKey(const Key('place-sign-in')), findsNothing);

    app.server.on('/v1/customer/location', [zoneAnswer('served')]);
    await _press(tester, 'ask-here');
    final asked = app.server.to('/v1/customer/location');
    expect(asked, hasLength(2));
    expect(asked.last.uri.queryParameters['latitude'], '${_street.latitude}');
    expect(position.calls, isEmpty);
    expect(_served, findsOneWidget);
  });

  testWidgets('no restaurants: another place, or another address', (
    tester,
  ) async {
    await _open(tester, zone: [zoneAnswer('no_restaurants')]);
    await _press(tester, 'ask-here');
    expect(find.text('لا توجد مطاعم توصل إلى موقعك حالياً'), findsOneWidget);
    expect(find.text('جرّب مكاناً آخر قريباً منك.'), findsOneWidget);
    expect(find.text('حي المحطة'), findsOneWidget);
    expect(_button(tester, 'ask-map').kind, FoxButtonKind.main);
    expect(_scene(tester), FoxScene.noRestaurants);
  });

  testWidgets('the restaurants did not come: the place stays, and again', (
    tester,
  ) async {
    final (app, _) = await _open(
      tester,
      before: (app) =>
          app.server.on('/v1/customer/restaurants', [const FakeAnswer(500)]),
    );
    await _press(tester, 'ask-here');
    expect(find.text('تعذّر تحميل المطاعم'), findsOneWidget);
    expect(find.text('حي المحطة'), findsOneWidget);
    // Without the server a sign-in helps nobody.
    expect(find.byKey(const Key('place-sign-in')), findsNothing);
    app.server.on('/v1/customer/restaurants', [
      FakeAnswer(200, {
        'restaurants': [card(shamId, 'مطعم الشام')],
      }),
    ]);
    await _press(tester, 'ask-reload');
    expect(find.text('مطعم الشام'), findsOneWidget);
  });

  testWidgets('the server fails over a list it gave before: the same words', (
    tester,
  ) async {
    final list = FakeAnswer(200, {
      'restaurants': [card(shamId, 'مطعم الشام')],
    });
    final (app, _) = await _open(
      tester,
      before: (app) => app.server.on('/v1/customer/restaurants', [list]),
    );
    await _press(tester, 'ask-here');
    expect(find.text('مطعم الشام'), findsOneWidget);

    app.server.on('/v1/customer/restaurants', [const FakeAnswer(500)]);
    unawaited(
      tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show(),
    );
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تحميل المطاعم'), findsOneWidget);

    // The kept list does not flash while it is asked for again.
    final gate = app.server.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('ask-reload')));
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(_served, findsNothing);
    }
    expect(_button(tester, 'ask-reload').busyLabel, isNotNull);
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تحميل المطاعم'), findsOneWidget);
    app.server.on('/v1/customer/restaurants', [list]);
    await _press(tester, 'ask-reload');
    expect(find.text('مطعم الشام'), findsOneWidget);
  });

  group('outside every zone (CU §7.2)', () {
    const votes = '/v1/customer/zone-votes';

    testWidgets('the vote fails, is sent again, then thanked, once', (
      tester,
    ) async {
      final (app, _) = await _open(
        tester,
        zone: [zoneAnswer('outside_zones')],
        before: (app) => app.server.on(votes, [
          const FakeAnswer.none(),
          const FakeAnswer(200, {'status': 'recorded'}),
        ]),
      );
      await _press(tester, 'ask-here');
      expect(find.text('قريباً في منطقتك'), findsOneWidget);
      expect(find.text('موقعك الحالي'), findsOneWidget);
      expect(_scene(tester), FoxScene.outsideZone);

      await _press(tester, 'ask-vote');
      expect(
        find.text('لم يصل صوتك. تأكد من اتصالك وحاول مرة أخرى.'),
        findsOneWidget,
      );
      await _press(tester, 'ask-vote');
      expect(find.text('شكراً، وصلنا صوتك'), findsOneWidget);
      expect(find.byKey(const Key('ask-vote')), findsNothing);
      expect(find.textContaining('لم يصل صوتك'), findsNothing);
      expect(_scene(tester), FoxScene.zoneVoted);
      expect(app.server.to(votes), hasLength(2));
    });

    testWidgets('a second press while it is sent sends nothing', (
      tester,
    ) async {
      final (app, _) = await _open(
        tester,
        zone: [zoneAnswer('outside_zones')],
        before: (app) => app.server.on(votes, [
          const FakeAnswer(200, {'status': 'recorded'}),
        ]),
      );
      await _press(tester, 'ask-here');
      final gate = app.server.gate = Completer<void>();
      await tester.tap(find.byKey(const Key('ask-vote')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_button(tester, 'ask-vote').busyLabel, 'جارٍ إرسال صوتك');
      await tester.tap(find.byKey(const Key('ask-vote')));
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(app.server.to(votes), hasLength(1));
    });

    testWidgets('a point of the map has its own name', (tester) async {
      final (app, _) = await _open(tester, zone: [zoneAnswer('outside_zones')]);
      await _press(tester, 'ask-map');
      app.pinMap.move(const MapCamera(_street, 17));
      await tester.pump();
      await _press(tester, 'confirm-pin');
      expect(find.text('النقطة المختارة'), findsOneWidget);
    });

    testWidgets('a customer meets their addresses first, then the vote', (
      tester,
    ) async {
      await _open(
        tester,
        signedIn: true,
        zone: [zoneAnswer('outside_zones')],
        before: (app) => app.addresses(threeAddresses),
      );
      await _press(tester, 'ask-here');
      expect(_button(tester, 'ask-addresses').kind, FoxButtonKind.main);
      expect(_button(tester, 'ask-vote').kind, FoxButtonKind.outline);
      expect(find.byKey(const Key('place-sign-in')), findsNothing);
      final addresses = tester.getCenter(
        find.byKey(const Key('ask-addresses')),
      );
      final vote = tester.getCenter(find.byKey(const Key('ask-vote')));
      expect(addresses.dy, lessThan(vote.dy));
    });
  });

  testWidgets('a guest who signs in here meets their addresses', (
    tester,
  ) async {
    final (app, _) = await _open(
      tester,
      before: (app) => app
        ..signInAnswers()
        ..addresses(threeAddresses),
    );
    await _press(tester, 'place-sign-in');
    expect(find.text('سجّل الدخول لتختار من عناوينك'), findsOneWidget);
    await app.signIn(tester);
    await app.leaveSignIn(tester);
    expect(find.text('عناويني'), findsOneWidget);
    await _press(tester, 'place-address-$homeAddressId');
    expect(_served, findsOneWidget);
    expect(find.text('البيت، حي المحطة'), findsOneWidget);
    await app.done(tester);
  });

  // Every question that offers the sign-in leads to the addresses after it.
  for (final (name, failure, zone) in const [
    ('no permission', PositionFailure.denied, 'served'),
    ('a permission of the settings', PositionFailure.blocked, 'served'),
    ('the service off', PositionFailure.serviceOff, 'served'),
    ('no position', PositionFailure.failed, 'served'),
    ('outside every zone', null, 'outside_zones'),
    ('no restaurants', null, 'no_restaurants'),
  ]) {
    testWidgets('$name: a guest who signs in meets their addresses', (
      tester,
    ) async {
      final (app, _) = await _open(
        tester,
        failure: failure,
        zone: [zoneAnswer(zone)],
        before: (app) => app
          ..signInAnswers()
          ..addresses(threeAddresses),
      );
      await _press(tester, 'ask-here');
      await _press(tester, 'place-sign-in');
      await app.signIn(tester);
      await app.leaveSignIn(tester);
      expect(find.text('عناويني'), findsOneWidget);
      await tester.tapAt(const Offset(400, 590));
      await tester.pumpAndSettle();
      // They reach them again from the question itself.
      await _press(tester, 'ask-addresses');
      expect(find.text('عناويني'), findsOneWidget);
      await app.done(tester);
    });
  }

  testWidgets('while another place is checked the vote waits', (tester) async {
    final (app, position) = await _open(
      tester,
      zone: [zoneAnswer('outside_zones')],
    );
    await _press(tester, 'ask-here');
    expect(_button(tester, 'ask-vote').onPressed, isNotNull);
    await _press(tester, 'ask-map');
    app.pinMap.move(const MapCamera(_street, 17));
    await tester.pump();
    final gate = app.server.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('confirm-pin')));
    for (var frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(_button(tester, 'ask-vote').onPressed, isNull);
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(position.calls, hasLength(1));
  });

  testWidgets('signed in without an address: the question stays', (
    tester,
  ) async {
    final (app, _) = await _open(
      tester,
      before: (app) => app
        ..signInAnswers()
        ..addresses(const []),
    );
    await _press(tester, 'place-sign-in');
    await app.signIn(tester);
    await app.leaveSignIn(tester);
    expect(find.text('عناويني'), findsNothing);
    expect(find.text('أين نوصل طلبك؟'), findsOneWidget);
    expect(find.byKey(const Key('ask-map')), findsOneWidget);
    await app.done(tester);
  });
}
