import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_time/core_time.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/account/account_state.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/browsing/browsing.dart';
import 'package:customer/src/emergency_stop.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:customer/src/home/header.dart';
import 'package:customer/src/home/notices.dart';
import 'package:customer/src/platform.dart';
import 'package:customer/src/scenery/scenery.dart';
import 'package:customer/src/terms.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

/// A reason for a message, how it starts and how it ends, the strongest first
/// (CU §6.2).
class _Reason {
  const _Reason(this.key, this.scene, this.start, this.end);

  final String key;

  /// The fox over it; null leaves the hour's.
  final FoxScene? scene;
  final void Function(TestApp app) start;
  final Future<void> Function(TestApp app) end;
}

final _opensAt = DateTime.utc(2026, 11, 9, 6);

final _reasons = [
  _Reason(
    'emergency-stop',
    FoxScene.emergencyStop,
    (app) => app.emergencyStop(active: true),
    (app) async {
      app.emergencyStop();
      await app.container.read(emergencyStopProvider)!.check();
    },
  ),
  for (final (key, state) in [
    ('account-blocked', 'block'),
    ('account-dues', 'dues'),
    ('account-review-stop', 'review'),
  ])
    _Reason(
      key,
      FoxScene.codeAttemptsSpent,
      (app) => switch (state) {
        'block' => app.accountState(
          block: {'until': null, 'reason': 'مخالفة شروط الاستخدام'},
        ),
        'dues' => app.accountState(
          dues: {'amount': '25000', 'currency': 'TRY'},
        ),
        _ => app.accountState(reviewStop: true),
      },
      (app) async {
        app.accountState();
        app.container.invalidate(accountStateProvider);
      },
    ),
  _Reason(
    'platform-hours',
    FoxScene.asleep,
    (app) =>
        app.platform(hours: (open: false, opensAt: _opensAt.toIso8601String())),
    (app) async {
      app.platform(hours: (open: true, opensAt: null));
      await app.container.read(hoursCheckProvider)!.check();
    },
  ),
  _Reason(
    'terms-pending',
    null,
    (app) => app.terms(version: 2, pending: true),
    (app) async {
      app.terms(version: 2);
      await app.container.read(termsCheckProvider).check();
    },
  ),
  _Reason(
    'offline',
    FoxScene.offline,
    (app) => app.server.on('/v1/customer/restaurants', [
      homeAnswer([card(shamId, 'مطعم الشام')]),
      const FakeAnswer.none(),
    ]),
    (app) async {
      app.server.on('/v1/customer/restaurants', [
        homeAnswer([card(shamId, 'مطعم الشام')]),
      ]);
      app.container.invalidate(homeProvider);
    },
  ),
];

Future<TestApp> _home(
  WidgetTester tester, {
  void Function(TestApp app)? before,
  bool signedIn = true,
}) async {
  final app = TestApp(signedIn: signedIn)..keepPlace();
  app.server.on('/v1/customer/restaurants', [
    homeAnswer([card(shamId, 'مطعم الشام')]),
  ]);
  before?.call(app);
  await app.pump(tester);
  // The terms open by themselves once (CU §4.7).
  if (find.byKey(const Key('terms-accept')).evaluate().isNotEmpty) {
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
  }
  return app;
}

FoxScene _scene(WidgetTester tester) => tester
    .widget<Fox>(
      find.descendant(of: find.byType(HomeSky), matching: find.byType(Fox)),
    )
    .scene;

List<String> _shown() => [
  for (final reason in _reasons)
    if (find.byKey(Key(reason.key)).evaluate().isNotEmpty) reason.key,
];

