import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_ui/src/fox_box_shape.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _plus = 'زيادة';
const _minus = 'إنقاص';
const _remove = 'حذف';

class _Calls {
  int increment = 0;
  int decrement = 0;
  int remove = 0;
}

FoxQuantityStepper _stepper(
  int quantity,
  _Calls calls, {
  int? max,
  FoxQuantityStepperSize size = FoxQuantityStepperSize.sm,
  WidgetStatesController? incrementStates,
}) => FoxQuantityStepper(
  quantity: quantity,
  max: max,
  size: size,
  incrementLabel: _plus,
  decrementLabel: _minus,
  removeLabel: _remove,
  onIncrement: () => calls.increment++,
  onDecrement: () => calls.decrement++,
  onRemove: () => calls.remove++,
  incrementStatesController: incrementStates,
);

Finder _inner(String label) => find
    .ancestor(
      of: find.bySemanticsLabel(label),
      matching: find.byType(FoxPressable),
    )
    .first;

void main() {
  testWidgets('at one the minus is a bin that calls onRemove', (tester) async {
    final calls = _Calls();
    await pumpFox(tester, _stepper(1, calls));
    expect(
      tester.widgetList<FoxIcon>(find.byType(FoxIcon)).map((icon) => icon.icon),
      contains(FoxIcons.trash),
    );
    await tester.tap(find.bySemanticsLabel(_remove));
    expect(calls.remove, 1);
    expect(calls.decrement, 0);
  });

  testWidgets('above one the minus calls onDecrement', (tester) async {
    final calls = _Calls();
    await pumpFox(tester, _stepper(2, calls));
    expect(find.bySemanticsLabel(_remove), findsNothing);
    await tester.tap(find.bySemanticsLabel(_minus));
    expect(calls.decrement, 1);
    expect(calls.remove, 0);
  });

  testWidgets('the plus calls onIncrement below max', (tester) async {
    final calls = _Calls();
    await pumpFox(tester, _stepper(2, calls, max: 10));
    await tester.tap(find.bySemanticsLabel(_plus));
    expect(calls.increment, 1);
  });

  testWidgets('at max the plus is on the track and does nothing', (
    tester,
  ) async {
    final calls = _Calls();
    await pumpFox(tester, _stepper(10, calls, max: 10));
    await tester.tap(find.bySemanticsLabel(_plus), warnIfMissed: false);
    expect(calls.increment, 0);
    expect(boxes(tester, _inner(_plus)).single.fill, colors.bgTrack);
  });

  for (final size in FoxQuantityStepperSize.values) {
    testWidgets('${size.name}: each inner button has a 48 touch area', (
      tester,
    ) async {
      final calls = _Calls();
      await pumpFox(tester, _stepper(2, calls, size: size));
      for (final label in [_plus, _minus]) {
        final touch = tester.getSize(_inner(label));
        expect(touch.width, greaterThanOrEqualTo(FoxSize.size48));
        expect(touch.height, greaterThanOrEqualTo(FoxSize.size48));
      }
    });
  }

  testWidgets('the stepper heights are 36 and 44', (tester) async {
    for (final (size, height) in [
      (FoxQuantityStepperSize.sm, FoxSize.size36),
      (FoxQuantityStepperSize.lg, FoxSize.size44),
    ]) {
      await pumpFox(tester, _stepper(2, _Calls(), size: size));
      final frame = tester.getSize(
        boxFinder(find.byType(FoxQuantityStepper)).first,
      );
      expect(frame.height, height);
    }
  });

  testWidgets('the focus ring belongs to the inner button', (tester) async {
    await pumpFox(
      tester,
      _stepper(
        2,
        _Calls(),
        incrementStates: WidgetStatesController({WidgetState.focused}),
      ),
    );
    expect(boxes(tester, _inner(_plus)).single.ring, colors.borderSelected);
    expect(boxes(tester, _inner(_minus)).single.ring, isNull);
    // The frame carries no ring of its own.
    expect(boxes(tester, find.byType(FoxQuantityStepper)).first.ring, isNull);
  });

  testWidgets('disabled when every callback is null', (tester) async {
    await pumpFox(
      tester,
      const FoxQuantityStepper(
        quantity: 2,
        incrementLabel: _plus,
        decrementLabel: _minus,
        removeLabel: _remove,
      ),
    );
    final frame = boxes(tester, find.byType(FoxQuantityStepper)).first;
    expect(frame.fill, colors.bgTrack);
    expect(frame.outline, isNull);
    expect(textColor(tester, '2'), colors.textSecondary);
  });
}
