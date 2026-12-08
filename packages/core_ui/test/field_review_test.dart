import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

// The review's findings on DS.6 (docs/slices/DS.6-wave-1-components-in-
// flutter.md): selection in the fields, layouts at a large text size, and a
// stepper button that does nothing never looking active.

Future<void> _pumpScaled(WidgetTester tester, Widget child) => pumpFox(
  tester,
  MediaQuery(
    data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
    child: child,
  ),
);

void main() {
  testWidgets('a long press on typed text shows the copy and paste menu', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'شارع النصر');
    addTearDown(controller.dispose);
    await pumpFox(
      tester,
      SizedBox(
        width: 328,
        child: FoxTextField(label: 'العنوان', controller: controller),
      ),
    );
    await tester.longPress(find.byType(EditableText));
    await tester.pumpAndSettle();
    expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
  });

  testWidgets('a tap on a field focuses it', (tester) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await pumpFox(
      tester,
      SizedBox(
        width: 328,
        child: FoxTextField(label: 'العنوان', focusNode: focus),
      ),
    );
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('the amount field fits its numeral at 130% text', (tester) async {
    await _pumpScaled(
      tester,
      SizedBox(
        width: 328,
        child: FoxAmountField(
          caption: 'المبلغ المستلم',
          currency: '₺',
          controller: TextEditingController(text: '1250'),
        ),
      ),
    );
    // The numeral's line is taller than 52 at 130%: the row grows with it.
    expect(
      tester.getSize(find.byType(EditableText)).height,
      greaterThan(FoxSize.size52),
    );
  });

  testWidgets('a two-digit quantity is not cut at 130% text', (tester) async {
    for (final size in FoxQuantityStepperSize.values) {
      await _pumpScaled(
        tester,
        FoxQuantityStepper(
          quantity: 99,
          size: size,
          incrementLabel: '+',
          decrementLabel: '-',
          removeLabel: 'x',
          onIncrement: () {},
          onDecrement: () {},
          onRemove: () {},
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(FittedBox), findsOneWidget);
    }
  });

  testWidgets('a long value in a narrow number card does not overflow', (
    tester,
  ) async {
    await _pumpScaled(
      tester,
      const SizedBox(
        width: 160,
        child: FoxNumberCard(
          caption: 'المبلغ',
          value: '1,250,000',
          unit: 'ل.س',
          size: FoxNumberCardSize.lg,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bin without onRemove takes the disabled look', (tester) async {
    await pumpFox(
      tester,
      FoxQuantityStepper(
        quantity: 1,
        incrementLabel: '+',
        decrementLabel: '-',
        removeLabel: 'حذف',
        onIncrement: () {},
        onDecrement: () {},
      ),
    );
    final icon = tester
        .widgetList<FoxIcon>(find.byType(FoxIcon))
        .firstWhere((icon) => icon.icon == FoxIcons.trash);
    expect(icon.glyph, colors.textSecondary);
  });

  testWidgets('the dark card keeps the theme\'s other extensions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [colors, _Marker()]),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: SizedBox(
              width: 328,
              child: FoxCard(
                title: 'الطلب',
                action: 'تغيير',
                onAction: () {},
                tone: FoxCardTone.dark,
                child: const SizedBox(height: 40),
              ),
            ),
          ),
        ),
      ),
    );
    final context = tester.element(find.byType(FoxLink));
    expect(Theme.of(context).extension<_Marker>(), isNotNull);
    expect(
      Theme.of(context).extension<FoxColors>()!.textAccent,
      colors.textOnSelected,
    );
  });
}

class _Marker extends ThemeExtension<_Marker> {
  const _Marker();

  @override
  _Marker copyWith() => this;

  @override
  _Marker lerp(_Marker? other, double t) => this;
}
