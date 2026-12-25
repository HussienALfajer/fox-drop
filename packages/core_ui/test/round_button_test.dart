import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  foxGolden(
    'round_button',
    () => [
      Row(
        children: [
          FoxRoundButton(
            glyph: FoxGlyph.close,
            label: 'إغلاق',
            onPressed: () {},
          ),
          const FoxRoundButton(
            glyph: FoxGlyph.close,
            label: 'إغلاق',
            onPressed: null,
          ),
        ],
      ),
      Row(
        children: [
          for (final glyph in FoxGlyph.values) FoxIcon(glyph),
          for (final glyph in FoxGlyph.values)
            FoxIcon(glyph, size: FoxSize.iconSm),
        ],
      ),
    ],
  );

  testWidgets('it is 48 wide and high, taps, and says its label', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      stage(
        Center(
          child: FoxRoundButton(
            glyph: FoxGlyph.close,
            label: 'إغلاق',
            onPressed: () => taps++,
          ),
        ),
        textScale: 1.3,
      ),
    );
    expect(tester.getSize(find.byType(FoxRoundButton)), const Size(48, 48));
    await tester.tap(find.byType(FoxRoundButton));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.bySemanticsLabel('إغلاق')),
      isSemantics(
        label: 'إغلاق',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('an icon takes the colour of the text around it', (tester) async {
    for (final color in [FoxColors.day.ok, FoxColors.day.bad]) {
      await tester.pumpWidget(
        stage(
          DefaultTextStyle(
            style: FoxType.body.copyWith(color: color),
            child: const FoxIcon(FoxGlyph.check),
          ),
        ),
      );
      expect(find.byType(FoxIcon), paints..path(color: color));
    }
    // Drawn, never read out: what it means is in the text beside it.
    expect(
      find.descendant(
        of: find.byType(FoxIcon),
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
    expect(tester.getSize(find.byType(FoxIcon)), const Size(24, 24));
  });
}
