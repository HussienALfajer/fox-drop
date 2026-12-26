import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:customer/src/profile/profile.dart';
import 'package:customer/src/router.dart';
import 'package:customer/src/scenery/order_pill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

const _path = '/v1/customer/profile';

const _incomplete = FakeAnswer(200, {
  'completed': false,
  'profile': null,
  'phone': '+963944123456',
});

const _saved = FakeAnswer(200, {
  'completed': true,
  'phone': '+963944123456',
  'profile': {
    'firstName': 'ليان',
    'lastName': null,
    'gender': 'female',
    'birthday': null,
  },
});

GoRouter _router(TestApp app) => app.container.read(routerProvider);

String _location(TestApp app) => _router(app).state.uri.toString();

/// A new account on «أكمل بياناتك», with [saves] as the answers to come. It
/// came [from] a place of the app.
Future<TestApp> _details(
  WidgetTester tester, {
  String from = '/',
  List<FakeAnswer> saves = const [_saved],
}) async {
  final app = TestApp(signedIn: true);
  app.server.on(_path, [_incomplete, ...saves]);
  // As wide as the other screens' tests: home, where a save can lead, is not
  // designed yet and its bar needs it with the test font.
  await app.pump(tester);
  if (from != '/') {
    _router(app).go(
      Uri(
        path: '/complete-profile',
        queryParameters: {'from': from},
      ).toString(),
    );
    await tester.pumpAndSettle();
  }
  expect(find.text('أكمل بياناتك'), findsOneWidget);
  return app;
}

Future<void> _fill(WidgetTester tester, {String first = 'ليان'}) async {
  await tester.enterText(find.byKey(const Key('profile-first-name')), first);
  await _closeKeyboard(tester);
  await _tap(tester, find.text('أنثى'));
  await _tap(tester, find.byKey(const Key('profile-terms')));
}

Future<void> _closeKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Fox _fox(WidgetTester tester) => tester.widget(find.byType(Fox));

List<Object?> _sent(TestApp app) => [
  for (final request in app.server.to(_path))
    if (request.method == 'PUT') request.data,
];

