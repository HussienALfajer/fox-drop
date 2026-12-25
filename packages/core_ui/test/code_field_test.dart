import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

FoxCodeField _field(
  String text, {
  TextEditingController? controller,
  FoxCodeState state = FoxCodeState.open,
  bool autofocus = false,
  ValueChanged<String>? onChanged,
}) => FoxCodeField(
  controller: controller ?? TextEditingController(text: text),
  label: 'الرمز',
  state: state,
  autofocus: autofocus,
  onChanged: onChanged,
);

void main() {
  foxGolden(
    'code_field',
    () => [
      _field('48', autofocus: true),
      _field(''),
      _field('482913', state: FoxCodeState.busy),
      _field('', state: FoxCodeState.bad),
      _field('482911', state: FoxCodeState.bad),
      _field('', state: FoxCodeState.closed),
    ],
  );

  testWidgets('typing and deleting go through the real input', (tester) async {
    final controller = TextEditingController();
    final heard = <String>[];
    await tester.pumpWidget(
      stage(_field('', controller: controller, onChanged: heard.add)),
    );
    await tester.tap(find.byType(FoxCodeField));
    await tester.enterText(find.byType(EditableText), '482');
    await tester.pump();
    expect(find.text('8'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '48');
    await tester.pump();
    expect(find.text('2'), findsNothing);
    expect(heard, ['482', '48']);
  });

  testWidgets('it takes six digits, Arabic-Indic ones and a pasted message', (
    tester,
  ) async {
    final controller = TextEditingController();
    await tester.pumpWidget(stage(_field('', controller: controller)));
    for (final (typed, read) in [
      ('٤٨٢٩١٣', '482913'),
      ('482 913', '482913'),
      ('رمز الدخول: 482913', '482913'),
      ('48291377', '482913'),
      ('abc', ''),
    ]) {
      controller.clear();
      await tester.enterText(find.byType(EditableText), typed);
      expect(controller.text, read, reason: typed);
    }
  });

  testWidgets('a whole code pasted after a few digits takes their place', (
    tester,
  ) async {
    final controller = TextEditingController(text: '99');
    await tester.pumpWidget(stage(_field('', controller: controller)));
    await tester.enterText(find.byType(EditableText), '99482913');
    expect(controller.text, '482913');
  });

  testWidgets('the cells run left to right, three and three', (tester) async {
    await tester.pumpWidget(stage(_field('123456')));
    final at = [
      for (final digit in ['1', '2', '3', '4', '5', '6'])
        tester.getCenter(find.text(digit)).dx,
    ];
    expect(at, [...at]..sort());
    expect(at[3] - at[2], greaterThan(at[2] - at[1]));
    expect(at[4] - at[3], closeTo(at[1] - at[0], 0.01));
  });

  testWidgets('closed takes nothing and drops the keyboard; busy keeps it', (
    tester,
  ) async {
    final controller = TextEditingController(text: '4');
    Widget at(FoxCodeState state) =>
        stage(_field('', controller: controller, state: state));
    await tester.pumpWidget(at(FoxCodeState.open));
    await tester.showKeyboard(find.byType(EditableText));

    await tester.pumpWidget(at(FoxCodeState.busy));
    await tester.enterText(find.byType(EditableText), '48');
    expect(controller.text, '4');
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.pumpWidget(at(FoxCodeState.closed));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    // Nor does a tap bring the keyboard back to type with.
    await tester.tap(find.byType(FoxCodeField), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(tester.testTextInput.hasAnyClients, isFalse);
    expect(controller.text, '4');
  });

  testWidgets('a screen reader meets one text field with its name and value', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_field('48')));
    expect(
      tester.getSemantics(find.bySemanticsLabel('الرمز')),
      isSemantics(label: 'الرمز', value: '48', isTextField: true),
    );
    expect(find.bySemanticsLabel('4'), findsNothing);
  });

  testWidgets('the system can fill the code', (tester) async {
    await tester.pumpWidget(stage(_field('')));
    final input = tester.widget<EditableText>(find.byType(EditableText));
    expect(input.autofillHints, [AutofillHints.oneTimeCode]);
    expect(input.keyboardType, TextInputType.number);
  });

  testWidgets('each cell is at least 48 high, and 130% fits', (tester) async {
    await tester.pumpWidget(stage(_field('482913'), textScale: 1.3));
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(FoxCodeField)).height,
      greaterThanOrEqualTo(48),
    );
  });
}
