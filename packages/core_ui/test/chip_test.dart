import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  foxGolden(
    'chip',
    () => [
      Wrap(
        spacing: FoxSpace.sm,
        children: [
          FoxChip(label: 'مفتوح', chosen: false, onPressed: () {}),
          FoxChip(label: 'مجاني', chosen: true, onPressed: () {}),
        ],
      ),
    ],
  );

  testWidgets('it is a tick box to a screen reader, at least 48 to a finger', (
    tester,
  ) async {
    var presses = 0;
    for (final chosen in [false, true]) {
      await tester.pumpWidget(
        stage(
          Wrap(
            children: [
              FoxChip(
                label: 'مفتوح الآن',
                chosen: chosen,
                onPressed: () => presses++,
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byType(FoxChip)),
        isSemantics(
          label: 'مفتوح الآن',
          hasCheckedState: true,
          isChecked: chosen,
          hasTapAction: true,
        ),
      );
      final size = tester.getSize(find.byType(FoxChip));
      expect(size.height, greaterThanOrEqualTo(FoxSize.touch));
      expect(size.width, greaterThanOrEqualTo(FoxSize.touch));
      // Chosen is a shape too, not a colour alone.
      expect(find.byType(FoxIcon), chosen ? findsOneWidget : findsNothing);
    }
    await tester.tap(find.byType(FoxChip));
    expect(presses, 1);
  });

  testWidgets('one of several is a radio button', (tester) async {
    await tester.pumpWidget(
      stage(
        FoxChip(label: '300 ₺', chosen: true, oneOf: true, onPressed: () {}),
      ),
    );
    expect(
      tester.getSemantics(find.byType(FoxChip)),
      isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
    );
  });

  testWidgets('large text makes it higher and cuts nothing', (tester) async {
    await tester.pumpWidget(
      stage(
        Wrap(
          children: [
            FoxChip(label: longArabic, chosen: true, onPressed: () {}),
          ],
        ),
        textScale: 1.3,
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
