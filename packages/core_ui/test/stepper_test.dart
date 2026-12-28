import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _less = Key('stepper-less');
const _more = Key('stepper-more');

FoxStepper _stepper(
  int value, {
  int least = 1,
  int most = 20,
  ValueChanged<int>? onChanged,
}) => FoxStepper(
  value: value,
  spoken: 'الكمية $value',
  lessLabel: 'أنقص الكمية',
  moreLabel: 'زد الكمية',
  onLess: value > least ? () => onChanged?.call(value - 1) : null,
  onMore: value < most ? () => onChanged?.call(value + 1) : null,
);

/// Holds the number, as a screen does.
class _Held extends StatefulWidget {
  const _Held();

  @override
  State<_Held> createState() => _HeldState();
}

class _HeldState extends State<_Held> {
  int _value = 1;

  @override
  Widget build(BuildContext context) => FoxStepper(
    value: _value,
    spoken: 'الكمية $_value',
    lessLabel: 'أنقص الكمية',
    moreLabel: 'زد الكمية',
    onLess: () => setState(() => _value--),
    onMore: () => setState(() => _value++),
  );
}

void main() {
  foxGolden(
    'stepper',
    () => [
      for (final value in [1, 5, 20])
        Row(mainAxisSize: MainAxisSize.min, children: [_stepper(value)]),
    ],
  );

  testWidgets('each side changes the number, and each end is off', (
    tester,
  ) async {
    final heard = <int>[];
    await tester.pumpWidget(stage(_stepper(5, onChanged: heard.add)));
    await tester.tap(find.byKey(_less));
    await tester.tap(find.byKey(_more));
    expect(heard, [4, 6]);
    heard.clear();
    await tester.pumpWidget(stage(_stepper(1, onChanged: heard.add)));
    await tester.tap(find.byKey(_less));
    expect(heard, isEmpty);
    await tester.pumpWidget(stage(_stepper(20, onChanged: heard.add)));
    await tester.tap(find.byKey(_more));
    expect(heard, isEmpty);
  });

  testWidgets('two quick presses are two', (tester) async {
    await tester.pumpWidget(stage(const _Held()));
    await tester.tap(find.byKey(_more));
    await tester.tap(find.byKey(_more));
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('each side is 48 to press, also with a large text', (
    tester,
  ) async {
    for (final scale in [1.0, 1.3]) {
      await tester.pumpWidget(
        stage(
          Row(mainAxisSize: MainAxisSize.min, children: [_stepper(20)]),
          textScale: scale,
        ),
      );
      for (final side in [_less, _more]) {
        expect(
          tester.getSize(find.byKey(side)).shortestSide,
          greaterThanOrEqualTo(48),
        );
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a screen reader hears the number once and each side', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_stepper(5)));
    expect(find.bySemanticsLabel('الكمية 5'), findsOneWidget);
    expect(find.bySemanticsLabel('5'), findsNothing);
    expect(find.bySemanticsLabel('أنقص الكمية'), findsOneWidget);
    expect(find.bySemanticsLabel('زد الكمية'), findsOneWidget);
  });
}
