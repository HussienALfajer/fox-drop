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
    ],
  );

  Future<void> open(WidgetTester tester, {double textScale = 1}) async {
    await tester.pumpWidget(
      stage(
        Builder(
          builder: (context) => FoxButton(
            label: 'افتح',
            onPressed: () => showFoxSheet<void>(
              context,
              title: textScale == 1 ? 'اختر الدولة' : longArabic,
              closeLabel: 'إغلاق',
              builder: (context) => const Text('ما في اللوحة'),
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

  testWidgets('a long title at 130% wraps beside the close button', (
    tester,
  ) async {
    await open(tester, textScale: 1.3);
    expect(tester.takeException(), isNull);
  });
}
