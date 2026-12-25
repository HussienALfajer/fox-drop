import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

FoxPhoneField _field(
  TextEditingController controller, {
  int length = 9,
  bool complete = false,
  bool busy = false,
  VoidCallback? onCountry,
}) => FoxPhoneField(
  controller: controller,
  label: 'رقم الهاتف',
  callingCode: '963',
  countryLabel: 'الدولة',
  onCountry: onCountry ?? () {},
  length: length,
  complete: complete,
  busy: busy,
);

void main() {
  testWidgets('a number filled by the system keeps its first digits', (
    tester,
  ) async {
    for (final (typed, filled, length) in [
      ('9', '944123456', 9),
      ('5', '5321234567', 10),
      ('+', '+963944123456', 9),
      ('+963', '+963944123456', 9),
      ('9', '963944123456', 9),
      ('0', '0944123456', 9),
      ('0', '00963944123456', 9),
    ]) {
      final controller = TextEditingController(text: typed);
      await tester.pumpWidget(stage(_field(controller, length: length)));
      await tester.enterText(find.byType(EditableText), filled);
      final read = controller.text;
      // The leading 0 may go: the number is the same without it.
      expect(
        read == filled || !filled.startsWith('00') && '0$read' == filled,
        isTrue,
        reason: '$typed, then $filled: $read',
      );
    }
  });

  testWidgets('the input is 48 high for any number and text size', (
    tester,
  ) async {
    for (final scale in [1.0, 1.3]) {
      for (final text in ['', '944123456', '+491512345678901']) {
        await tester.pumpWidget(
          stage(_field(TextEditingController(text: text)), textScale: scale),
        );
        expect(
          tester.getSize(find.byType(EditableText)).height,
          greaterThanOrEqualTo(48),
        );
      }
    }
  });

  testWidgets('a tap at the end of the field opens the keyboard', (
    tester,
  ) async {
    await tester.pumpWidget(stage(_field(TextEditingController())));
    final field = tester.getRect(find.byType(FoxPhoneField));
    await tester.tapAt(field.centerRight - const Offset(24, 0));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('larger text never makes the digits smaller', (tester) async {
    double digit() => tester.getRect(find.text('9')).height;
    await tester.pumpWidget(
      stage(_field(TextEditingController(text: '944123456'), complete: true)),
    );
    final usual = digit();
    await tester.pumpWidget(
      stage(
        _field(TextEditingController(text: '944123456'), complete: true),
        textScale: 1.3,
      ),
    );
    expect(digit(), greaterThanOrEqualTo(usual - 0.1));
  });

  testWidgets('the country cannot change while the number is on its way', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      stage(
        _field(
          TextEditingController(text: '944123456'),
          busy: true,
          onCountry: () => opened++,
        ),
      ),
    );
    await tester.tap(find.text('+963'), warnIfMissed: false);
    expect(opened, 0);
  });

  testWidgets('the search keeps its name, and a code can be begun', (
    tester,
  ) async {
    await tester.pumpWidget(
      stage(
        SizedBox(
          height: 560,
          child: FoxCountryPicker(
            countries: const [
              (iso: 'SY', code: '963', ar: 'سوريا', en: 'Syria'),
            ],
            pinned: const ['SY'],
            selected: 'SY',
            searchHint: 'ابحث',
            pinnedTitle: 'الأكثر استعمالاً',
            allTitle: 'كل الدول',
            emptyText: 'لا دولة',
            onPicked: (_) {},
          ),
        ),
      ),
    );
    for (final typed in ['', '+', '0', '00', '+963', '00963']) {
      await tester.enterText(find.byType(EditableText), typed);
      await tester.pump();
      expect(find.text('سوريا'), findsOneWidget, reason: '«$typed»');
      expect(
        tester.getSemantics(find.byType(EditableText)),
        isSemantics(label: 'ابحث', value: typed, isTextField: true),
      );
    }
  });
}
