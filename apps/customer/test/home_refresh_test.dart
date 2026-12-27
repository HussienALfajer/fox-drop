import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart';
import 'package:customer/src/browsing/refresh.dart';
import 'package:customer/src/home/pull.dart';
import 'package:customer/src/location/delivery_point.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

const _home = '/v1/customer/restaurants';
const _phone = Size(390, 844);

FakeAnswer _answer(String name, {int more = 0}) => homeAnswer([
  card(shamId, name),
  for (var i = 10; i < 10 + more; i++)
    card('00000000-0000-4000-8000-0000000000$i', 'مطعم $i'),
]);

Future<TestApp> _open(
  WidgetTester tester, {
  int more = 0,
  bool signedIn = false,
}) async {
  final app = TestApp(signedIn: signedIn)..keepPlace();
  app.server.on(_home, [_answer('مطعم الشام', more: more)]);
  await app.pump(tester, size: _phone);
  tester.takeAnnouncements();
  return app;
}

Future<void> _another(TestApp app) => app.container
    .read(deliveryPointProvider.notifier)
    .usePin(const GeoPoint(36.2, 37.15));

List<String> _said(WidgetTester tester) => [
  for (final said in tester.takeAnnouncements()) said.message,
];

// CU §4.5, §8.1: what a new read of the home shows while it runs, and after.
void main() {
  group('after a change of the place', () {
    testWidgets('the old place\'s restaurants are gone while it is read', (
      tester,
    ) async {
      final app = await _open(tester);
      app.server.on(_home, [_answer('مطعم المكان الجديد')]);
      final check = app.server.gate = Completer<void>();
      int checks() => app.server.to('/v1/customer/location').length;
      final before = checks();
      unawaited(_another(app));
      for (var i = 0; i < 20 && checks() == before; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(checks(), before + 1);
      // The check of the place answers, the restaurants wait.
      final gate = app.server.gate = Completer<void>();
      check.complete();
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('مطعم الشام'), findsNothing);
      expect(find.byKey(const Key('home-loading')), findsOneWidget);
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(find.text('مطعم المكان الجديد'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('a failure at the old place is not the new one\'s', (
      tester,
    ) async {
      final app = await _open(tester);
      app.server.on(_home, [const FakeAnswer(500)]);
      await pullHome(tester);
      await tester.pumpAndSettle(const Duration(seconds: 1));
      app.server.on(_home, [_answer('مطعم المكان الجديد')]);
      final check = app.server.gate = Completer<void>();
      int checks() => app.server.to('/v1/customer/location').length;
      final before = checks();
      unawaited(_another(app));
      for (var i = 0; i < 20 && checks() == before; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      final gate = app.server.gate = Completer<void>();
      check.complete();
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('ask-reload')), findsNothing);
      expect(find.byKey(const Key('home-loading')), findsOneWidget);
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(find.text('مطعم المكان الجديد'), findsOneWidget);
      await app.done(tester);
    });

    for (final signedIn in [false, true]) {
      testWidgets('whose check has no answer asks again, '
          '${signedIn ? 'signed in' : 'as a guest'}', (tester) async {
        final app = await _open(tester, signedIn: signedIn);
        // Nothing kept fits it.
        app.device.values.removeWhere((key, _) => key.startsWith('browse_'));
        app.server.on('/v1/customer/location', [const FakeAnswer.none()]);
        unawaited(_another(app));
        await tester.pumpAndSettle();
        expect(find.text('تعذّر الاتصال بالخادم'), findsOneWidget);
        await app.done(tester);
      });
    }

    for (final (name, failure) in [
      ('an error', const FakeAnswer(500)),
      ('no answer', const FakeAnswer.none()),
    ]) {
      testWidgets('$name says so, with the place kept and a way out', (
        tester,
      ) async {
        final app = await _open(tester);
        app.server.on(_home, [failure]);
        unawaited(_another(app));
        await tester.pumpAndSettle();
        expect(find.text('مطعم الشام'), findsNothing);
        expect(find.text('تعذّر تحميل المطاعم'), findsOneWidget);
        expect(find.byKey(const Key('place-pill')), findsOneWidget);

        app.server.on(_home, [_answer('مطعم المكان الجديد')]);
        await tester.tap(find.byKey(const Key('ask-reload')));
        await tester.pumpAndSettle();
        expect(find.text('مطعم المكان الجديد'), findsOneWidget);
        await app.done(tester);
      });
    }
  });

  group('a pull', () {
    testWidgets('that brings the new list says so', (tester) async {
      final app = await _open(tester);
      await pullHome(tester);
      await tester.pumpAndSettle();
      expect(_said(tester), contains('حُدّثت القائمة'));
      await app.done(tester);
    });

    testWidgets('that fails says so and keeps the list; the next one waits '
        'for its own answer', (tester) async {
      final app = await _open(tester);
      app.server.on(_home, [const FakeAnswer(500)]);
      await pullHome(tester);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('تعذّر تحميل المطاعم'), findsOneWidget);
      expect(find.text('مطعم الشام'), findsOneWidget);
      expect(_said(tester), isNot(contains('حُدّثت القائمة')));
      await tester.pumpAndSettle(const Duration(seconds: 1));

      app.server.on(_home, [_answer('مطعم الشام الجديد')]);
      final gate = app.server.gate = Completer<void>();
      await pullHome(tester);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(app.container.read(homeRefreshProvider), isTrue);
      expect(tester.widget<PullMark>(find.byType(PullMark)).pull.reads, isTrue);
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(find.text('مطعم الشام الجديد'), findsOneWidget);
      expect(_said(tester), contains('حُدّثت القائمة'));
      await app.done(tester);
    });

    testWidgets('without an answer leaves the word to the message', (
      tester,
    ) async {
      final app = await _open(tester);
      app.server.on(_home, [const FakeAnswer.none()]);
      await pullHome(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('offline')), findsOneWidget);
      expect(find.text('تعذّر تحميل المطاعم'), findsNothing);
      expect(_said(tester), isNot(contains('حُدّثت القائمة')));
      await app.done(tester);
    });

    testWidgets('leaves the page its own movement while it reads', (
      tester,
    ) async {
      final app = await _open(tester, more: 30);
      final gate = app.server.gate = Completer<void>();
      await pullHome(tester);
      await tester.pump(const Duration(milliseconds: 400));
      final scroll = tester
          .widget<CustomScrollView>(find.byKey(const Key('home-page')))
          .controller!;
      await tester.fling(
        find.byKey(const Key('home-page')),
        const Offset(0, -200),
        3000,
      );
      final left = scroll.offset;
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(scroll.offset, greaterThan(left + 300));
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      await app.done(tester);
    });

    testWidgets('whose page goes from under the finger leaves no gap', (
      tester,
    ) async {
      final app = await _open(tester);
      final top = tester.getTopLeft(find.byKey(const Key('home-search'))).dy;
      final finger = await tester.startGesture(const Offset(195, 500));
      await finger.moveBy(const Offset(0, 40));
      await finger.moveBy(const Offset(0, 200));
      await tester.pump();
      app.server.on(_home, [const FakeAnswer(500)]);
      unawaited(_another(app));
      await tester.pumpAndSettle();
      await finger.up();
      app.server.on(_home, [_answer('مطعم المكان الجديد')]);
      await tester.tap(find.byKey(const Key('ask-reload')));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(const Key('home-search'))).dy, top);
      await app.done(tester);
    });
  });

  group('«عرض الكل»', () {
    testWidgets('that fails with nothing to show has the way out', (
      tester,
    ) async {
      final app = TestApp()..keepPlace();
      app.server.on(_home, [const FakeAnswer(500)]);
      await app.pump(tester, size: _phone);
      app.container.read(routerProvider).go('/sections/nearest');
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تحميل المطاعم'), findsOneWidget);
      app.server.on(_home, [
        homeAnswer(
          [card(shamId, 'مطعم الشام')],
          sections: [
            section('nearest', ids: [shamId]),
          ],
        ),
      ]);
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('مطعم الشام'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('gone since it was pressed goes back to every restaurant', (
      tester,
    ) async {
      final app = await _open(tester);
      app.container.read(routerProvider).go('/sections/offers');
      await tester.pumpAndSettle();
      await tester.tap(find.text('عرض كل المطاعم'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-page')), findsOneWidget);
      expect(find.text('مطعم الشام'), findsOneWidget);
      await app.done(tester);
    });
  });
}
