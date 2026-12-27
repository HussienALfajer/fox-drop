import 'dart:async';

import 'package:core_auth/core_auth.dart';
import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/auth.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

const _code = '/v1/customer/auth/code';
const _signIn = '/v1/customer/auth/sign-in';

String _location(TestApp app) =>
    app.container.read(routerProvider).state.uri.toString();

FoxScene _scene(WidgetTester tester) =>
    tester.widget<Fox>(find.byType(Fox)).scene;

String _field(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).controller.text;

SignInState _state(TestApp app) => app.container.read(customerAuth.signIn);

FakeAnswer _refused(String error, {int status = 400, int? left, int? after}) =>
    FakeAnswer(status, {
      'error': error,
      'attemptsLeft': ?left,
      'retryAfterSec': ?after,
    });

/// A guest on the sign-in screen that «طلباتي» opens, with nothing under it.
Future<TestApp> _open(
  WidgetTester tester, {
  void Function(TestApp app)? before,
  Size size = const Size(390, 844),
}) async {
  final app = TestApp()..signInAnswers();
  app.server.on('/v1/customer/contact', [
    const FakeAnswer(200, {'phone': '+963911111111', 'whatsapp': '+90532'}),
  ]);
  before?.call(app);
  await app.pump(tester, size: size);
  app.container.read(routerProvider).go(signInFrom('/orders'));
  await tester.pumpAndSettle();
  return app;
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(EditableText), text);
  await tester.pumpAndSettle();
}

Future<void> _send(WidgetTester tester, [String number = '0944123456']) async {
  await _type(tester, number);
  await tester.tap(find.text('إرسال الرمز'));
  await tester.pumpAndSettle();
}

/// WhatsApp puts [text] on the clipboard and the customer comes back.
Future<void> _comeBackWith(WidgetTester tester, String text) async {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    return call.method == 'Clipboard.getData' ? {'text': text} : null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
}

