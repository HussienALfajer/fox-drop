import 'dart:async';

import 'package:core_auth/core_auth.dart';
import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/auth.dart';
import 'package:customer/src/home_screen.dart';
import 'package:customer/src/platform.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

const _orderId = '00000000-0000-4000-8000-000000000301';

GoRouter _router(TestApp app) => app.container.read(routerProvider);

String? _at(TestApp app) => placeOnTop(_router(app));

Future<void> _press(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// The phone's back; false when the app would close.
Future<bool> _back(WidgetTester tester) async {
  var closed = false;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'SystemNavigator.pop') closed = true;
      return null;
    },
  );
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  return !closed;
}

Map<String, Object?> _summary(int n, {String status = 'delivered'}) => {
  'id': '00000000-0000-4000-8000-${'$n'.padLeft(12, '0')}',
  'number': '${10400 + n}',
  'restaurant': {'id': shamId, 'nameAr': 'مطعم الشام', 'nameEn': null},
  'placedAt': '2026-11-07T12:00:00.000Z',
  'status': status,
  'active': false,
  'total': try_(14000),
  'redelivery': false,
  'lines': [
    {'name': 'شاورما', 'quantity': 2},
  ],
  'orderAgain': true,
};

/// A served home with more restaurants than a phone shows.
Future<TestApp> _open(
  WidgetTester tester, {
  bool signedIn = false,
  void Function(TestApp app)? before,
}) async {
  final app = TestApp(signedIn: signedIn)..keepPlace();
  app.server.on('/v1/customer/restaurants', [
    FakeAnswer(200, {
      'restaurants': [
        for (var n = 0; n < 20; n++)
          card(
            '00000000-0000-4000-8000-0000000001${'$n'.padLeft(2, '0')}',
            'مطعم $n',
          ),
      ],
      'sections': <Object?>[],
    }),
  ]);
  app.server.on('/v1/customer/orders', [
    const FakeAnswer(200, {'orders': <Object>[], 'next': null}),
  ]);
  app.server.on('/v1/customer/contact', [
    const FakeAnswer(200, {'phone': null, 'whatsapp': null}),
  ]);
  before?.call(app);
  await app.pump(tester, size: const Size(390, 844));
  return app;
}

final _bar = find.byType(FoxNavBar);

