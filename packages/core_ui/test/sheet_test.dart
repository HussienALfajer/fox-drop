import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  foxGolden(
    'sheet',
    () => [
      SizedBox(
        height: 240,
        child: FoxSheet(
          title: 'اختر الدولة',
          closeLabel: 'إغلاق',
          onClose: () {},
          child: const FoxNote('ما في اللوحة'),
        ),
      ),
      FoxSheet(
        title: 'تاريخ الميلاد',
        closeLabel: 'إغلاق',
        onClose: () {},
        fill: false,
        child: const FoxNote('ما في اللوحة'),
      ),
    ],
  );

  Future<void> open(
    WidgetTester tester, {
    double textScale = 1,
    bool fill = true,
    Widget child = const Text('ما في اللوحة'),
  }) async {
    await tester.pumpWidget(
      stage(
        Builder(
          builder: (context) => FoxButton(
            label: 'افتح',
            onPressed: () => showFoxSheet<void>(
              context,
              title: textScale == 1 ? 'اختر الدولة' : longArabic,
              closeLabel: 'إغلاق',
              fill: fill,
              builder: (context) => child,
            ),
          ),
        ),
        textScale: textScale,
      ),
    );
    await tester.tap(find.byType(FoxButton));
    await tester.pumpAndSettle();
  }

  testWidgets('it opens over the screen and closes by its button', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('ما في اللوحة'), findsOneWidget);
    expect(find.text('اختر الدولة'), findsOneWidget);
    // Part of the screen behind stays in sight.
    expect(tester.getTopLeft(find.byType(FoxSheet)).dy, greaterThan(0));

    await tester.tap(find.bySemanticsLabel('إغلاق').last);
    await tester.pumpAndSettle();
    expect(find.text('ما في اللوحة'), findsNothing);
  });

  testWidgets('it closes by a tap beside it', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('ما في اللوحة'), findsNothing);
  });

  testWidgets('it fills the screen, or is as high as what is in it', (
    tester,
  ) async {
    const screen = 600.0;
    await open(tester);
    expect(tester.getSize(find.byType(FoxSheet)).height, screen - FoxSpace.xxl);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await open(tester, fill: false, child: const SizedBox(height: 200));
    final sheet = tester.getRect(find.byType(FoxSheet));
    expect(sheet.height, inInclusiveRange(200 + 48, 200 + 48 + 60));
    expect(sheet.bottom, screen);
  });

  testWidgets('what is higher than the screen scrolls in it', (tester) async {
    await open(
      tester,
      fill: false,
      child: const SizedBox(height: 2000, child: Text('ما في اللوحة')),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.byType(FoxSheet)).dy, greaterThan(0));
    await tester.drag(find.text('ما في اللوحة'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('اختر الدولة'), findsOneWidget);
  });

  testWidgets('a long title at 130% wraps beside the close button', (
    tester,
  ) async {
    await open(tester, textScale: 1.3);
    expect(tester.takeException(), isNull);
  });
}
