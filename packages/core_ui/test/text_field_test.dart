import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

FoxTextField _field({
  String text = '',
  TextEditingController? controller,
  FocusNode? focusNode,
  String? note,
  String? error,
  bool busy = false,
  bool autofocus = false,
  TextInputAction action = TextInputAction.done,
  ValueChanged<String>? onChanged,
  ValueChanged<String>? onSubmitted,
}) => FoxTextField(
  controller: controller ?? TextEditingController(text: text),
  focusNode: focusNode,
  label: 'الاسم',
  note: note,
  error: error,
  busy: busy,
  autofocus: autofocus,
  textInputAction: action,
  onChanged: onChanged,
  onSubmitted: onSubmitted,
);

FoxPickField _pick({
  String? value,
  String? error,
  bool enabled = true,
  VoidCallback? onPressed,
}) => FoxPickField(
  label: 'تاريخ الميلاد',
  note: '(اختياري)',
  value: value,
  placeholder: 'اختر التاريخ',
  glyph: FoxGlyph.calendar,
  error: error,
  onPressed: enabled ? onPressed ?? () {} : null,
);

FoxTextArea _area({
  String text = '',
  TextEditingController? controller,
  FocusNode? focusNode,
  String? error,
  String? count,
}) => FoxTextArea(
  controller: controller ?? TextEditingController(text: text),
  focusNode: focusNode,
  label: 'ملاحظة للمطعم',
  note: '(اختياري)',
  hint: 'مثلاً: بدون بصل',
  maxLength: 100,
  count: count,
  error: error,
);

/// The edge drawn around the field now.
BorderSide _edge(WidgetTester tester) {
  final decorator = tester.widget<InputDecorator>(find.byType(InputDecorator));
  final border = decorator.isFocused
      ? decorator.decoration.focusedBorder!
      : decorator.decoration.enabledBorder!;
  return border.borderSide;
}

