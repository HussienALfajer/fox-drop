import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Added after the review of DS.4, beside the locked buttons_test.dart.

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: ThemeData(extensions: const [FoxColors.light]),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Center(child: child),
    ),
  ),
);

void main() {
  testWidgets('a long label in a narrow parent gives way', (tester) async {
    await _pump(
      tester,
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: SizedBox(
          width: 160,
          child: FoxButton(
            label: 'إعادة إرسال رمز التحقق',
            onPressed: () {},
            size: FoxButtonSize.lg,
            icon: FoxIcons.plus,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(FoxButton)).width,
      lessThanOrEqualTo(160),
    );
    // The icon keeps its size when the text grows.
    expect(tester.getSize(find.byType(FoxIcon)), const Size.square(24));
  });

  testWidgets('two buttons sit side by side in a Row', (tester) async {
    await _pump(
      tester,
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FoxButton(
            label: 'إلغاء',
            onPressed: () {},
            tone: FoxButtonTone.outline,
          ),
          FoxButton(label: 'تأكيد', onPressed: () {}),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('إلغاء'), findsOneWidget);
  });

  testWidgets('a button gives its intrinsic size', (tester) async {
    await _pump(
      tester,
      IntrinsicWidth(
        child: FoxButton(label: 'إضافة', onPressed: () {}, icon: FoxIcons.plus),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading blocks the keyboard too', (tester) async {
    var taps = 0;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await _pump(
      tester,
      FoxButton(
        label: 'تأكيد الطلب',
        onPressed: () => taps++,
        loading: true,
        focusNode: focus,
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(taps, 0);
  });

  testWidgets('a disabled price button shows the disabled look', (
    tester,
  ) async {
    await _pump(
      tester,
      const SizedBox(
        width: 328,
        child: FoxPriceButton(
          label: 'إرسال الطلب',
          amount: '250',
          onPressed: null,
        ),
      ),
    );
    expect(
      tester.widget<Text>(find.text('إرسال الطلب')).style?.color,
      FoxColors.light.textSecondary,
    );
    expect(
      tester.widget<Text>(find.text('250')).style?.color,
      FoxColors.light.textSecondary,
    );
  });
}
