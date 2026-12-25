import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  foxGolden(
    'note',
    () => const [
      FoxNote('سنرسل لك رمزاً على واتساب'),
      FoxNote('جارٍ التحقق…', tone: FoxNoteTone.strong),
      FoxNote('ينقص 3 أرقام.', tone: FoxNoteTone.bad),
      FoxNote(longArabic, tone: FoxNoteTone.bad),
    ],
  );

  testWidgets('an error is announced and has an icon, not a colour alone', (
    tester,
  ) async {
    await tester.pumpWidget(
      stage(const FoxNote('ينقص رقمان.', tone: FoxNoteTone.bad)),
    );
    expect(find.byType(FoxIcon), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('ينقص رقمان.')),
      isSemantics(label: 'ينقص رقمان.', isLiveRegion: true),
    );

    await tester.pumpWidget(stage(const FoxNote('سنرسل لك رمزاً')));
    expect(find.byType(FoxIcon), findsNothing);
  });

  testWidgets('an empty note keeps the place of one line', (tester) async {
    await tester.pumpWidget(stage(const Column(children: [FoxNote('نص')])));
    final line = tester.getSize(find.byType(FoxNote)).height;
    await tester.pumpWidget(stage(const Column(children: [FoxNote('')])));
    expect(tester.getSize(find.byType(FoxNote)).height, line);
  });

  testWidgets('long text at 130% wraps inside a narrow phone', (tester) async {
    await tester.pumpWidget(
      stage(
        const SingleChildScrollView(
          child: FoxNote(longArabic, tone: FoxNoteTone.bad),
        ),
        textScale: 1.3,
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
