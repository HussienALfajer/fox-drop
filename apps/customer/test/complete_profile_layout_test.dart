import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/router.dart';
import 'package:customer/src/scenery/order_pill.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'pictures.dart';
import 'support.dart';

const _large = Size(390, 844);
const _small = Size(360, 640);

Future<TestApp> _details(
  WidgetTester tester, {
  required Size size,
  List<FakeAnswer> saves = const [],
}) async {
  final app = TestApp(signedIn: true);
  app.server.on('/v1/customer/profile', [
    const FakeAnswer(200, {
      'completed': false,
      'profile': null,
      'phone': '+963944123456',
    }),
    ...saves,
  ]);
  await app.pump(tester, size: size);
  app.container
      .read(routerProvider)
      .go('/complete-profile?from=${Uri.encodeQueryComponent('/checkout')}');
  await tester.pumpAndSettle();
  return app;
}

double _fox(WidgetTester tester) => tester.getSize(find.byType(Fox)).height;

void main() {
  for (final size in [_large, _small]) {
    for (final text in [1.0, 1.3]) {
      final short = size == _small;
      testWidgets('every error, with and without the keyboard, on '
          '${size.width.round()}×${size.height.round()} at $text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = text;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final app = await _details(tester, size: size);
        final save = find.text('حفظ والعودة إلى الطلب');
        expect(save.hitTestable(), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('profile-last-name')),
          'الحلبي2',
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('profile-problem')), findsNWidgets(4));
        // The button stays under the card, and he keeps his place.
        expect(save.hitTestable(), findsOneWidget);
        expect(_fox(tester), greaterThanOrEqualTo(short ? 78 : 92));
        await picture(tester, 'every error');

        await tester.tap(find.byKey(const Key('profile-first-name')));
        showKeyboard(tester, short ? 236 : 290);
        await tester.pumpAndSettle();
        expect(save.hitTestable(), findsNothing);
        expect(_fox(tester), greaterThanOrEqualTo(short ? 104 : 150));
        expect(
          find.byKey(const Key('profile-first-name')).hitTestable(),
          findsOneWidget,
        );
        await picture(tester, 'every error, typing');
        await app.done(tester);
      });
    }
  }

  testWidgets('the pill stands on a tall phone alone', (tester) async {
    final app = await _details(tester, size: _large);
    expect(find.byType(OrderPill), findsOneWidget);
    tester.view.physicalSize = _small;
    await tester.pumpAndSettle();
    expect(find.byType(OrderPill), findsNothing);
    await app.done(tester);
  });

  testWidgets('a line parts the button from a card that scrolls', (
    tester,
  ) async {
    final app = await _details(tester, size: _large);
    BoxBorder? line() =>
        (tester
                    .widget<DecoratedBox>(find.byKey(const Key('profile-foot')))
                    .decoration
                as BoxDecoration)
            .border;
    expect(line(), isNull);
    tester.view.physicalSize = const Size(360, 500);
    await tester.pumpAndSettle();
    expect(line(), isNotNull);
    await app.done(tester);
  });

  testWidgets('every place to tap is 48 high', (tester) async {
    final app = await _details(tester, size: _large);
    for (final each in [
      find.byType(FoxTextField),
      find.byType(FoxPickField),
      find.byKey(const Key('profile-terms')),
      find.widgetWithText(FoxButton, 'اقرأها'),
    ]) {
      for (var at = 0; at < each.evaluate().length; at++) {
        expect(tester.getSize(each.at(at)).height, greaterThanOrEqualTo(48));
      }
    }
    await app.done(tester);
  });

  testWidgets('with less motion nothing moves', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final app = await _details(tester, size: _large);
    await tester.tap(find.text('حفظ والعودة إلى الطلب'));
    // One frame shows the errors, and one the scroll to the first.
    await tester.pump();
    await tester.pump();
    await tester.pump();
    (Rect, Rect) places() => (
      tester.getRect(find.text('أكمل بياناتك')),
      tester.getRect(find.byType(Fox)),
    );
    final at = places();
    await tester.pumpAndSettle();
    expect(places(), at);
    await app.done(tester);
  });

  testWidgets('a screen reader hears what is wrong with each', (tester) async {
    final handle = tester.ensureSemantics();
    final app = await _details(tester, size: _large);
    await tester.tap(find.text('حفظ والعودة إلى الطلب'));
    await tester.pumpAndSettle();
    expect(
      find.semantics.byPredicate(
        (node) => node.getSemanticsData().hint == 'اكتب اسمك',
      ),
      findsOne,
    );
    expect(
      find.semantics.byPredicate(
        (node) =>
            node.getSemanticsData().hint == 'وافق على الشروط لتتابع' &&
            node.getSemanticsData().validationResult ==
                SemanticsValidationResult.invalid,
      ),
      findsOne,
    );
    expect(find.bySemanticsLabel('اقرأ الشروط وسياسة الخصوصية'), findsOne);
    handle.dispose();
    await app.done(tester);
  });
}
