import 'dart:async';

import 'package:core_time/core_time.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/platform.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

// CU §4.2: the version check at launch and when the app resumes.
void main() {
  testWidgets('sends the app version and blocks below the minimum', (
    tester,
  ) async {
    final app = TestApp();
    app.platform(updateNeed: 'required', updateMessage: 'حدّث من المتجر');
    await app.pump(tester);
    expect(find.text('يلزم تحديث التطبيق'), findsOneWidget);
    expect(find.text('حدّث من المتجر'), findsOneWidget);
    final request = app.server.to('/v1/customer/platform').single;
    expect(request.uri.queryParameters['version'], '0.1.0');
  });

  testWidgets('lifts the block when a later check answers no update', (
    tester,
  ) async {
    final app = TestApp();
    app.platform(updateNeed: 'required');
    await app.pump(tester);
    expect(find.text('يلزم تحديث التطبيق'), findsOneWidget);
    app.platform();
    unawaited(app.container.read(platformCheckProvider).check());
    await tester.pumpAndSettle();
    expect(find.text('يلزم تحديث التطبيق'), findsNothing);
  });

  testWidgets('offers a newer version in a banner the customer dismisses', (
    tester,
  ) async {
    final app = TestApp();
    app.platform(updateNeed: 'suggested');
    await app.pump(tester);
    expect(find.text('يتوفر إصدار أحدث من التطبيق.'), findsOneWidget);
    await tester.tap(find.text('لاحقاً'));
    await tester.pumpAndSettle();
    expect(find.text('يتوفر إصدار أحدث من التطبيق.'), findsNothing);
    expect(find.byType(MaterialBanner), findsNothing);
  });

  // CU §4.7: the server says when it opens, and its clock is the one that
  // counts, whatever the phone's says.
  group('the hours of the place\'s city', () {
    final serverNow = DateTime.utc(2026, 11, 8, 5, 50);
    final opensAt = DateTime.utc(2026, 11, 8, 6);

    testWidgets('are read with the place, and again when it opens', (
      tester,
    ) async {
      final app = TestApp(
        overrides: [
          // A phone three hours behind.
          serverClockProvider.overrideWithValue(
            ServerClock(
              deviceNow: () => serverNow.subtract(const Duration(hours: 3)),
            )..offset = const Duration(hours: 3),
          ),
        ],
      )..keepPlace();
      app.platform(hours: (open: false, opensAt: opensAt.toIso8601String()));
      await app.pump(tester);
      final hours = app.server
          .to('/v1/customer/platform')
          .where((asked) => asked.uri.queryParameters.containsKey('latitude'))
          .toList();
      expect(hours, isNotEmpty);
      expect(app.container.read(platformHoursProvider).open, isFalse);

      app.platform(hours: (open: true, opensAt: null));
      await tester.pump(const Duration(minutes: 9));
      await tester.pumpAndSettle();
      expect(app.container.read(platformHoursProvider).open, isFalse);
      await tester.pump(const Duration(minutes: 1, seconds: 2));
      await tester.pumpAndSettle();
      expect(app.container.read(platformHoursProvider).open, isTrue);
      await app.done(tester);
    });

    testWidgets('are read again while it is open: no answer says when it '
        'closes', (tester) async {
      final app = TestApp()..keepPlace();
      app.platform(hours: (open: true, opensAt: null));
      await app.pump(tester);
      app.platform(hours: (open: false, opensAt: null));
      await tester.pump(const Duration(minutes: 6));
      await tester.pumpAndSettle();
      expect(app.container.read(platformHoursProvider).open, isFalse);
      await app.done(tester);
    });
  });
}
