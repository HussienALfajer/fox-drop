import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  foxGolden(
    'button',
    () => [
      FoxButton(label: 'إرسال الرمز', onPressed: () {}),
      const FoxButton(label: 'إرسال الرمز', onPressed: null),
      FoxButton(
        label: 'إرسال الرمز',
        busyLabel: 'جارٍ الإرسال',
        onPressed: () {},
      ),
      FoxButton(
        kind: FoxButtonKind.second,
        label: 'لصق الرمز 482913',
        onPressed: () {},
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          FoxButton(
            kind: FoxButtonKind.second,
            wide: false,
            glyph: FoxGlyph.refresh,
            label: 'إعادة الإرسال',
            onPressed: () {},
          ),
          FoxButton(
            kind: FoxButtonKind.quiet,
            wide: false,
            label: 'تعديل الرقم',
            onPressed: () {},
          ),
        ],
      ),
      const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          FoxButton(
            kind: FoxButtonKind.second,
            wide: false,
            label: 'إعادة الإرسال بعد 33 ث',
            onPressed: null,
          ),
          FoxButton(
            kind: FoxButtonKind.quiet,
            wide: false,
            label: 'تعديل الرقم',
            onPressed: null,
          ),
        ],
      ),
      FoxButton(
        kind: FoxButtonKind.second,
        label: 'إعادة الإرسال',
        busyLabel: 'جارٍ الإرسال',
        onPressed: () {},
      ),
      FoxButton(
        kind: FoxButtonKind.outline,
        glyph: FoxGlyph.pin,
        label: 'اختر على الخريطة',
        onPressed: () {},
      ),
      FoxButton(
        kind: FoxButtonKind.outline,
        label: 'صوّت لمنطقتك',
        busyLabel: 'جارٍ إرسال صوتك',
        onPressed: () {},
      ),
      // In a card.
      Wrap(
        spacing: FoxSpace.sm,
        runSpacing: FoxSpace.sm,
        children: [
          FoxButton(
            wide: false,
            low: true,
            label: 'أعد الطلب',
            onPressed: () {},
          ),
          FoxButton(
            wide: false,
            low: true,
            label: 'أعد الطلب',
            busyLabel: 'جارٍ إضافة طلبك إلى السلة',
            onPressed: () {},
          ),
          FoxButton(
            kind: FoxButtonKind.outline,
            wide: false,
            low: true,
            glyph: FoxGlyph.check,
            label: 'في السلة',
            onPressed: () {},
          ),
        ],
      ),
    ],
  );

  testWidgets('a tap calls back; a button without a callback is disabled', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      stage(FoxButton(label: 'إرسال', onPressed: () => taps++)),
    );
    await tester.tap(find.byType(FoxButton));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.bySemanticsLabel('إرسال')),
      isSemantics(
        label: 'إرسال',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );

    await tester.pumpWidget(
      stage(const FoxButton(label: 'إرسال', onPressed: null)),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('إرسال')),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
  });

  testWidgets('a busy button takes no tap and says what it is doing', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      stage(
        FoxButton(
          label: 'إرسال',
          busyLabel: 'جارٍ الإرسال',
          onPressed: () => taps++,
        ),
      ),
    );
    await tester.tap(find.byType(FoxButton));
    expect(taps, 0);
    expect(find.bySemanticsLabel('جارٍ الإرسال'), findsOneWidget);
    expect(find.bySemanticsLabel('إرسال'), findsNothing);
  });

  testWidgets('a busy button keeps the size it had', (tester) async {
    Future<Size> size(String? busyLabel) async {
      await tester.pumpWidget(
        stage(
          Center(
            child: FoxButton(
              kind: FoxButtonKind.second,
              wide: false,
              label: 'إعادة الإرسال',
              busyLabel: busyLabel,
              onPressed: () {},
            ),
          ),
        ),
      );
      return tester.getSize(find.byType(FoxButton));
    }

    expect(await size('جارٍ الإرسال'), await size(null));
  });

  testWidgets('while it waits the mark fills under the place of its text, '
      'white on the orange', (tester) async {
    for (final (kind, color) in [
      (FoxButtonKind.main, FoxColors.day.onAction),
      (FoxButtonKind.second, FoxColors.day.action),
      (FoxButtonKind.quiet, FoxColors.day.action),
    ]) {
      await tester.pumpWidget(
        stage(
          FoxButton(
            kind: kind,
            label: 'إرسال',
            busyLabel: 'جارٍ',
            onPressed: () {},
          ),
        ),
      );
      final loader = find.byType(FoxLoader);
      expect(tester.widget<FoxLoader>(loader).color, color, reason: kind.name);
      expect(tester.getSize(loader).width, greaterThanOrEqualTo(24));
      expect(
        tester.getCenter(loader),
        within(distance: 1, from: tester.getCenter(find.byType(FoxButton))),
      );
      expect(tester.hasRunningAnimations, isTrue);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('it gives a little while it is pressed', (tester) async {
    await tester.pumpWidget(stage(FoxButton(label: 'إرسال', onPressed: () {})));
    final rest = tester.getRect(find.text('إرسال')).width;
    final press = await tester.press(find.byType(FoxButton));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('إرسال')).width, lessThan(rest));
    await press.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('إرسال')).width, rest);
  });

  testWidgets('beside another control it leaves its text more of its width', (
    tester,
  ) async {
    Future<double> room({required bool tight}) async {
      await tester.pumpWidget(
        stage(FoxButton(label: longArabic, tight: tight, onPressed: () {})),
      );
      return tester.getSize(find.text(longArabic)).width;
    }

    expect(await room(tight: true), greaterThan(await room(tight: false)));
  });

  testWidgets('a keyboard presses it', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      stage(FoxButton(label: 'إرسال', onPressed: () => taps++)),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('each kind is at least 48 high, and long text at 130% fits', (
    tester,
  ) async {
    for (final kind in FoxButtonKind.values) {
      await tester.pumpWidget(
        stage(
          Center(
            child: FoxButton(
              kind: kind,
              wide: false,
              label: 'نعم',
              onPressed: () {},
            ),
          ),
        ),
      );
      final size = tester.getSize(find.byType(FoxButton));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));

      await tester.pumpWidget(
        stage(
          SingleChildScrollView(
            child: FoxButton(
              kind: kind,
              glyph: FoxGlyph.refresh,
              label: longArabic,
              onPressed: () {},
            ),
          ),
          textScale: 1.3,
        ),
      );
      expect(tester.takeException(), isNull);
      final text = tester.getRect(find.text(longArabic));
      final button = tester.getRect(find.byType(FoxButton));
      expect(button.top, lessThanOrEqualTo(text.top));
      expect(button.bottom, greaterThanOrEqualTo(text.bottom));
    }
  });
}
