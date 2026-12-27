import 'package:core_auth/testing.dart';
import 'package:core_push/testing.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:customer/src/notifications/notifications.dart';
import 'package:customer/src/notifications/notifications_screen.dart';
import 'package:customer/src/notifications/push.dart';
import 'package:customer/src/orders/order_screen.dart';
import 'package:customer/src/router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _orderId = '00000000-0000-4000-8000-0000000000e1';

String _location(TestApp app) => app.container
    .read(routerProvider)
    .routerDelegate
    .currentConfiguration
    .uri
    .toString();

Future<TestApp> _notifications(
  WidgetTester tester,
  List<Map<String, Object?>> list,
) async {
  final app = TestApp(signedIn: true);
  app.server.on('/v1/customer/notifications', [
    FakeAnswer(200, {'notifications': list}),
  ]);
  await app.pump(tester);
  await tester.tap(find.byKey(const Key('open-account')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('open-notifications')));
  await tester.pumpAndSettle();
  return app;
}

// CU §13 «الإشعارات»: the pushes of the last 30 days, newest first, as the
// server answers them; a tap opens its target (CU §14).
void main() {
  testWidgets('lists the pushes as the server orders them', (tester) async {
    await _notifications(tester, [
      {
        'id': 'n-2',
        'at': '2026-11-08T09:05:00.000Z',
        'body': 'طلبك في الطريق إليك مع سامر',
        'data': {'target': 'order', 'orderId': _orderId},
      },
      {
        'id': 'n-1',
        'at': '2026-11-08T08:40:00.000Z',
        'body': 'المطعم يحضّر طلبك. يصل حوالي 12:20 م',
        'data': {'target': 'order', 'orderId': _orderId},
      },
    ]);

    expect(find.text('الإشعارات'), findsWidgets);
    final tiles = tester.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect((tiles[0].title! as Text).data, 'طلبك في الطريق إليك مع سامر');
    expect(
      (tiles[1].title! as Text).data,
      'المطعم يحضّر طلبك. يصل حوالي 12:20 م',
    );
    // On the city's clock (UTC+3).
    expect((tiles[0].subtitle! as Text).data, '08/11/2026 12:05 م');
  });

  testWidgets('a tap opens its order', (tester) async {
    final app = await _notifications(tester, [
      {
        'id': 'n-1',
        'at': '2026-11-08T08:40:00.000Z',
        'body': 'المطعم يحضّر طلبك. يصل حوالي 12:20 م',
        'data': {'target': 'order', 'orderId': _orderId},
      },
    ]);
    await tester.tap(find.byKey(const Key('notification-n-1')));
    await tester.pumpAndSettle();
    final screen = tester.widget<OrderScreen>(find.byType(OrderScreen));
    expect(screen.orderId, _orderId);
    await app.done(tester);
  });

  testWidgets('none in 30 days: his place, and a way to the restaurants', (
    tester,
  ) async {
    final app = await _notifications(tester, []);
    expect(find.text('لا إشعارات بعد'), findsOneWidget);
    expect(
      find.text('سنخبرك هنا عن طلباتك والعروض القريبة منك.'),
      findsOneWidget,
    );
    expect(
      tester.widget<Fox>(find.byType(Fox).last).scene,
      FoxScene.noNotifications,
    );
    await tester.tap(find.text('تصفّح المطاعم'));
    await tester.pumpAndSettle();
    expect(_location(app), '/');
    await app.done(tester);
  });

  // CU §8.1: the server keeps no read state, so the phone does.
  group('the bell', () {
    Map<String, Object?> push(String id, String at) => {
      'id': id,
      'at': at,
      'body': 'طلبك في الطريق إليك مع سامر',
      'data': <String, String>{},
    };
    final two = [
      push('n-2', '2026-11-08T09:05:00.000Z'),
      push('n-1', '2026-11-08T08:40:00.000Z'),
    ];
    final bell = find.byKey(const Key('home-bell'));
    final count = find.byKey(const Key('home-bell-count'));

    Future<TestApp> home(
      WidgetTester tester, {
      bool signedIn = true,
      Map<String, String> kept = const {},
      FakePush? push,
    }) async {
      final app = TestApp(
        signedIn: signedIn,
        overrides: [if (push != null) pushProvider.overrideWithValue(push)],
      )..keepPlace();
      app.device.values.addAll(kept);
      app.server.on('/v1/customer/notifications', [
        FakeAnswer(200, {'notifications': two}),
      ]);
      await app.pump(tester);
      return app;
    }

    testWidgets('counts what is new, and none after a look', (tester) async {
      final app = await home(tester);
      expect(
        find.bySemanticsLabel('الإشعارات، إشعاران جديدان'),
        findsOneWidget,
      );
      expect(
        find.descendant(of: count, matching: find.text('2')),
        findsOneWidget,
      );
      await tester.tap(bell);
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
      await tester.tap(find.byKey(const Key('page-back')));
      await tester.pumpAndSettle();
      expect(count, findsNothing);
      expect(find.bySemanticsLabel('الإشعارات'), findsOneWidget);

      // One more after the look.
      app.server.on('/v1/customer/notifications', [
        FakeAnswer(200, {
          'notifications': [push('n-3', '2026-11-08T10:00:00.000Z'), ...two],
        }),
      ]);
      app.container.invalidate(notificationsProvider);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: count, matching: find.text('1')),
        findsOneWidget,
      );
      await app.done(tester);
    });

    testWidgets('keeps each account\'s look for itself', (tester) async {
      final seen = {
        NotificationsSeen.key('another'): '2026-11-09T00:00:00.000Z',
      };
      final app = await home(tester, kept: seen);
      expect(
        find.descendant(of: count, matching: find.text('2')),
        findsOneWidget,
      );
      await app.done(tester);
    });

    testWidgets('remembers the look at the next start', (tester) async {
      final first = await home(tester);
      await tester.tap(bell);
      await tester.pumpAndSettle();
      final kept = Map.of(first.device.values);
      await first.done(tester);
      await tester.pumpWidget(const SizedBox.shrink());

      final again = await home(tester, kept: kept);
      expect(bell, findsOneWidget);
      expect(count, findsNothing);
      await again.done(tester);
    });

    testWidgets('counts one that arrives while the app is open', (
      tester,
    ) async {
      final phone = FakePush();
      final app = await home(tester, push: phone);
      app.server.on('/v1/customer/notifications', [
        FakeAnswer(200, {
          'notifications': [push('n-3', '2026-11-08T10:00:00.000Z'), ...two],
        }),
      ]);
      phone.receive(const {'target': 'home'});
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: count, matching: find.text('3')),
        findsOneWidget,
      );
      await app.done(tester);
    });

    testWidgets('is not there for a guest', (tester) async {
      final app = await home(tester, signedIn: false);
      expect(find.byKey(const Key('home-search')), findsOneWidget);
      expect(bell, findsNothing);
      expect(app.server.to('/v1/customer/notifications'), isEmpty);
      await app.done(tester);
    });
  });

  testWidgets('a failed read is read again', (tester) async {
    final app = TestApp(signedIn: true);
    app.server.on('/v1/customer/notifications', [
      const FakeAnswer(503, {'error': 'unavailable'}),
      const FakeAnswer(200, {'notifications': <Object>[]}),
    ]);
    await app.pump(tester);
    await tester.tap(find.byKey(const Key('open-account')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-notifications')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حاول مجدداً'));
    await tester.pumpAndSettle();
    expect(find.text('لا إشعارات بعد'), findsOneWidget);
  });

  testWidgets('a guest signs in, then sees them', (tester) async {
    final app = TestApp()..signInAnswers();
    app.server.on('/v1/customer/notifications', [
      const FakeAnswer(200, {'notifications': <Object>[]}),
    ]);
    await app.pump(tester);
    app.container.read(routerProvider).go('/notifications');
    await tester.pumpAndSettle();
    expect(find.text('سجّل الدخول لترى إشعاراتك'), findsOneWidget);
    expect(app.server.to('/v1/customer/notifications'), isEmpty);
    await app.signIn(tester);
    await app.leaveSignIn(tester);
    expect(_location(app), '/notifications');
    expect(find.text('لا إشعارات بعد'), findsOneWidget);
  });
}
