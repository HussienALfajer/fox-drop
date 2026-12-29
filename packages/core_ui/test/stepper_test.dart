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

/// The one on a row of the menu.
FoxStepper _small(int value, {bool on = true, ValueChanged<int>? onChanged}) =>
    FoxStepper.small(
      value: value,
      spoken: 'الكمية $value',
      lessLabel: value > 1 ? 'أنقص حمص' : 'احذف حمص',
      moreLabel: value > 0 ? 'زد حمص' : 'أضف حمص',
      onLess: value > 0 ? () => onChanged?.call(value - 1) : null,
      onMore: on && value < 20 ? () => onChanged?.call(value + 1) : null,
    );

class _HeldSmall extends StatefulWidget {
  const _HeldSmall();

  @override
  State<_HeldSmall> createState() => _HeldSmallState();
}

class _HeldSmallState extends State<_HeldSmall> {
  int _value = 0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 200,
    child: Align(
      alignment: AlignmentDirectional.centerEnd,
      child: _small(
        _value,
        onChanged: (value) => setState(() => _value = value),
      ),
    ),
  );
}

FoxGlyph _glyphOf(WidgetTester tester, Key side) => tester
    .widget<FoxIcon>(
      find.descendant(of: find.byKey(side), matching: find.byType(FoxIcon)),
    )
    .glyph;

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

  foxGolden(
    'stepper_small',
    () => [
      for (final value in [0, 1, 2, 20])
        Row(mainAxisSize: MainAxisSize.min, children: [_small(value)]),
      // Nothing can be ordered.
      Row(mainAxisSize: MainAxisSize.min, children: [_small(0, on: false)]),
    ],
  );

  group('the small one', () {
    testWidgets('is «+» alone at 0, and opens from it', (tester) async {
      await tester.pumpWidget(stage(const _HeldSmall()));
      expect(find.byKey(_less), findsNothing);
      expect(find.byType(Text), findsNothing);
      final more = tester.getRect(find.byKey(_more));
      await tester.tap(find.byKey(_more));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getRect(find.byKey(_more)), more);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(_more)), more);
      expect(find.text('1'), findsOneWidget);
      expect(_glyphOf(tester, _less), FoxGlyph.trash);
      await tester.tap(find.byKey(_more));
      await tester.pumpAndSettle();
      expect(_glyphOf(tester, _less), FoxGlyph.minus);
    });

    testWidgets('closes behind «+», and takes no press on «−» meanwhile', (
      tester,
    ) async {
      await tester.pumpWidget(stage(const _HeldSmall()));
      await tester.tap(find.byKey(_more));
      await tester.pumpAndSettle();
      final less = tester.getCenter(find.byKey(_less));
      await tester.tapAt(less);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      await tester.tapAt(less);
      await tester.pumpAndSettle();
      expect(find.byKey(_less), findsNothing);
      expect(find.byType(Text), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a white number of 19 at least and bold, on the orange', (
      tester,
    ) async {
      await tester.pumpWidget(stage(_small(3)));
      final style = tester.widget<Text>(find.text('3')).style!;
      expect(style.fontSize, greaterThanOrEqualTo(19));
      expect(style.fontWeight, FoxType.bold);
      expect(style.color, FoxColors.day.onAction);
    });

    testWidgets('each side is 48 to press, also with a large text', (
      tester,
    ) async {
      for (final scale in [1.0, 1.3]) {
        await tester.pumpWidget(stage(_small(20), textScale: scale));
        for (final side in [_less, _more]) {
          expect(
            tester.getSize(find.byKey(side)).shortestSide,
            greaterThanOrEqualTo(48),
          );
        }
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('with reduced motion it opens at once', (tester) async {
      await tester.pumpWidget(stage(const _HeldSmall(), reducedMotion: true));
      await tester.tap(find.byKey(_more));
      await tester.pump();
      expect(find.byKey(_less).hitTestable(), findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
    });
  });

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