// CU §6.2 (owner, 2026-12-27): one message at a time, the strongest that holds.
void main() {
  for (final (i, strong) in _reasons.indexed) {
    for (final weak in _reasons.skip(i + 1)) {
      // One account answer holds one of them.
      if (strong.key.startsWith('account') && weak.key.startsWith('account')) {
        continue;
      }
      testWidgets('${strong.key} over ${weak.key}, which shows when it ends', (
        tester,
      ) async {
        final app = await _home(
          tester,
          before: (app) {
            strong.start(app);
            weak.start(app);
          },
        );
        if (weak.key == 'offline') {
          app.container.invalidate(homeProvider);
          await tester.pumpAndSettle();
        }
        expect(_shown(), [strong.key]);
        expect(_scene(tester), strong.scene ?? isNot(FoxScene.offline));

        unawaited(strong.end(app));
        await tester.pumpAndSettle();
        expect(_shown(), [weak.key]);
        if (weak.scene case final scene?) expect(_scene(tester), scene);

        unawaited(weak.end(app));
        await tester.pumpAndSettle();
        expect(_shown(), isEmpty);
        await app.done(tester);
      });
    }
  }

  testWidgets('the block comes before the dues, and they before the review', (
    tester,
  ) async {
    final app = await _home(
      tester,
      before: (app) => app.accountState(
        block: {'until': null, 'reason': 'مخالفة'},
        dues: {'amount': '25000', 'currency': 'TRY'},
        reviewStop: true,
      ),
    );
    expect(_shown(), ['account-blocked']);
    app.accountState(
      dues: {'amount': '25000', 'currency': 'TRY'},
      reviewStop: true,
    );
    app.container.invalidate(accountStateProvider);
    await tester.pumpAndSettle();
    expect(_shown(), ['account-dues']);
    await app.done(tester);
  });

  testWidgets('it lowers the scene, and gives the place back when it ends', (
    tester,
  ) async {
    final app = await _home(tester);
    final header = find.byType(HomeHeader);
    final before = tester.getTopLeft(header).dy;
    app.emergencyStop(active: true, browseMessage: 'نتوقف قليلاً');
    unawaited(app.container.read(emergencyStopProvider)!.check());
    await tester.pumpAndSettle();
    final strip = tester.getRect(find.byKey(const Key('emergency-stop')));
    expect(strip.top, 0);
    expect(tester.getTopLeft(header).dy, before + strip.height + 8);
    expect(
      tester.getTopLeft(find.byKey(const Key('place-pill'))).dy,
      greaterThan(strip.bottom),
    );

    // It holds while the page goes under it.
    await tester.drag(
      find.byKey(const Key('home-page')),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const Key('emergency-stop'))).dy, 0);

    app.emergencyStop();
    unawaited(app.container.read(emergencyStopProvider)!.check());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('emergency-stop')), findsNothing);
    await tester.drag(find.byKey(const Key('home-page')), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header).dy, before);
    await app.done(tester);
  });

  testWidgets('the fox who leaves goes under the scene, not over the page', (
    tester,
  ) async {
    final app = await _home(tester);
    app.emergencyStop(active: true);
    unawaited(app.container.read(emergencyStopProvider)!.check());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final clip = find.ancestor(
      of: find.byType(HomeSky),
      matching: find.byType(ClipRect),
    );
    expect(
      tester.getRect(clip.first).bottom,
      tester.getRect(find.byType(HomeSky)).bottom + FoxRadius.xl,
    );
    await tester.pumpAndSettle();
    await app.done(tester);
  });

  testWidgets('«إعادة المحاولة» reads the home again, busy meanwhile', (
    tester,
  ) async {
    final app = await _home(tester);
    app.server.on('/v1/customer/restaurants', [const FakeAnswer.none()]);
    app.container.invalidate(homeProvider);
    await tester.pumpAndSettle();
    expect(_shown(), ['offline']);
    expect(find.text('مطعم الشام'), findsOneWidget);

    app.server.on('/v1/customer/restaurants', [
      homeAnswer([card(shamId, 'مطعم الشام الجديد')]),
    ]);
    final gate = app.server.gate = Completer<void>();
    await tester.tap(find.byKey(const Key('offline-retry')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('جارٍ تحميل المطاعم'), findsWidgets);
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(_shown(), isEmpty);
    expect(find.text('مطعم الشام الجديد'), findsOneWidget);
    await app.done(tester);
  });

  test('the hours say the time, and the day when it is further', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    final now = DateTime.utc(2026, 11, 8, 20);
    expect(hoursText(l10n, _opensAt, now), 'نستقبل الطلبات من الساعة 9:00 ص');
    expect(
      hoursText(l10n, _opensAt.add(const Duration(days: 1)), now),
      'نستقبل الطلبات من الثلاثاء الساعة 9:00 ص',
    );
    expect(hoursText(l10n, null, now), 'لا نستقبل الطلبات الآن');
  });

  group('the fox of the hour', () {
    test('goes by the city, which is three hours ahead', () {
      FoxScene at(int hour) => foxOfTheHour(DateTime.utc(2026, 11, 8, hour));
      expect(at(1), FoxScene.night);
      expect(at(2), FoxScene.morning);
      expect(at(7), FoxScene.morning);
      expect(at(8), FoxScene.noon);
      expect(at(13), FoxScene.evening);
      expect(at(16), FoxScene.night);
      expect(at(23), FoxScene.night);
    });

    testWidgets('by the server\'s clock, and changes with it', (tester) async {
      var phone = DateTime.utc(2026, 11, 8, 20, 59);
      final app = TestApp(
        overrides: [
          serverClockProvider.overrideWithValue(
            // The phone is wrong by thirteen hours: it is 7:59 there.
            ServerClock(deviceNow: () => phone)
              ..offset = const Duration(hours: -13),
          ),
        ],
      )..keepPlace();
      app.server.on('/v1/customer/restaurants', [
        homeAnswer([card(shamId, 'مطعم الشام')]),
      ]);
      await app.pump(tester);
      expect(_scene(tester), FoxScene.morning);
      phone = phone.add(const Duration(minutes: 2));
      await tester.pump(const Duration(minutes: 1, seconds: 2));
      await tester.pumpAndSettle();
      expect(_scene(tester), FoxScene.noon);
      await app.done(tester);
    });

    testWidgets('and when the app is back after hours', (tester) async {
      var phone = DateTime.utc(2026, 11, 8, 2, 10);
      final app = TestApp(
        overrides: [
          serverClockProvider.overrideWithValue(
            ServerClock(deviceNow: () => phone),
          ),
        ],
      )..keepPlace();
      app.server.on('/v1/customer/restaurants', [
        homeAnswer([card(shamId, 'مطعم الشام')]),
      ]);
      await app.pump(tester);
      expect(_scene(tester), FoxScene.morning);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        // The phone's timers slept with it.
        if (state == AppLifecycleState.paused) {
          phone = phone.add(const Duration(hours: 15));
        }
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(_scene(tester), FoxScene.night);
      await app.done(tester);
    });
  });
}
