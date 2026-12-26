import 'dart:async';

import 'package:core_auth/core_auth.dart';
import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/auth.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

const _signIn = '/v1/customer/auth/sign-in';
const _profile = '/v1/customer/profile';
const _restaurant = '/restaurants/$shamId';

final _incomplete = FakeAnswer(200, const {
  'completed': false,
  'phone': '+963944123456',
  'profile': null,
});

GoRouter _router(TestApp app) => app.container.read(routerProvider);

String _location(TestApp app) => _router(app).state.uri.toString();

bool _typing(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

FoxButton _button(WidgetTester tester, String label) =>
    tester.widget(find.widgetWithText(FoxButton, label));

/// A guest who came from a restaurant's page, with home under it.
Future<TestApp> _fromRestaurant(WidgetTester tester, TestApp app) async {
  await app.pump(tester, size: const Size(390, 844));
  unawaited(_router(app).push<void>(_restaurant));
  await tester.pumpAndSettle();
  unawaited(_router(app).push<void>(signInFrom(_restaurant)));
  await tester.pumpAndSettle();
  return app;
}

// Two things at once on the sign-in screen, and slow answers around it.
void main() {
  testWidgets('nothing else is asked while a code is checked', (tester) async {
    final app = TestApp()..signInAnswers(resendAfterSec: 0);
    app.server.on(_signIn, [const FakeAnswer(500)]);
    await _fromRestaurant(tester, app);
    await tester.enterText(find.byType(EditableText), '0944123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('إرسال الرمز'));
    await tester.pumpAndSettle();

    final gate = app.server.gate = Completer();
    await tester.enterText(find.byType(EditableText), '482913');
    await tester.pump(const Duration(milliseconds: 300));
    expect(_button(tester, 'إعادة الإرسال').onPressed, isNull);
    expect(_button(tester, 'تعديل الرقم').onPressed, isNull);

    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(_button(tester, 'تعديل الرقم').onPressed, isNotNull);
    await app.done(tester);
  });

  testWidgets('a new code in place of a closed one is typed at once', (
    tester,
  ) async {
    final app = TestApp()..signInAnswers(resendAfterSec: 0);
    app.server.on(_signIn, [
      const FakeAnswer(400, {'error': 'attempts_used'}),
    ]);
    await _fromRestaurant(tester, app);
    await app.signIn(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('إعادة الإرسال'));
    await tester.pumpAndSettle();
    expect(_typing(tester), isTrue);

    // The same by way of the number.
    await tester.enterText(find.byType(EditableText), '482913');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('تعديل الرقم'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إرسال الرمز'));
    await tester.pumpAndSettle();
    expect(find.byType(FoxCodeField), findsOneWidget);
    expect(_typing(tester), isTrue);
    await app.done(tester);
  });

  testWidgets('another app cannot open it with its own words', (tester) async {
    final platform = tester.platformDispatcher
      ..defaultRouteNameTestValue = '/sign-in?from=%2F&restaurant=words';
    addTearDown(platform.clearDefaultRouteNameTestValue);
    final app = TestApp();
    await app.pump(tester);
    expect(_location(app), '/');
    await app.done(tester);
  });

  testWidgets('a profile that is not read keeps the way back', (tester) async {
    final app = TestApp()..signInAnswers();
    app.server.on(_profile, [const FakeAnswer(500)]);
    await _fromRestaurant(tester, app);
    await app.signIn(tester);
    await app.leaveSignIn(tester);
    expect(_location(app), _restaurant);
    expect(_router(app).canPop(), isTrue);
    await app.done(tester);
  });

  // The server answers `pending` for every account that has accepted nothing,
  // so the terms can stand over the place by then.
  for (final pending in [false, true]) {
    testWidgets('a new account read late still returns where it was, '
        'terms pending: $pending', (tester) async {
      final app = TestApp()..signInAnswers();
      app.terms(pending: pending);
      app.server.on(_profile, [const FakeAnswer(500), _incomplete]);
      await _fromRestaurant(tester, app);
      await app.signIn(tester);
      await app.leaveSignIn(tester);
      expect(_location(app), pending ? '/terms' : _restaurant);
      // The failed read is read again by itself.
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      final at = Uri.parse(_location(app));
      expect(at.path, '/complete-profile');
      expect(at.queryParameters['from'], _restaurant);
      await app.done(tester);
    });
  }

  testWidgets('a new account has home under the place it returns to', (
    tester,
  ) async {
    final app = await _fromRestaurant(
      tester,
      TestApp()..signInAnswers(fresh: true),
    );
    await app.signIn(tester);
    await app.leaveSignIn(tester);
    expect(_location(app), startsWith('/complete-profile'));
    app.completedProfile();
    await tester.enterText(find.byKey(const Key('profile-first-name')), 'سامر');
    await tester.tap(find.text('ذكر'));
    await tester.tap(find.byKey(const Key('profile-terms')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(_location(app), _restaurant);
    expect(_router(app).canPop(), isTrue);
    await app.done(tester);
  });

  testWidgets('closed while a code is checked, a new account is still asked '
      'for its details', (tester) async {
    final app = TestApp()..signInAnswers(fresh: true);
    await _fromRestaurant(tester, app);
    await tester.enterText(find.byType(EditableText), '0944123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('إرسال الرمز'));
    await tester.pumpAndSettle();
    final gate = app.server.gate = Completer();
    await tester.enterText(find.byType(EditableText), '482913');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.bySemanticsLabel('إغلاق'));
    await tester.pump(const Duration(milliseconds: 20));
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(app.container.read(customerAuth.session).value, isA<SignedIn>());
    final at = Uri.parse(_location(app));
    expect(at.path, '/complete-profile');
    expect(at.queryParameters['from'], _restaurant);
    await app.done(tester);
  });
}
