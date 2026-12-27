import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  foxGolden(
    'strip',
    () => [
      const FoxStrip(
        tone: FoxStripTone.warn,
        glyph: FoxGlyph.alert,
        text: 'توقفنا مؤقتاً بسبب العاصفة.',
      ),
      FoxStrip(
        tone: FoxStripTone.bad,
        glyph: FoxGlyph.alert,
        text: 'حسابك محظور',
        actions: [FoxStripAction(label: 'التفاصيل', onPressed: () {})],
      ),
      const FoxStrip(
        tone: FoxStripTone.info,
        glyph: FoxGlyph.clock,
        text: 'نستقبل الطلبات من الساعة 9:00 ص',
      ),
      FoxStrip(
        tone: FoxStripTone.calm,
        glyph: FoxGlyph.alert,
        text: 'لا يوجد اتصال.',
        actions: [
          FoxStripAction(
            label: 'إعادة المحاولة',
            busyLabel: 'جارٍ التحميل…',
            onPressed: () {},
          ),
        ],
      ),
      FoxStrip(
        tone: FoxStripTone.bad,
        glyph: FoxGlyph.alert,
        text: 'حسابك قيد المراجعة',
        actions: [
          FoxStripAction(label: 'اتصل', onPressed: () {}),
          FoxStripAction(label: 'واتساب', onPressed: () {}),
        ],
      ),
    ],
  );

  FoxStrip strip({
    String text = 'لا يوجد اتصال.',
    VoidCallback? onPressed,
    String? busyLabel,
    bool two = false,
  }) => FoxStrip(
    tone: FoxStripTone.calm,
    glyph: FoxGlyph.alert,
    text: text,
    actions: [
      FoxStripAction(
        label: 'إعادة المحاولة',
        busyLabel: busyLabel,
        onPressed: onPressed ?? () {},
      ),
      if (two) FoxStripAction(label: 'واتساب', onPressed: () {}),
    ],
  );

  testWidgets('it stands under the phone\'s own bar, on its ground', (
    tester,
  ) async {
    await tester.pumpWidget(
      stage(
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(padding: const EdgeInsets.only(top: 54)),
            child: const FoxStrip(
              tone: FoxStripTone.warn,
              glyph: FoxGlyph.alert,
              text: 'توقفنا مؤقتاً',
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(FoxStrip)).height, 54 + FoxSize.touch);
    final top = tester.getTopLeft(find.byType(FoxStrip)).dy;
    expect(
      tester.getTopLeft(find.text('توقفنا مؤقتاً')).dy - top,
      greaterThan(54),
    );
  });

  testWidgets('its message is announced, and a busy action cannot be pressed', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(stage(strip(onPressed: () => presses++)));
    expect(
      tester.getSemantics(find.bySemanticsLabel('لا يوجد اتصال.')),
      isSemantics(isLiveRegion: true),
    );
    final action = find.bySemanticsLabel('إعادة المحاولة');
    expect(tester.getSize(action).height, greaterThanOrEqualTo(FoxSize.touch));
    await tester.tap(action);
    expect(presses, 1);

    await tester.pumpWidget(
      stage(strip(onPressed: () => presses++, busyLabel: 'جارٍ التحميل…')),
    );
    await tester.tap(find.bySemanticsLabel('جارٍ التحميل…'));
    expect(presses, 1);
    expect(find.byType(FoxLoader), findsOneWidget);
  });

  testWidgets('an action that would squeeze the text goes under it', (
    tester,
  ) async {
    Future<bool> under(String label) async {
      await tester.pumpWidget(
        stage(
          FoxStrip(
            tone: FoxStripTone.calm,
            glyph: FoxGlyph.alert,
            text: 'لا يوجد اتصال.',
            actions: [FoxStripAction(label: label, onPressed: () {})],
          ),
        ),
      );
      return tester.getRect(find.bySemanticsLabel(label)).top >=
          tester.getRect(find.text('لا يوجد اتصال.')).bottom;
    }

    expect(await under('التفاصيل'), isFalse);
    expect(await under('إعادة المحاولة'), isTrue);
  });

  testWidgets('long text at 130% and two actions fit a narrow phone', (
    tester,
  ) async {
    await tester.pumpWidget(
      stage(
        SingleChildScrollView(child: strip(text: longArabic, two: true)),
        textScale: 1.3,
      ),
    );
    expect(tester.takeException(), isNull);
    // Two do not fit beside the text: they stand under it.
    expect(
      tester.getTopLeft(find.text('واتساب')).dy,
      greaterThan(tester.getBottomLeft(find.text(longArabic)).dy),
    );
  });
}