void main() {
  // CU-3 (CU §19): the details are required, but for the last name and the
  // birthday.
  testWidgets('each missing thing has its text and its fox', (tester) async {
    final app = await _details(tester);
    expect(_fox(tester).scene, FoxScene.detailsAsk);
    expect(_fox(tester).board!.ask, 'اسمك؟');
    // Nothing is wrong before the first «حفظ».
    await tester.enterText(
      find.byKey(const Key('profile-last-name')),
      'الحلبي2',
    );
    await _closeKeyboard(tester);
    expect(find.byKey(const Key('profile-problem')), findsNothing);
    expect(_fox(tester).scene, FoxScene.detailsAsk);

    await _tap(tester, find.text('حفظ'));
    expect(find.text('اكتب اسمك'), findsOneWidget);
    expect(find.text('الكنية: حروف فقط، من 2 إلى 30'), findsOneWidget);
    expect(find.text('اختر الجنس'), findsOneWidget);
    expect(find.text('وافق على الشروط لتتابع'), findsOneWidget);
    expect(_fox(tester).scene, FoxScene.detailsMissing);
    expect(_fox(tester).board!.failed, isFalse);
    expect(_sent(app), isEmpty);

    // From then on they follow what is typed.
    await tester.enterText(find.byKey(const Key('profile-first-name')), 'ل');
    await tester.pumpAndSettle();
    expect(find.text('اكتب اسمك'), findsNothing);
    expect(find.text('الاسم: حروف فقط، من 2 إلى 30'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile-last-name')), '');
    await _fill(tester);
    expect(find.byKey(const Key('profile-problem')), findsNothing);
    expect(_fox(tester).scene, FoxScene.detailsAsk);
    await app.done(tester);
  });

  testWidgets('the first thing missing comes into sight', (tester) async {
    final app = await _details(tester);
    tester.view.physicalSize = const Size(360, 560);
    await tester.pumpAndSettle();
    await _fill(tester);
    await _tap(tester, find.byKey(const Key('profile-terms')));
    await tester.enterText(find.byKey(const Key('profile-first-name')), 'ل');
    await _closeKeyboard(tester);
    await tester.ensureVisible(find.byKey(const Key('profile-terms')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('profile-first-name')).hitTestable(),
      findsOneWidget,
    );
    await app.done(tester);
  });

  testWidgets('the board follows the names', (tester) async {
    final app = await _details(tester);
    await tester.enterText(find.byKey(const Key('profile-first-name')), 'ليان');
    await tester.enterText(
      find.byKey(const Key('profile-last-name')),
      'الحلبي',
    );
    await tester.pump();
    expect(_fox(tester).board!.first, 'ليان');
    expect(_fox(tester).board!.last, 'الحلبي');
    await app.done(tester);
  });

  testWidgets('the keyboard goes on to the last name, then closes', (
    tester,
  ) async {
    final app = await _details(tester);
    bool typing(String key) => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(EditableText),
          ),
        )
        .focusNode
        .hasFocus;
    await tester.enterText(find.byKey(const Key('profile-first-name')), 'ليان');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(typing('profile-last-name'), isTrue);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(typing('profile-last-name'), isFalse);
    await app.done(tester);
  });

  group('the birthday', () {
    testWidgets('can be skipped', (tester) async {
      final app = await _details(tester);
      await _fill(tester);
      await _tap(tester, find.text('حفظ'));
      expect((_sent(app).single! as Map)['birthday'], isNull);
      await app.done(tester);
    });

    testWidgets('is chosen, shown as chosen and sent', (tester) async {
      final app = await _details(tester);
      await _fill(tester);
      final today = syriaToday(app.container.read(serverClockProvider).now());
      await _tap(tester, find.text('اختر التاريخ'));
      await turnBirthday(tester, today: today, day: 15, month: 3, year: 1998);
      await _tap(tester, find.text('تم'));
      expect(find.text('15/03/1998'), findsOneWidget);
      await _tap(tester, find.text('حفظ'));
      expect((_sent(app).single! as Map)['birthday'], '1998-03-15');
      await app.done(tester);
    });

    testWidgets('is taken away again', (tester) async {
      final app = await _details(tester);
      await _fill(tester);
      final today = syriaToday(app.container.read(serverClockProvider).now());
      await _tap(tester, find.text('اختر التاريخ'));
      await turnBirthday(tester, today: today, day: 15, month: 3, year: 1998);
      await _tap(tester, find.text('تم'));
      await _tap(tester, find.text('15/03/1998'));
      await _tap(tester, find.text('إزالة التاريخ'));
      expect(find.text('اختر التاريخ'), findsOneWidget);
      await _tap(tester, find.text('حفظ'));
      final sent = _sent(app).single! as Map;
      expect(sent, containsPair('birthday', null));
      await app.done(tester);
    });

    testWidgets('refused by the server says so under it', (tester) async {
      final app = await _details(
        tester,
        saves: [
          const FakeAnswer(400, {'error': 'invalid_birthday'}),
        ],
      );
      await _fill(tester);
      final today = syriaToday(app.container.read(serverClockProvider).now());
      await _tap(tester, find.text('اختر التاريخ'));
      await turnBirthday(tester, today: today, day: 15, month: 3, year: 1998);
      await _tap(tester, find.text('تم'));
      await _tap(tester, find.text('حفظ'));
      expect(find.text('اختر تاريخاً قبل اليوم'), findsOneWidget);
      expect(_fox(tester).scene, FoxScene.detailsMissing);
      expect(_fox(tester).board!.failed, isFalse);

      // Another day is not the refused one.
      await _tap(tester, find.text('15/03/1998'));
      await turnBirthday(tester, today: today, day: 14);
      await _tap(tester, find.text('تم'));
      expect(find.text('اختر تاريخاً قبل اليوم'), findsNothing);
      await app.done(tester);
    });
  });

  testWidgets('the terms are read with nothing typed lost', (tester) async {
    final app = await _details(tester);
    await _fill(tester);
    await _tap(tester, find.text('اقرأها'));
    expect(_location(app), '/terms');
    expect(find.text('شروط FOX DROP'), findsOneWidget);
    _router(app).pop();
    await tester.pumpAndSettle();
    expect(find.text('ليان'), findsWidgets);
    await _tap(tester, find.text('حفظ'));
    expect((_sent(app).single! as Map)['gender'], 'female');
    await app.done(tester);
  });

  group('a save that fails', () {
    testWidgets('with no answer: the lost connection, and a second try', (
      tester,
    ) async {
      final app = await _details(
        tester,
        saves: [const FakeAnswer.none(), _saved],
      );
      await _fill(tester);
      await _tap(tester, find.text('حفظ'));
      expect(find.text('تعذّر الاتصال بالخادم، حاول مرة أخرى'), findsOneWidget);
      expect(_fox(tester).scene, FoxScene.offline);
      expect(find.text('ليان'), findsOneWidget);

      await _tap(tester, find.text('حفظ'));
      expect(_sent(app), hasLength(2));
      expect(_location(app), '/');
      await app.done(tester);
    });

    testWidgets('through our fault: the badge on the board', (tester) async {
      final app = await _details(tester, saves: [const FakeAnswer(500)]);
      await _fill(tester);
      await _tap(tester, find.text('حفظ'));
      expect(
        find.text('لم تُحفظ بياناتك بسبب عطل عندنا. حاول مرة أخرى.'),
        findsOneWidget,
      );
      expect(_fox(tester).scene, FoxScene.detailsMissing);
      expect(_fox(tester).board!.failed, isTrue);

      await tester.enterText(
        find.byKey(const Key('profile-first-name')),
        'لينا',
      );
      await tester.pumpAndSettle();
      expect(_fox(tester).scene, FoxScene.detailsAsk);
      expect(_fox(tester).board!.failed, isFalse);
      await app.done(tester);
    });
  });

  testWidgets('a second «حفظ» while it saves sends nothing, and nothing '
      'changes', (tester) async {
    final app = await _details(tester);
    await _fill(tester);
    final gate = app.server.gate = Completer();
    await tester.tap(find.text('حفظ'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('جارٍ الحفظ'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('جارٍ الحفظ'), warnIfMissed: false);
    await tester.tap(find.text('ذكر'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect((_sent(app).single! as Map)['gender'], 'female');
    await app.done(tester);
  });

  group('where it leads', () {
    testWidgets('from checkout it speaks of the order', (tester) async {
      final app = await _details(tester, from: '/checkout');
      expect(find.text('خطوة أخيرة، ليصل طلبك باسمك'), findsOneWidget);
      expect(find.text('حفظ والعودة إلى الطلب'), findsOneWidget);
      expect(find.byType(OrderPill), findsOneWidget);
      // The errors take the pill's place.
      await _tap(tester, find.text('حفظ والعودة إلى الطلب'));
      expect(find.byType(OrderPill), findsNothing);
      await app.done(tester);
    });

    testWidgets('from elsewhere it speaks of the account, and returns there '
        'with home under it', (tester) async {
      const from = '/restaurants/$shamId';
      final app = await _details(tester, from: from);
      expect(find.text('خطوة أخيرة ليكتمل حسابك'), findsOneWidget);
      expect(find.byType(OrderPill), findsNothing);
      await _fill(tester);
      await _tap(tester, find.text('حفظ'));
      expect(_location(app), from);
      expect(_router(app).canPop(), isTrue);
      await app.done(tester);
    });

    testWidgets('a place outside the app is refused', (tester) async {
      final app = await _details(tester, from: '//evil.example');
      await _fill(tester);
      await _tap(tester, find.text('حفظ'));
      expect(_location(app), '/');
      await app.done(tester);
    });

    testWidgets('it has no closing button', (tester) async {
      final app = await _details(tester);
      expect(find.byType(FoxRoundButton), findsNothing);
      await app.done(tester);
    });
  });

  testWidgets('an app stopped before the details shows them again', (
    tester,
  ) async {
    final app = await _details(tester);
    expect(_location(app), startsWith('/complete-profile'));
    await app.done(tester);
  });
}
