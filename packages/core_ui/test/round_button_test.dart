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
      FoxRoundButton(glyph: FoxGlyph.heart, label: 'المفضلة', onPressed: () {}),
      const FoxRoundButton(
        glyph: FoxGlyph.heart,
        label: 'المفضلة',
        onPressed: null,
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

  testWidgets('the ember goes out with the button', (tester) async {
    for (final (onPressed, paths) in [(() {}, 2), (null, 1)]) {
      await tester.pumpWidget(
        stage(
          FoxRoundButton(
            glyph: FoxGlyph.heart,
            label: 'المفضلة',
            onPressed: onPressed,
          ),
        ),
      );
      expect(find.byType(FoxIcon), paintsExactlyCountTimes(#drawPath, paths));
    }
  });
}
