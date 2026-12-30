import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

FoxPhoneField _field(
  String text, {
  TextEditingController? controller,
  int length = 9,
  bool bad = false,
  bool complete = false,
  bool busy = false,
  bool autofocus = false,
  VoidCallback? onCountry,
  ValueChanged<String>? onChanged,
}) => FoxPhoneField(
  controller: controller ?? TextEditingController(text: text),
  label: 'رقم الهاتف',
  callingCode: '963',
  countryLabel: 'الدولة: سوريا، +963. اضغط لتغييرها',
  onCountry: onCountry ?? () {},
  length: length,
  bad: bad,
  complete: complete,
  busy: busy,
  autofocus: autofocus,
  onChanged: onChanged,
);

/// The places shown for digits still missing.
int _missing(WidgetTester tester) =>
    find.byKey(FoxPhoneField.missingKey).evaluate().length;

void main() {
  foxGolden(
    'phone_field',
    () => [
      _field('', autofocus: true),
      _field('944123'),
      _field('0944123'),
      _field('944123', bad: true),
      _field('944123456', complete: true),
      _field('944123456', complete: true, busy: true),
      _field('5321234567', length: 10, complete: true),
      _field('+4915123456789'),
    ],
  );

  testWidgets('typing and deleting go through the real input', (tester) async {
    final controller = TextEditingController();
    final heard = <String>[];
    await tester.pumpWidget(
      stage(_field('', controller: controller, onChanged: heard.add)),
    );
    expect(_missing(tester), 9);

    await tester.tap(find.byType(FoxPhoneField));
    await tester.enterText(find.byType(EditableText), '944');
    await tester.pump();
    expect(controller.text, '944');
    expect(heard, ['944']);
    expect(find.text('4'), findsNWidgets(2));
    expect(_missing(tester), 6);

    await tester.enterText(find.byType(EditableText), '94');
    await tester.pump();
    expect(controller.text, '94');
    expect(_missing(tester), 7);
  });

  testWidgets('it takes +, spaces and Arabic-Indic digits, and nothing else', (
    tester,
  ) async {
    final controller = TextEditingController();
    await tester.pumpWidget(stage(_field('', controller: controller)));
    for (final (typed, read) in [
      ('+963 944-123 456', '+963944123456'),
      ('٠٩٤٤ ١٢٣ ٤٥٦', '0944123456'),
      ('۰۹۴۴', '0944'),
      ('رقمي 0944', '0944'),
      ('9+4', '94'),
    ]) {
      controller.clear();
      await tester.enterText(find.byType(EditableText), typed);
      expect(controller.text, read, reason: typed);
    }
  });

  testWidgets('a whole number pasted after a few digits takes their place', (
    tester,
  ) async {
    final controller = TextEditingController(text: '94');
    await tester.pumpWidget(stage(_field('', controller: controller)));
    await tester.enterText(find.byType(EditableText), '940944123456');
    expect(controller.text, '0944123456');
  });

  testWidgets('a long press offers to paste', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.getData' => {'text': '0944 123 456'},
        'Clipboard.hasStrings' => {'value': true},
        _ => null,
      },
    );
    final controller = TextEditingController();
    await tester.pumpWidget(stage(_field('', controller: controller)));
    await tester.longPress(find.byType(EditableText));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(controller.text, '0944123456');
  });

  testWidgets('a leading 0 does not count as a digit; + shows no places', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_field('0944')));
    expect(_missing(tester), 6);
    await tester.pumpWidget(stage(_field('+963944')));
    expect(_missing(tester), 0);
  });

  testWidgets('the number reads left to right inside an Arabic page', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_field('95')));
    final code = tester.getCenter(find.text('+963')).dx;
    final first = tester.getCenter(find.text('9')).dx;
    final second = tester.getCenter(find.text('5')).dx;
    expect(code, lessThan(first));
    expect(first, lessThan(second));
  });

  testWidgets('the caret stays at the end wherever the field is tapped', (
    tester,
  ) async {
    final controller = TextEditingController(text: '944123456');
    await tester.pumpWidget(stage(_field('', controller: controller)));
    final input = tester.getRect(find.byType(EditableText));
    await tester.tapAt(input.centerLeft + const Offset(4, 0));
    await tester.pump();
    expect(controller.selection, const TextSelection.collapsed(offset: 9));
  });

  testWidgets('while it is busy nothing changes, and the keyboard stays', (
    tester,
  ) async {
    final controller = TextEditingController(text: '944123456');
    Widget at({required bool busy}) =>
        stage(_field('', controller: controller, busy: busy));
    await tester.pumpWidget(at(busy: false));
    await tester.showKeyboard(find.byType(EditableText));
    await tester.pumpWidget(at(busy: true));
    await tester.enterText(find.byType(EditableText), '9');
    expect(controller.text, '944123456');
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('the country chip is a button of its own, 48 high', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(stage(_field('', onCountry: () => opened++)));
    final chip = find.bySemanticsLabel(RegExp('الدولة: سوريا'));
    expect(tester.getSize(chip).height, greaterThanOrEqualTo(48));
    await tester.tap(chip);
    expect(opened, 1);
  });

  testWidgets('a screen reader meets one text field with its name and value', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_field('944123')));
    expect(
      tester.getSemantics(find.bySemanticsLabel('رقم الهاتف')),
      isSemantics(label: 'رقم الهاتف', value: '944123', isTextField: true),
    );
    expect(find.bySemanticsLabel('9'), findsNothing);
  });

  testWidgets('it fits a small phone at 130%, for a long number too', (
    tester,
  ) async {
    for (final text in ['', '944123456', '+491512345678901']) {
      await tester.pumpWidget(stage(_field(text, bad: true), textScale: 1.3));
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(FoxPhoneField)).height,
        greaterThanOrEqualTo(60),
      );
    }
  });

  testWidgets('among other fields its edge is thin until it is typed in', (
    tester,
  ) async {
    const colors = FoxColors.day;
    BorderSide edge() {
      final box = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(FoxPhoneField),
          matching: find.byType(AnimatedContainer),
        ),
      );
      return ((box.decoration! as BoxDecoration).border! as Border).top;
    }

    FoxPhoneField field({bool bad = false}) => FoxPhoneField(
      controller: TextEditingController(text: '944'),
      label: 'رقم الهاتف',
      callingCode: '963',
      countryLabel: 'الدولة: سوريا، +963. اضغط لتغييرها',
      onCountry: () {},
      length: 9,
      thin: true,
      bad: bad,
    );
    await tester.pumpWidget(stage(field()));
    expect((edge().color, edge().width), (colors.outline, FoxStroke.thin));
    final size = tester.getSize(find.byType(FoxPhoneField));

    await tester.showKeyboard(find.byType(EditableText));
    await tester.pumpAndSettle();
    expect((edge().color, edge().width), (colors.pick, FoxStroke.thick));
    expect(tester.getSize(find.byType(FoxPhoneField)), size);

    await tester.pumpWidget(stage(field(bad: true)));
    expect((edge().color, edge().width), (colors.bad, FoxStroke.thick));
  });

  testWidgets('no timer stays after it is gone', (tester) async {
    await tester.pumpWidget(stage(_field('9', autofocus: true)));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
  });
}
