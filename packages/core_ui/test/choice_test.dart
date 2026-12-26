import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

FoxChoice<String> _choice({
  String? chosen,
  String? error,
  bool busy = false,
  String second = 'أنثى',
  ValueChanged<String>? onChosen,
}) => FoxChoice(
  label: 'الجنس',
  options: [('m', 'ذكر'), ('f', second)],
  chosen: chosen,
  error: error,
  busy: busy,
  onChosen: onChosen ?? (_) {},
);

Finder _option(String text) => find.bySemanticsLabel(text);

void main() {
  foxGolden(
    'choice',
    () => [
      _choice(),
      _choice(chosen: 'f'),
      _choice(error: 'اختر الجنس'),
      _choice(chosen: 'm', busy: true),
      _choice(second: longArabic),
    ],
  );

  testWidgets('a tap chooses; another on the chosen one changes nothing', (
    tester,
  ) async {
    final heard = <String>[];
    await tester.pumpWidget(stage(_choice(chosen: 'm', onChosen: heard.add)));
    await tester.tap(_option('ذكر'));
    expect(heard, isEmpty);
    await tester.tap(_option('أنثى'));
    expect(heard, ['f']);
  });

  testWidgets('the word stays in its place when it is chosen', (tester) async {
    await tester.pumpWidget(stage(_choice()));
    final before = tester.getRect(find.text('أنثى'));
    await tester.pumpWidget(stage(_choice(chosen: 'f')));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('أنثى')), before);
  });

  testWidgets('while it is busy it chooses nothing', (tester) async {
    final heard = <String>[];
    await tester.pumpWidget(stage(_choice(busy: true, onChosen: heard.add)));
    await tester.tap(_option('ذكر'));
    expect(heard, isEmpty);
  });

  testWidgets('a screen reader meets radio buttons of one group, and what is '
      'wrong with them', (tester) async {
    await tester.pumpWidget(stage(_choice(chosen: 'f', error: 'اختر الجنس')));
    for (final (text, checked) in [('ذكر', false), ('أنثى', true)]) {
      final option = tester.getSemantics(_option(text));
      expect(
        option,
        isSemantics(
          label: text,
          hint: 'اختر الجنس',
          hasCheckedState: true,
          isChecked: checked,
          isInMutuallyExclusiveGroup: true,
          isButton: false,
          hasTapAction: true,
        ),
      );
      expect(
        option.getSemanticsData().validationResult,
        SemanticsValidationResult.invalid,
      );
    }
    expect(find.bySemanticsLabel('الجنس'), findsOneWidget);
  });

  testWidgets('each is 48 high at least, and fits at 130% with a long text', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_choice()));
    expect(tester.getSize(_option('ذكر')).height, greaterThanOrEqualTo(48));
    await tester.pumpWidget(
      stage(
        SingleChildScrollView(child: _choice(second: longArabic)),
        textScale: 1.3,
      ),
    );
    expect(tester.takeException(), isNull);
    // The other is as high as the long one.
    expect(
      tester.getSize(_option('ذكر')).height,
      tester.getSize(_option(longArabic)).height,
    );
  });
}
