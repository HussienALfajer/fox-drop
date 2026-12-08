import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_ui/src/fox_box_shape.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

enum _Look { normal, selected, pressed, disabled }

Widget _chip(_Look look, {bool option = false}) {
  final onPressed = look == _Look.disabled ? null : () {};
  final states = look == _Look.pressed
      ? WidgetStatesController({WidgetState.pressed})
      : null;
  return option
      ? FoxOptionChip(
          label: 'جبنة إضافية',
          price: '+15',
          selected: look == _Look.selected,
          onPressed: onPressed,
          statesController: states,
        )
      : FoxChip(
          label: 'مشاوي',
          selected: look == _Look.selected,
          onPressed: onPressed,
          statesController: states,
        );
}

void main() {
  for (final (name, option, type) in [
    ('Chip', false, FoxChip),
    ('Option chip', true, FoxOptionChip),
  ]) {
    group(name, () {
      testWidgets('keeps its width in every state', (tester) async {
        final widths = <double>{};
        for (final look in _Look.values) {
          await pumpFox(tester, _chip(look, option: option));
          widths.add(tester.getSize(boxFinder(find.byType(type))).width);
        }
        expect(widths, hasLength(1));
      });

      testWidgets('reports selected to a screen reader', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpFox(tester, _chip(_Look.selected, option: option));
        expect(
          tester.getSemantics(find.byType(type)),
          isSemantics(isSelected: true, hasSelectedState: true),
        );
        await pumpFox(tester, _chip(_Look.normal, option: option));
        expect(
          tester.getSemantics(find.byType(type)),
          isSemantics(isSelected: false, hasSelectedState: true),
        );
        handle.dispose();
      });

      testWidgets('a null callback ignores taps', (tester) async {
        await pumpFox(tester, _chip(_Look.disabled, option: option));
        await tester.tap(find.byType(type), warnIfMissed: false);
        await tester.pump();
        expect(tester.takeException(), isNull);
        final box = boxes(tester, find.byType(type)).first;
        expect(box.fill, colors.bgTrack);
        expect(box.outline, isNull);
      });

      testWidgets('a tap calls back', (tester) async {
        var calls = 0;
        await pumpFox(
          tester,
          option
              ? FoxOptionChip(label: 'جبنة', onPressed: () => calls++)
              : FoxChip(label: 'مشاوي', onPressed: () => calls++),
        );
        await tester.tap(find.byType(type));
        expect(calls, 1);
      });

      testWidgets('its touch area is at least 48', (tester) async {
        await pumpFox(tester, _chip(_Look.normal, option: option));
        final size = tester.getSize(find.byType(type));
        expect(size.height, greaterThanOrEqualTo(FoxSize.size48));
        expect(size.width, greaterThanOrEqualTo(FoxSize.size48));
      });

      testWidgets('selected takes the buttons\' shape on bg/selected', (
        tester,
      ) async {
        await pumpFox(tester, _chip(_Look.selected, option: option));
        final box = boxes(tester, find.byType(type)).first;
        expect(box.fill, colors.bgSelected);
        expect(
          box.borderRadius,
          foxBoxRadius(FoxRadius.radiusSm, TextDirection.rtl),
        );
      });

      testWidgets('a selected chip keeps its shape and fill while pressed', (
        tester,
      ) async {
        await pumpFox(
          tester,
          option
              ? FoxOptionChip(
                  label: 'جبنة',
                  selected: true,
                  onPressed: () {},
                  statesController: WidgetStatesController({
                    WidgetState.pressed,
                  }),
                )
              : FoxChip(
                  label: 'مشاوي',
                  selected: true,
                  onPressed: () {},
                  statesController: WidgetStatesController({
                    WidgetState.pressed,
                  }),
                ),
        );
        final box = boxes(tester, find.byType(type)).first;
        expect(box.fill, colors.bgSelected);
        expect(
          box.borderRadius,
          foxBoxRadius(FoxRadius.radiusSm, TextDirection.rtl),
        );
      });
    });
  }

  testWidgets('an option\'s price takes text/primary when pressed', (
    tester,
  ) async {
    await pumpFox(tester, _chip(_Look.normal, option: true));
    expect(textColor(tester, '+15'), colors.textAccent);
    await pumpFox(tester, _chip(_Look.pressed, option: true));
    expect(textColor(tester, '+15'), colors.textPrimary);
  });

  testWidgets('a selected option shows the check in its mark', (tester) async {
    await pumpFox(tester, _chip(_Look.normal, option: true));
    expect(find.byType(FoxIcon), findsNothing);
    await pumpFox(tester, _chip(_Look.selected, option: true));
    expect(tester.widget<FoxIcon>(find.byType(FoxIcon)).icon, FoxIcons.check);
  });

  testWidgets('the chip sizes are 32 and 36 high', (tester) async {
    for (final (size, height) in [
      (FoxChipSize.sm, FoxSize.size32),
      (FoxChipSize.md, FoxSize.size36),
    ]) {
      await pumpFox(
        tester,
        FoxChip(label: 'مشاوي', size: size, onPressed: () {}),
      );
      expect(tester.getSize(boxFinder(find.byType(FoxChip))).height, height);
    }
  });
}