// CU-2 (CU §5.2): the approved screen, one text and one drawing for each thing
// that can happen.
void main() {
  group('the number', () {
    for (final (number, text) in [
      ('', 'أدخل رقم هاتفك.'),
      ('944123', 'ينقص 3 أرقام.'),
      ('09441234567', 'الرقم أطول من المعتاد. تأكّد منه.'),
      ('0112345678', 'هذا رقم أرضي. أدخل رقم جوال عليه واتساب.'),
      ('0844123456', 'أدخل رقم جوال يبدأ بـ 9.'),
      ('+999123456', 'رمز الدولة غير معروف.'),
    ]) {
      testWidgets('«$number» is not sent: $text', (tester) async {
        final app = await _open(tester);
        expect(_scene(tester), FoxScene.numberAsk);
        expect(find.text('سنرسل لك رمزاً على واتساب'), findsOneWidget);
        await _send(tester, number);
        expect(find.text(text), findsOneWidget);
        expect(_scene(tester), FoxScene.numberShort);
        expect(app.server.to(_code), isEmpty);
        // Typing again starts anew.
        await _type(tester, '09');
        expect(find.text(text), findsNothing);
        expect(_scene(tester), FoxScene.numberAsk);
        await app.done(tester);
      });
    }

    for (final (answer, text, scene, support) in [
      (
        _refused('not_on_whatsapp'),
        'هذا الرقم غير مسجّل على واتساب، اكتب رقماً آخر',
        FoxScene.numberNotOnWhatsapp,
        false,
      ),
      (
        const FakeAnswer.none(),
        'تعذّر الاتصال بالخادم، حاول مرة أخرى',
        FoxScene.offline,
        false,
      ),
      (
        const FakeAnswer(500),
        'تعذّر إرسال الرمز الآن، حاول بعد قليل.',
        FoxScene.codeNotSent,
        false,
      ),
      (
        const FakeAnswer(502),
        'تعذّر إرسال الرمز الآن، حاول بعد قليل.',
        FoxScene.codeNotSent,
        false,
      ),
      (
        _refused('unavailable', status: 503),
        'تعذّر إرسال الرمز الآن، حاول بعد قليل.',
        FoxScene.codeNotSent,
        false,
      ),
      (
        _refused('hourly_limit', status: 429, after: 300),
        'طلبات كثيرة، حاول بعد 5 دقائق',
        FoxScene.codeAttemptsSpent,
        false,
      ),
      (
        _refused('ip_limit', status: 429, after: 60),
        'طلبات كثيرة، حاول بعد دقيقة واحدة',
        FoxScene.codeAttemptsSpent,
        false,
      ),
      (
        _refused('daily_limit', status: 429, after: 9000),
        'تجاوزت عدد المحاولات المسموح، حاول غداً أو تواصل مع الدعم',
        FoxScene.codeAttemptsSpent,
        true,
      ),
      (
        _refused('abroad_limit', status: 429, after: 9000),
        'بلغنا حدّ الرموز اليومي للأرقام خارج سوريا وتركيا. حاول غداً، أو '
            'استعمل رقماً سورياً أو تركياً.',
        FoxScene.codeAttemptsSpent,
        true,
      ),
      (
        _refused('app_check_failed', status: 403),
        'تعذّر التحقق من هذا التطبيق. حدّثه من المتجر وحاول مرة أخرى، أو '
            'تواصل مع الدعم.',
        FoxScene.appNotVerified,
        true,
      ),
    ]) {
      testWidgets('${answer.status} ${answer.body}: ${scene.name}', (
        tester,
      ) async {
        final app = await _open(
          tester,
          before: (app) => app.server.on(_code, [answer]),
        );
        await _send(tester);
        expect(find.text(text), findsOneWidget);
        expect(_scene(tester), scene);
        expect(
          find.text('اتصال بالدعم'),
          support ? findsOneWidget : findsNothing,
        );
        // The number stays, to be sent again or changed.
        expect(_field(tester), '944123456');
        if (support) {
          await tester.tap(find.text('اتصال بالدعم'));
          expect(app.launched.single.toString(), 'tel:+963911111111');
        }
        await app.done(tester);
      });
    }

    testWidgets('loses its 0 when it is whole, and sends once', (tester) async {
      final app = await _open(tester);
      await _type(tester, '0944123456');
      await tester.pump(const Duration(milliseconds: 700));
      expect(_field(tester), '944123456');
      await _send(tester, '0944123456');
      expect(app.bodyOf(_code)['phone'], '+963944123456');
      await app.done(tester);
    });

    testWidgets('pasted with another country’s code moves the country', (
      tester,
    ) async {
      final app = await _open(tester);
      await _type(tester, '+90 532 123 45 67');
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('+90'), findsOneWidget);
      expect(_field(tester), '5321234567');
      expect(find.text('عرفنا الدولة من رمزها: تركيا.'), findsOneWidget);
      await tester.tap(find.text('إرسال الرمز'));
      await tester.pumpAndSettle();
      expect(app.bodyOf(_code)['phone'], '+905321234567');
      await app.done(tester);
    });

    testWidgets('a slow Saudi number never becomes a Falklands one', (
      tester,
    ) async {
      final app = await _open(
        tester,
        before: (app) => app.device.values['sign_in.country'] = 'SA',
      );
      // Eight digits are a whole number of another country on the way.
      await _type(tester, '50051234');
      await tester.pump(const Duration(seconds: 2));
      expect(_field(tester), '50051234');
      expect(find.text('+966'), findsOneWidget);
      expect(_state(app).reading.e164, isNull);
      await _type(tester, '500512345');
      await tester.tap(find.text('إرسال الرمز'));
      await tester.pumpAndSettle();
      expect(app.bodyOf(_code)['phone'], '+966500512345');
      await app.done(tester);
    });

    testWidgets('starts with the country of the selected point’s city', (
      tester,
    ) async {
      final app = await browsingApp(
        tester,
        before: (app) => app.server.on('/v1/customer/platform', [
          const FakeAnswer(200, {
            'updateNeed': 'none',
            'maintenance': false,
            'phoneDefaultCountry': 'TR',
          }),
        ]),
      );
      app.container.read(routerProvider).go(signInFrom('/orders'));
      await tester.pumpAndSettle();
      final asked = app.server.to('/v1/customer/platform').last.uri;
      expect(asked.queryParameters['latitude'], '36.5862');
      expect(find.text('+90'), findsOneWidget);
      await app.done(tester);
    });
  });

  group('the country', () {
    testWidgets('is picked from the list, for the digits typed', (
      tester,
    ) async {
      final app = await _open(
        tester,
        before: (app) => app.device.values['sign_in.country'] = 'DE',
      );
      await _type(tester, '5321234567');
      await tester.tap(find.text('+49'));
      await tester.pumpAndSettle();
      // Syria and Turkey first, then the last one used.
      double y(String name) => tester.getTopLeft(find.text(name)).dy;
      expect(y('سوريا'), lessThan(y('تركيا')));
      expect(y('تركيا'), lessThan(y('ألمانيا')));
      expect(y('ألمانيا'), lessThan(y('كل الدول')));
      await tester.tap(find.text('تركيا'));
      await tester.pumpAndSettle();
      expect(find.text('+90'), findsOneWidget);
      expect(_field(tester), '5321234567');
      expect(_state(app).reading.e164, '+905321234567');
      await app.done(tester);
    });

    testWidgets('a search with no result says what to try', (tester) async {
      final app = await _open(tester);
      await tester.tap(find.text('+963'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last, 'قققق');
      await tester.pumpAndSettle();
      expect(
        find.text(
          'لا دولة بهذا الاسم أو الرمز. جرّب جزءاً من اسمها بالعربية أو '
          'الإنجليزية، أو رمز الاتصال مثل 963.',
        ),
        findsOneWidget,
      );
      await app.done(tester);
    });
  });

  group('the code', () {
    testWidgets('says where it went, and submits by itself at six digits', (
      tester,
    ) async {
      final app = await _open(tester);
      await _send(tester);
      expect(_scene(tester), FoxScene.codeSent);
      expect(find.textContaining('أرسلنا الرمز إلى واتساب'), findsOneWidget);
      expect(find.textContaining('إعادة الإرسال بعد'), findsOneWidget);
      expect(find.text('تأكيد'), findsNothing);
      await _type(tester, '48291');
      expect(app.server.to(_signIn), isEmpty);
      await _type(tester, '482913');
      expect(app.bodyOf(_signIn)['code'], '482913');
      expect(_scene(tester), FoxScene.numberVerified);
      expect(find.text('تم التحقق من رقمك'), findsOneWidget);
      await app.done(tester);
    });

    for (final (answer, text, scene, open) in [
      (
        _refused('wrong_code', left: 4),
        'الرمز غير صحيح. المحاولات المتبقية: 4',
        FoxScene.codeWrong,
        true,
      ),
      (
        _refused('code_expired'),
        'انتهت صلاحية الرمز، اطلب رمزاً جديداً',
        FoxScene.codeExpired,
        true,
      ),
      (
        _refused('attempts_used', left: 0),
        'استنفدت محاولات هذا الرمز، اطلب رمزاً جديداً',
        FoxScene.codeAttemptsSpent,
        false,
      ),
    ]) {
      testWidgets('refused as ${scene.name}: the digits go', (tester) async {
        final app = await _open(
          tester,
          before: (app) => app.server.on(_signIn, [answer]),
        );
        await _send(tester);
        await _type(tester, '000000');
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(text), findsOneWidget);
        expect(_scene(tester), scene);
        expect(_field(tester), isEmpty);
        expect(
          tester.widget<FoxCodeField>(find.byType(FoxCodeField)).state,
          open ? FoxCodeState.bad : FoxCodeState.closed,
        );
        await app.done(tester);
      });
    }

    // The code is not to blame: it stays, with a way to try it again.
    for (final (answer, text, scene) in [
      (
        const FakeAnswer.none(),
        'تعذّر الاتصال بالخادم، حاول مرة أخرى',
        FoxScene.offline,
      ),
      (
        const FakeAnswer(500),
        'تعذّر التحقق الآن بسبب عطل عندنا، وليس في رمزك. حاول مرة أخرى.',
        FoxScene.codeNotSent,
      ),
    ]) {
      testWidgets('${answer.status} while it is checked: ${scene.name}', (
        tester,
      ) async {
        final app = await _open(
          tester,
          before: (app) {
            final signedIn = app.server.routes[_signIn]!.single;
            app.server.on(_signIn, [answer, signedIn]);
          },
        );
        await _send(tester);
        await _type(tester, '482913');
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(text), findsOneWidget);
        expect(_scene(tester), scene);
        expect(_field(tester), '482913');
        expect(
          tester.widget<FoxCodeField>(find.byType(FoxCodeField)).state,
          FoxCodeState.open,
        );
        await tester.tap(find.text('إعادة المحاولة'));
        await tester.pumpAndSettle();
        expect(app.server.to(_signIn), hasLength(2));
        expect(find.text('تم التحقق من رقمك'), findsOneWidget);
        await app.done(tester);
      });
    }

    testWidgets('a late one has its own line, and can be sent again', (
      tester,
    ) async {
      final app = await _open(
        tester,
        before: (app) =>
            app.server.on(_code, [TestApp.codeSent(0), TestApp.codeSent()]),
      );
      await _send(tester);
      expect(_scene(tester), FoxScene.codeNotArrived);
      expect(
        find.text('لم يصل بعد؟ تأكد أن واتساب يعمل على هذا الرقم'),
        findsOneWidget,
      );
      await _type(tester, '4');
      expect(_scene(tester), FoxScene.codeSent);
      await tester.tap(find.text('إعادة الإرسال'));
      await tester.pumpAndSettle();
      expect(app.server.to(_code), hasLength(2));
      expect(_field(tester), isEmpty);
      expect(find.textContaining('إعادة الإرسال بعد'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('closed and no new one sent: the line says both', (
      tester,
    ) async {
      final app = await _open(
        tester,
        before: (app) {
          app.server.on(_code, [
            TestApp.codeSent(0),
            _refused('hourly_limit', status: 429, after: 720),
            TestApp.codeSent(),
          ]);
          app.server.on(_signIn, [_refused('attempts_used', left: 0)]);
        },
      );
      await _send(tester);
      await _type(tester, '000000');
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('إعادة الإرسال'));
      await tester.pumpAndSettle();
      expect(
        find.text('استنفدت محاولات هذا الرمز. طلبات كثيرة، حاول بعد 12 دقيقة'),
        findsOneWidget,
      );
      await tester.tap(find.text('إعادة الإرسال'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<FoxCodeField>(find.byType(FoxCodeField)).state,
        FoxCodeState.open,
      );
      expect(_scene(tester), FoxScene.codeSent);
      await app.done(tester);
    });

    testWidgets('«تعديل الرقم» goes back to the number, kept', (tester) async {
      final app = await _open(tester);
      await _send(tester);
      await tester.tap(find.text('تعديل الرقم'));
      await tester.pumpAndSettle();
      expect(_field(tester), '944123456');
      expect(_scene(tester), FoxScene.numberAsk);
      await app.done(tester);
    });

    testWidgets('is offered from the clipboard on Android', (tester) async {
      final app = await _open(tester);
      await _send(tester);
      await _comeBackWith(tester, 'رمز الدخول إلى FOX DROP: 482913');
      await tester.tap(find.text('لصق الرمز 482913'));
      await tester.pumpAndSettle();
      expect(app.bodyOf(_signIn)['code'], '482913');
      await app.done(tester);
    });

    for (final other in ['+963 944 123456', '1234567', 'اطلب 482913 و 12']) {
      testWidgets('«$other» on the clipboard is no code', (tester) async {
        final app = await _open(tester);
        await _send(tester);
        await _comeBackWith(tester, other);
        expect(find.textContaining('لصق الرمز'), findsNothing);
        await app.done(tester);
      });
    }

    testWidgets('the clipboard is never read on an iPhone', (tester) async {
      final app = await _open(tester);
      await _send(tester);
      await _comeBackWith(tester, '482913');
      expect(find.textContaining('لصق الرمز'), findsNothing);
      await app.done(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group('who leads here', () {
    for (final (path, title) in [
      ('/orders', 'سجّل الدخول لترى طلباتك'),
      ('/account', 'سجّل الدخول لتحفظ عناوينك وأكوادك ومفضلتك'),
      ('/account/addresses', 'سجّل الدخول لتحفظ عناوينك'),
      ('/codes', 'سجّل الدخول لترى أكوادك'),
      ('/codes?code=FOX20', 'سجّل الدخول لتستخدم الكود FOX20'),
      ('/notifications', 'سجّل الدخول لترى إشعاراتك'),
      ('/restaurants/$shamId/price-report', 'سجّل الدخول لتبلغ عن سعر مختلف'),
    ]) {
      testWidgets('$path, and back to it', (tester) async {
        final app = TestApp()..signInAnswers();
        await app.pump(tester);
        final router = app.container.read(routerProvider);
        // A tab holds its own invitation, whose button leads here.
        final tab = const {'/orders', '/account'}.contains(path);
        tab ? router.go(path) : unawaited(router.push<void>(path));
        await tester.pumpAndSettle();
        if (tab) {
          await tester.tap(find.byKey(const Key('tab-sign-in')));
          await tester.pumpAndSettle();
        }
        expect(find.text(title), findsOneWidget);
        await app.signIn(tester);
        // The step stays up until it ends.
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('تم التحقق من رقمك'), findsOneWidget);
        await app.leaveSignIn(tester);
        expect(_location(app), path);
        // Home is still under it, or beside it.
        expect(router.canPop(), !tab);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(_location(app), '/');
        await app.done(tester);
      });
    }

    testWidgets('closing goes back to where the guest was', (tester) async {
      final app = TestApp();
      await app.pump(tester);
      app.container.read(routerProvider).push<void>('/notifications');
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('إغلاق'));
      await tester.pumpAndSettle();
      expect(_location(app), '/');
      await app.done(tester);
    });

    testWidgets('closing with nothing under it goes home', (tester) async {
      final app = await _open(tester);
      await tester.tap(find.bySemanticsLabel('إغلاق'));
      await tester.pumpAndSettle();
      expect(_location(app), '/');
      await app.done(tester);
    });

    for (final from in ['https://evil.test/', '//evil.test', 'orders']) {
      testWidgets('«$from» is no place to return to', (tester) async {
        final app = TestApp()..signInAnswers();
        await app.pump(tester);
        app.container
            .read(routerProvider)
            .go(
              Uri(path: '/sign-in', queryParameters: {'from': from}).toString(),
            );
        await tester.pumpAndSettle();
        expect(find.text('سجّل الدخول لتختار من عناوينك'), findsOneWidget);
        await app.signIn(tester);
        await app.leaveSignIn(tester);
        expect(_location(app), '/');
        await app.done(tester);
      });
    }

    testWidgets('a new account is told its details come next', (tester) async {
      final app = await _open(
        tester,
        before: (app) => app.signInAnswers(fresh: true),
      );
      await app.signIn(tester);
      expect(find.text('بقيت بياناتك، ثم نعيدك إلى حيث كنت'), findsOneWidget);
      await app.leaveSignIn(tester);
      expect(_location(app), startsWith('/complete-profile'));
      await app.done(tester);
    });

    testWidgets('a pending version of the terms waits for the verified step', (
      tester,
    ) async {
      final app = await _open(
        tester,
        before: (app) => app.terms(version: 2, body: 'الجديدة', pending: true),
      );
      await app.signIn(tester);
      expect(find.text('تم التحقق من رقمك'), findsOneWidget);
      await app.leaveSignIn(tester);
      expect(find.text('الجديدة'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('a signed-in customer has nothing to do here', (tester) async {
      final app = TestApp(signedIn: true);
      await app.pump(tester);
      app.container.read(routerProvider).go('/sign-in?from=%2Fcart');
      await tester.pumpAndSettle();
      expect(_location(app), '/cart');
      await app.done(tester);
    });
  });

  // Q26, U20: the whole app follows the phone.
  for (final brightness in Brightness.values) {
    testWidgets('the theme is the phone’s: ${brightness.name}', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final app = await _open(tester);
      final colors = Theme.of(
        tester.element(find.byType(FoxPhoneField)),
      ).extension<FoxColors>()!;
      expect(
        colors,
        brightness == Brightness.dark ? FoxColors.night : FoxColors.day,
      );
      await app.done(tester);
    });
  }

  // A small phone with its keyboard open and the text at 130%: the test font
  // is wider than any other, so what fits here fits on a phone.
  for (final (name, codes, checks, text)
      in <(String, List<FakeAnswer>?, List<FakeAnswer>?, String?)>[
        ('the number', null, null, null),
        (
          'a limit',
          [_refused('abroad_limit', status: 429, after: 9)],
          null,
          null,
        ),
        (
          'an unknown app',
          [_refused('app_check_failed', status: 403)],
          null,
          null,
        ),
        ('the code', [TestApp.codeSent()], null, '48'),
        (
          'a failed check',
          [TestApp.codeSent()],
          [const FakeAnswer(500)],
          '482913',
        ),
        ('the end', [TestApp.codeSent()], null, '482913'),
      ]) {
    testWidgets('$name fits 360 × 640 at 130%, clear of the close button', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final app = await _open(
        tester,
        size: const Size(360, 640),
        before: (app) {
          if (codes != null) app.server.on(_code, codes);
          if (checks != null) app.server.on(_signIn, checks);
        },
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      if (codes != null) await _send(tester);
      if (text != null) {
        await _type(tester, text);
      }
      expect(tester.takeException(), isNull);
      final close = find.bySemanticsLabel('إغلاق');
      final fox = find.byType(Fox);
      if (close.evaluate().isNotEmpty) {
        expect(tester.getTopLeft(close).dy, greaterThanOrEqualTo(0));
        if (fox.evaluate().isNotEmpty) {
          expect(tester.getRect(fox).overlaps(tester.getRect(close)), isFalse);
        }
      }
      await app.done(tester);
    });
  }
}
