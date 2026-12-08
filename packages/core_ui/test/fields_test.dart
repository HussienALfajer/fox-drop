import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _clear = 'مسح';

Widget _sized(Widget field) => SizedBox(width: 328, child: field);

void main() {
  group('Text field', () {
    testWidgets('keeps its size when focused and in error', (tester) async {
      Future<Size> boxSize(Widget field) async {
        await pumpFox(tester, _sized(field));
        return tester.getSize(boxFinder(find.byType(FoxTextField)));
      }

      final plain = await boxSize(const FoxTextField(label: 'الاسم'));
      expect(plain.height, FoxSize.size52);
      final focused = await boxSize(
        FoxTextField(
          label: 'الاسم',
          statesController: WidgetStatesController({WidgetState.focused}),
        ),
      );
      final error = await boxSize(
        const FoxTextField(label: 'الاسم', error: 'هذا الحقل مطلوب'),
      );
      expect(focused, plain);
      expect(error, plain);
    });

    testWidgets('focused draws the 2 px selected outline', (tester) async {
      await pumpFox(
        tester,
        _sized(
          FoxTextField(
            label: 'الاسم',
            statesController: WidgetStatesController({WidgetState.focused}),
          ),
        ),
      );
      final box = boxes(tester, find.byType(FoxTextField)).single;
      expect(box.outline, colors.borderSelected);
      expect(box.outlineWidth, FoxStroke.strokeThick);
    });

    testWidgets('the error message replaces the helper', (tester) async {
      await pumpFox(
        tester,
        _sized(const FoxTextField(label: 'الاسم', helper: 'يظهر للمطعم')),
      );
      expect(find.text('يظهر للمطعم'), findsOneWidget);

      await pumpFox(
        tester,
        _sized(
          const FoxTextField(
            label: 'الاسم',
            helper: 'يظهر للمطعم',
            error: 'هذا الحقل مطلوب',
          ),
        ),
      );
      expect(find.text('يظهر للمطعم'), findsNothing);
      expect(textColor(tester, 'هذا الحقل مطلوب'), colors.textDanger);
      final box = boxes(tester, find.byType(FoxTextField)).single;
      expect(box.outline, colors.borderDanger);
      expect(box.outlineWidth, FoxStroke.strokeThick);
    });

    testWidgets('a disabled field takes no input', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpFox(
        tester,
        _sized(
          FoxTextField(label: 'الاسم', controller: controller, enabled: false),
        ),
      );
      await tester.tap(find.byType(EditableText), warnIfMissed: false);
      await tester.pump();
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.readOnly, isTrue);
      expect(editable.focusNode.hasFocus, isFalse);
      final box = boxes(tester, find.byType(FoxTextField)).single;
      expect(box.fill, colors.bgTrack);
      expect(box.outline, isNull);
    });

    testWidgets('typed text reaches the caller\'s controller', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpFox(
        tester,
        _sized(FoxTextField(label: 'الاسم', controller: controller)),
      );
      await tester.enterText(find.byType(EditableText), 'أحمد');
      expect(controller.text, 'أحمد');
    });

    testWidgets('multi is taller than single', (tester) async {
      await pumpFox(
        tester,
        _sized(
          const FoxTextField(label: 'ملاحظة', lines: FoxTextFieldLines.multi),
        ),
      );
      expect(
        tester.getSize(boxFinder(find.byType(FoxTextField))).height,
        greaterThan(FoxSize.size52),
      );
    });
  });

  group('Search field', () {
    testWidgets('is 44 high', (tester) async {
      await pumpFox(tester, _sized(const FoxSearchField(clearLabel: _clear)));
      expect(
        tester.getSize(boxFinder(find.byType(FoxSearchField))).height,
        FoxSize.size44,
      );
    });

    testWidgets('the clear button shows with text and empties it', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpFox(
        tester,
        _sized(FoxSearchField(clearLabel: _clear, controller: controller)),
      );
      expect(find.bySemanticsLabel(_clear), findsNothing);
      await tester.enterText(find.byType(EditableText), 'شاورما');
      await tester.pump();
      expect(find.bySemanticsLabel(_clear), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(_clear));
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(find.bySemanticsLabel(_clear), findsNothing);
    });

    testWidgets('keeps its size when focused', (tester) async {
      await pumpFox(
        tester,
        _sized(
          FoxSearchField(
            clearLabel: _clear,
            statesController: WidgetStatesController({WidgetState.focused}),
          ),
        ),
      );
      expect(
        tester.getSize(boxFinder(find.byType(FoxSearchField))).height,
        FoxSize.size44,
      );
    });
  });

  group('Amount field', () {
    testWidgets('refuses anything but Western digits', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpFox(
        tester,
        _sized(
          FoxAmountField(
            caption: 'المبلغ المستلم',
            currency: '₺',
            controller: controller,
          ),
        ),
      );
      await tester.enterText(find.byType(EditableText), '١٢a3.5-');
      expect(controller.text, '35');
    });

    testWidgets('the error replaces the helper and keeps the size', (
      tester,
    ) async {
      await pumpFox(
        tester,
        _sized(
          const FoxAmountField(
            caption: 'المبلغ المستلم',
            currency: '₺',
            helper: 'المطلوب 1,250',
          ),
        ),
      );
      final plain = tester.getSize(boxFinder(find.byType(FoxAmountField)));
      await pumpFox(
        tester,
        _sized(
          const FoxAmountField(
            caption: 'المبلغ المستلم',
            currency: '₺',
            helper: 'المطلوب 1,250',
            error: 'أقل من المطلوب',
          ),
        ),
      );
      expect(find.text('المطلوب 1,250'), findsNothing);
      expect(textColor(tester, 'أقل من المطلوب'), colors.textDanger);
      expect(tester.getSize(boxFinder(find.byType(FoxAmountField))), plain);
    });
  });
}