// CU §6.1, §5.1: the four tabs.
void main() {
  testWidgets('each tab keeps its place, and home goes to its top', (
    tester,
  ) async {
    final app = await _open(tester);
    // The rows gone past the top are not built: the page itself says where it is.
    double first() => -tester
        .widget<CustomScrollView>(find.byKey(const Key('home-page')))
        .controller!
        .offset;
    final top = first();
    await tester.drag(find.text('مطعم 3'), const Offset(0, -600));
    await tester.pumpAndSettle();
    final scrolled = first();
    expect(scrolled, lessThan(top - 300));

    await _press(tester, 'open-search');
    expect(_at(app), '/search');
    await tester.enterText(find.byKey(const Key('search-box')), 'شا');
    await _press(tester, 'open-home');
    expect(first(), scrolled);
    expect(tester.testTextInput.isVisible, isFalse);
    await _press(tester, 'open-search');
    expect(find.text('شا'), findsWidgets);

    await _press(tester, 'open-home');
    await _press(tester, 'open-home');
    expect(first(), top);
    await app.done(tester);
  });

  testWidgets('the phone’s back: over the tab, then home, then out', (
    tester,
  ) async {
    final app = await _open(tester, signedIn: true);
    await _press(tester, 'open-account');
    await _press(tester, 'open-favourites');
    expect(_bar, findsNothing);
    expect(await _back(tester), isTrue);
    expect(_at(app), '/account');
    expect(await _back(tester), isTrue);
    expect(_at(app), '/');
    expect(await _back(tester), isFalse);
    await app.done(tester);
  });

  testWidgets('what opens over a tab covers the bar', (tester) async {
    final app = await _open(tester);
    expect(_bar, findsOneWidget);
    await tester.tap(find.text('مطعم 0'));
    await tester.pumpAndSettle();
    expect(_bar, findsNothing);
    await _back(tester);
    expect(_bar, findsOneWidget);
    await app.done(tester);
  });

  group('a guest', () {
    for (final (tab, path, invitation) in [
      ('open-my-orders', '/orders', 'سجّل الدخول لترى طلباتك'),
      ('open-account', '/account', 'سجّل الدخول لتحفظ عناوينك وأكوادك ومفضلتك'),
    ]) {
      testWidgets('is invited inside $path, and comes back to it', (
        tester,
      ) async {
        final app = await _open(tester, before: (app) => app.signInAnswers());
        await _press(tester, tab);
        expect(find.text(invitation), findsOneWidget);
        expect(_bar, findsOneWidget);
        expect(app.server.to('/v1/customer/orders'), isEmpty);
        await _press(tester, 'tab-sign-in');
        expect(_bar, findsNothing);
        await app.signIn(tester);
        await app.leaveSignIn(tester);
        expect(_at(app), path);
        expect(find.byKey(const Key('tab-sign-in')), findsNothing);
        await app.done(tester);
      });
    }

    testWidgets('a new account comes back to the tab after its details', (
      tester,
    ) async {
      final app = await _open(tester);
      returnTo(_router(app), '/orders');
      await tester.pumpAndSettle();
      expect(_at(app), '/orders');
      expect(_bar, findsOneWidget);
      expect(await _back(tester), isTrue);
      expect(_at(app), '/');
      await app.done(tester);
    });

    for (final path in [
      '/account/profile',
      '/account/addresses',
      '/codes?code=FOX20',
      '/notifications',
    ]) {
      testWidgets('$path still leads to the sign-in', (tester) async {
        final app = await _open(tester);
        _router(app).go(path);
        await tester.pumpAndSettle();
        expect(_at(app), '/sign-in');
        await app.done(tester);
      });
    }
  });

  // «تعديل السلة» (CU §10.2): one cart, with a way back from it, whether
  // checkout was opened from it or stands alone after «أكمل بياناتك».
  for (final (from, open) in <(String, void Function(GoRouter))>[
    ('the cart', (router) => router.push<void>('/cart')),
    ('nowhere', (router) => router.go('/checkout')),
  ]) {
    testWidgets('checkout from $from goes to the cart with home under it', (
      tester,
    ) async {
      final app = await _open(tester, signedIn: true);
      open(_router(app));
      await tester.pumpAndSettle();
      if (_at(app) != '/checkout') {
        unawaited(_router(app).push<void>('/checkout'));
        await tester.pumpAndSettle();
      }
      expect(_at(app), '/checkout');
      backToCart(_router(app));
      await tester.pumpAndSettle();
      expect(_at(app), '/cart');
      expect(await _back(tester), isTrue);
      expect(_at(app), '/');
      await app.done(tester);
    });
  }

  group('a link has home, or its tab, under it', () {
    for (final (path, under) in [
      ('/orders/$_orderId', '/'),
      ('/codes?code=FOX20', '/'),
      ('/restaurants/$shamId', '/'),
      ('/account/addresses', '/account'),
    ]) {
      testWidgets(path, (tester) async {
        final app = await _open(tester, signedIn: true);
        _router(app).go(path);
        await tester.pumpAndSettle();
        expect(_at(app), Uri.parse(path).path);
        expect(_bar, findsNothing);
        expect(await _back(tester), isTrue);
        expect(_at(app), under);
        expect(_bar, findsOneWidget);
        await app.done(tester);
      });
    }
  });

  testWidgets('no orders: the way to the restaurants', (tester) async {
    final app = await _open(tester, signedIn: true);
    await _press(tester, 'open-my-orders');
    expect(find.text('لم تطلب شيئاً بعد'), findsOneWidget);
    await tester.tap(find.text('تصفّح المطاعم'));
    await tester.pumpAndSettle();
    expect(_at(app), '/');
    await app.done(tester);
  });

  testWidgets('«طلباتي» opened again reads what changed', (tester) async {
    final app = await _open(
      tester,
      signedIn: true,
      before: (app) => app.server.on('/v1/customer/orders', [
        FakeAnswer(200, {
          'orders': [_summary(1)],
          'next': null,
        }),
        FakeAnswer(200, {
          'orders': [_summary(2), _summary(1)],
          'next': null,
        }),
        const FakeAnswer(500),
      ]),
    );
    await _press(tester, 'open-my-orders');
    expect(find.textContaining('10401'), findsOneWidget);
    await _press(tester, 'open-home');
    await _press(tester, 'open-my-orders');
    expect(find.textContaining('10402'), findsOneWidget);
    expect(find.textContaining('10401'), findsOneWidget);
    // A failed one changes nothing.
    await _press(tester, 'open-home');
    await _press(tester, 'open-my-orders');
    expect(find.textContaining('10402'), findsOneWidget);
    // «حسابي» leads to the same tab.
    app.server.on('/v1/customer/orders', [
      FakeAnswer(200, {
        'orders': [_summary(3), _summary(2), _summary(1)],
        'next': null,
      }),
    ]);
    await _press(tester, 'open-account');
    await _press(tester, 'account-my-orders');
    expect(_at(app), '/orders');
    expect(find.textContaining('10403'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('another account never sees the first one’s orders', (
    tester,
  ) async {
    final app = await _open(
      tester,
      signedIn: true,
      before: (app) => app.server.on('/v1/customer/orders', [
        FakeAnswer(200, {
          'orders': [_summary(1)],
          'next': null,
        }),
      ]),
    );
    await _press(tester, 'open-my-orders');
    expect(find.textContaining('10401'), findsOneWidget);
    app.container
        .read(customerAuth.session.notifier)
        .end(SessionEndReason.signedOut)
        .ignore();
    await tester.pumpAndSettle();
    expect(find.textContaining('10401'), findsNothing);
    expect(find.byKey(const Key('tab-sign-in')), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('«البحث» without a place asks for one', (tester) async {
    final app = TestApp();
    await app.pump(tester, size: const Size(390, 844));
    await _press(tester, 'open-search');
    expect(find.byKey(const Key('search-box')), findsNothing);
    expect(
      find.text('حدّد مكان التوصيل أولاً، لنبحث في المطاعم التي توصل إليك.'),
      findsOneWidget,
    );
    await tester.tap(find.text('تحديد المكان'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byKey(const Key('ask-here')), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('the update screen covers the tabs, also under an order', (
    tester,
  ) async {
    final app = await _open(tester, signedIn: true);
    _router(app).go('/orders/$_orderId');
    await tester.pumpAndSettle();
    app.platform(updateNeed: 'required');
    app.container.read(platformCheckProvider).check().ignore();
    await tester.pumpAndSettle();
    // An order is never hidden (CU §4.2).
    expect(_at(app), '/orders/$_orderId');
    await _back(tester);
    expect(_at(app), '/blocked');
    expect(find.text('يلزم تحديث التطبيق'), findsOneWidget);
    expect(_bar, findsNothing);
    await app.done(tester);
  });
}
