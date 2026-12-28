import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

FoxTick _tick({
  bool ticked = false,
  String? error,
  bool busy = false,
  String label = 'أوافق على الشروط',
  ValueChanged<bool>? onChanged,
}) => FoxTick(
  label: label,
  ticked: ticked,
  error: error,
  busy: busy,
  onChanged: onChanged ?? (_) {},
);

void main() {
  foxGolden(
    'tick',
    () => [
      _tick(),
      _tick(ticked: true),
      _tick(error: 'وافق على الشروط لتتابع'),
      _tick(ticked: true, busy: true),
      _tick(label: longArabic),
    ],
  );

  testWidgets('the whole row ticks it and takes the tick off', (tester) async {
    final heard = <bool>[];
    await tester.pumpWidget(stage(_tick(onChanged: heard.add)));
    final row = tester.getRect(find.byType(FoxTick));
    expect(row.height, greaterThanOrEqualTo(48));
    expect(row.width, 328);
    await tester.tapAt(row.centerLeft + const Offset(4, 0));
    expect(heard, [true]);
    await tester.pumpWidget(stage(_tick(ticked: true, onChanged: heard.add)));
    await tester.tapAt(row.centerRight - const Offset(4, 0));
    expect(heard, [true, false]);
  });

  testWidgets('while it is busy it stays as it is', (tester) async {
    final heard = <bool>[];
    await tester.pumpWidget(stage(_tick(busy: true, onChanged: heard.add)));
    await tester.tap(find.byType(FoxTick));
    expect(heard, isEmpty);
  });

  testWidgets('a screen reader meets a tick box and what is wrong with it', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_tick(error: 'وافق على الشروط لتتابع')));
    final box = tester.getSemantics(find.bySemanticsLabel('أوافق على الشروط'));
    expect(
      box,
      isSemantics(
        label: 'أوافق على الشروط',
        hint: 'وافق على الشروط لتتابع',
        hasCheckedState: true,
        isChecked: false,
        isInMutuallyExclusiveGroup: false,
        isButton: false,
        hasTapAction: true,
      ),
    );
    expect(
      box.getSemanticsData().validationResult,
      SemanticsValidationResult.invalid,
    );
    await tester.pumpWidget(stage(_tick(ticked: true)));
    expect(
      tester.getSemantics(find.bySemanticsLabel('أوافق على الشروط')),
      isSemantics(hasCheckedState: true, isChecked: true),
    );
  });

  testWidgets('a long text at 130% wraps beside the box', (tester) async {
    await tester.pumpWidget(stage(_tick(label: longArabic), textScale: 1.3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the box is orange when it is ticked, as an option is', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_tick(ticked: true)));
    final grounds = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(FoxTick),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .map((box) => box.color);
    expect(grounds, contains(FoxColors.day.action));
    expect(grounds, isNot(contains(FoxColors.day.pick)));
  });
}