void main() {
  foxGolden(
    'text_field',
    () => [
      _field(),
      _field(autofocus: true),
      _field(text: 'ليان'),
      _field(text: 'الحلبي', note: '(اختياري)'),
      _field(text: 'الحلبي2', error: 'حروف فقط'),
      _field(text: 'ليان', busy: true),
      _field(text: longArabic),
      _pick(),
      _pick(value: '15/03/1998'),
      _pick(value: '15/03/1998', error: 'تاريخ غير صحيح'),
      _pick(value: '15/03/1998', enabled: false),
    ],
  );

  testWidgets('an example stands in it until something is typed', (
    tester,
  ) async {
    const hint = 'مثلاً: قرب جامع النور';
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      stage(
        FoxTextField(controller: controller, label: 'بالقرب من', hint: hint),
      ),
    );
    final style = tester.widget<Text>(find.text(hint)).style!;
    expect(style.color, FoxColors.day.text2);
    final height = tester.getSize(find.byType(FoxTextField)).height;
    await tester.enterText(find.byType(EditableText), 'قرب الفرن');
    await tester.pumpAndSettle();
    expect(find.text(hint).hitTestable(), findsNothing);
    expect(tester.getSize(find.byType(FoxTextField)).height, height);
  });

  testWidgets('a code is typed from the left, in capitals', (tester) async {
    final code = TextEditingController();
    addTearDown(code.dispose);
    await tester.pumpWidget(
      stage(FoxTextField(controller: code, label: 'أدخل الكود', latin: true)),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.textDirection, TextDirection.ltr);
    expect(field.textCapitalization, TextCapitalization.characters);
  });

  testWidgets('it types, and pastes', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.getData' => {'text': 'ليان'},
        'Clipboard.hasStrings' => {'value': true},
        _ => null,
      },
    );
    final controller = TextEditingController();
    final heard = <String>[];
    await tester.pumpWidget(
      stage(_field(controller: controller, onChanged: heard.add)),
    );
    await tester.enterText(find.byType(FoxTextField), 'لي');
    expect(controller.text, 'لي');
    expect(heard, ['لي']);

    controller.clear();
    await tester.pump();
    await tester.longPress(find.byType(EditableText));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(controller.text, 'ليان');
  });

  testWidgets('«التالي» on the keyboard is heard', (tester) async {
    final next = FocusNode();
    addTearDown(next.dispose);
    await tester.pumpWidget(
      stage(
        Column(
          children: [
            _field(
              action: TextInputAction.next,
              onSubmitted: (_) => next.requestFocus(),
            ),
            _field(focusNode: next),
          ],
        ),
      ),
    );
    await tester.showKeyboard(find.byType(FoxTextField).first);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(next.hasFocus, isTrue);
  });

  testWidgets('its edge says where it is: at rest, focused, refused', (
    tester,
  ) async {
    const colors = FoxColors.day;
    await tester.pumpWidget(stage(_field()));
    expect(_edge(tester).color, colors.outline);
    expect(_edge(tester).width, FoxStroke.thin);

    await tester.showKeyboard(find.byType(FoxTextField));
    await tester.pumpAndSettle();
    expect(_edge(tester).color, colors.pick);
    expect(_edge(tester).width, FoxStroke.thick);

    // Refused, whether it is focused or not.
    await tester.pumpWidget(stage(_field(error: 'اكتب اسمك')));
    await tester.pumpAndSettle();
    expect(_edge(tester).color, colors.bad);
    expect(_edge(tester).width, FoxStroke.thick);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(_edge(tester).color, colors.bad);
  });

  testWidgets('while it is busy nothing changes', (tester) async {
    final controller = TextEditingController(text: 'ليان');
    await tester.pumpWidget(stage(_field(controller: controller, busy: true)));
    await tester.tap(find.byType(EditableText));
    await tester.pump();
    expect(tester.testTextInput.hasAnyClients, isFalse);
    expect(controller.text, 'ليان');
  });

  testWidgets('a screen reader meets one text field with its name, its value '
      'and what is wrong with it', (tester) async {
    await tester.pumpWidget(
      stage(_field(text: 'ليان2', note: '(اختياري)', error: 'حروف فقط')),
    );
    final field = find.bySemanticsLabel(RegExp('الاسم'));
    expect(field, findsOneWidget);
    expect(
      tester.getSemantics(field),
      isSemantics(
        label: 'الاسم (اختياري)',
        value: 'ليان2',
        hint: 'حروف فقط',
        isTextField: true,
      ),
    );
    expect(
      tester.getSemantics(field).getSemanticsData().validationResult,
      SemanticsValidationResult.invalid,
    );
  });

  testWidgets('it is 48 high at least, and fits at 130% with a long text', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_field()));
    expect(
      tester.getSize(find.byType(TextField)).height,
      greaterThanOrEqualTo(48),
    );
    await tester.pumpWidget(
      stage(
        Row(
          children: [
            Expanded(
              child: _field(text: longArabic, note: '(اختياري)'),
            ),
            Expanded(
              child: _field(text: longArabic, error: longArabic),
            ),
          ],
        ),
        textScale: 1.3,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  group('the field that opens a choice', () {
    testWidgets('is a button of 48 with its name and its value', (
      tester,
    ) async {
      var opened = 0;
      await tester.pumpWidget(
        stage(_pick(value: '15/03/1998', onPressed: () => opened++)),
      );
      final button = find.bySemanticsLabel(RegExp('تاريخ الميلاد'));
      expect(
        tester.getSemantics(button),
        isSemantics(
          label: 'تاريخ الميلاد (اختياري)',
          value: '15/03/1998',
          isButton: true,
          hasTapAction: true,
        ),
      );
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      await tester.tap(button);
      expect(opened, 1);
    });

    testWidgets('says what to choose while it is empty, and what is wrong', (
      tester,
    ) async {
      await tester.pumpWidget(stage(_pick()));
      final button = find.bySemanticsLabel(RegExp('تاريخ الميلاد'));
      expect(find.text('اختر التاريخ'), findsOneWidget);
      expect(tester.getSemantics(button).value, 'اختر التاريخ');

      await tester.pumpWidget(
        stage(_pick(value: '15/03/1998', error: 'تاريخ غير صحيح')),
      );
      final data = tester.getSemantics(button).getSemanticsData();
      expect(data.hint, 'تاريخ غير صحيح');
      expect(data.validationResult, SemanticsValidationResult.invalid);
    });

    testWidgets('does not open while it is off', (tester) async {
      await tester.pumpWidget(stage(_pick(enabled: false)));
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp('تاريخ الميلاد'))),
        isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
      );
    });

    testWidgets('fits at 130%', (tester) async {
      await tester.pumpWidget(
        stage(_pick(value: longArabic, error: longArabic), textScale: 1.3),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('a field of several lines', () {
    foxGolden(
      'text_area',
      () => [
        _area(),
        _area(text: 'بدون بصل'),
        _area(text: longArabic, count: 'بقي 12 حرفاً'),
        _area(text: 'اتصل بي 0944123456', error: 'لا تكتب أرقام هواتف'),
      ],
    );

    testWidgets('its edge tells the focus and what is refused', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(stage(_area(focusNode: focus)));
      expect(_edge(tester).color, FoxColors.day.outline);
      focus.requestFocus();
      await tester.pumpAndSettle();
      expect(_edge(tester).color, FoxColors.day.pick);
      expect(_edge(tester).width, FoxStroke.thick);

      await tester.pumpWidget(
        stage(_area(focusNode: focus, error: 'لا تكتب أرقام هواتف')),
      );
      expect(_edge(tester).color, FoxColors.day.bad);
      final data = tester
          .getSemantics(find.byType(EditableText))
          .getSemanticsData();
      expect(data.hint, contains('لا تكتب أرقام هواتف'));
      expect(data.validationResult, SemanticsValidationResult.invalid);
    });

    testWidgets('it is two lines high, and grows with what is typed', (
      tester,
    ) async {
      double height() => tester.getSize(find.byType(TextField)).height;
      await tester.pumpWidget(stage(_area()));
      final empty = height();
      expect(empty, greaterThanOrEqualTo(48 + 24));
      await tester.pumpWidget(stage(_area(text: 'بدون بصل')));
      expect(height(), empty);
      await tester.pumpWidget(stage(_area(text: longArabic)));
      expect(height(), greaterThan(empty));
      expect(tester.takeException(), isNull);
    });

    testWidgets('it holds no more than its length, and no new line', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(stage(_area(controller: controller)));
      await tester.enterText(find.byType(EditableText), 'ب' * 120);
      expect(controller.text, 'ب' * 100);
      // Counted as the server counts: a flag is four.
      await tester.enterText(find.byType(EditableText), '${'ب' * 98}🇸🇾');
      expect(controller.text, 'ب' * 98);
      await tester.enterText(find.byType(EditableText), 'بدون\nبصل');
      expect(controller.text, 'بدون بصل');
    });

    testWidgets('what is left stands under it', (tester) async {
      await tester.pumpWidget(stage(_area(count: 'بقي 12 حرفاً')));
      expect(
        tester.getTopLeft(find.text('بقي 12 حرفاً')).dy,
        greaterThan(tester.getBottomLeft(find.byType(TextField)).dy),
      );
      await tester.pumpWidget(stage(_area(count: longArabic), textScale: 1.3));
      expect(tester.takeException(), isNull);
    });
  });
}
