import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

// What running the app showed and the texts could not tell.
void main() {
  testWidgets('the card spans the phone, and the end is centred', (
    tester,
  ) async {
    const width = 390.0;
    final app = TestApp()..signInAnswers();
    await app.pump(tester, size: const Size(width, 844));
    app.container.read(routerProvider).go(signInFrom('/orders'));
    await tester.pumpAndSettle();
    await app.signIn(tester);

    final done = find.text('تم التحقق من رقمك');
    final card = find.ancestor(of: done, matching: find.byType(Material)).first;
    expect(tester.getSize(card).width, width);
    expect(tester.getCenter(done).dx, moreOrLessEquals(width / 2, epsilon: 1));
    await app.leaveSignIn(tester);
    await app.done(tester);
  });

  Future<TestApp> codeStep(WidgetTester tester, List<FakeAnswer> checks) async {
    final app = TestApp()..signInAnswers();
    app.server.on('/v1/customer/auth/sign-in', checks);
    await app.pump(tester, size: const Size(390, 844));
    app.container.read(routerProvider).go(signInFrom('/orders'));
    await tester.pumpAndSettle();
    await app.signIn(tester);
    return app;
  }

  testWidgets('each refused code shakes, not the first alone', (tester) async {
    final app = await codeStep(tester, [
      for (final left in [4, 3])
        FakeAnswer(400, {'error': 'wrong_code', 'attemptsLeft': left}),
    ]);
    int refusals() => tester.widget<Fox>(find.byType(Fox)).refusals;
    expect(refusals(), 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(EditableText), '111111');
    await tester.pumpAndSettle();
    expect(find.text('الرمز غير صحيح. المحاولات المتبقية: 3'), findsOneWidget);
    expect(refusals(), 2);
    await tester.pump(const Duration(seconds: 1));
    await app.done(tester);
  });

  // On a short phone the keyboard would hide the buttons under the line.
  testWidgets('the keyboard goes when there is nothing to type', (
    tester,
  ) async {
    final app = await codeStep(tester, [const FakeAnswer(500)]);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    bool typing() => tester
        .widget<EditableText>(find.byType(EditableText))
        .focusNode
        .hasFocus;
    expect(typing(), isFalse);
    // Another code can still be written over it.
    await tester.tap(find.byType(FoxCodeField));
    await tester.pumpAndSettle();
    expect(typing(), isTrue);
    await app.done(tester);
  });
}
