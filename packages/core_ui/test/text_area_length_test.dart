import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a full text takes nothing in its middle, and keeps its end', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      stage(
        FoxTextArea(controller: controller, label: 'ملاحظة', maxLength: 10),
      ),
    );
    await tester.showKeyboard(find.byType(EditableText));

    /// Writes [more] after the first [at] characters.
    void insert(int at, String more) {
      final text = controller.text;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text.substring(0, at) + more + text.substring(at),
          selection: TextSelection.collapsed(offset: at + more.length),
        ),
      );
    }

    insert(0, '123456789');
    insert(2, 'ab');
    expect(controller.text, '12a3456789');
    expect(controller.selection.extentOffset, 3);
    insert(2, 'c');
    expect(controller.text, '12a3456789');
    expect(controller.selection.extentOffset, 2);
    insert(10, 'z');
    expect(controller.text, '12a3456789');
  });

  testWidgets('a mark that finds no room leaves its letter', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      stage(
        FoxTextArea(controller: controller, label: 'ملاحظة', maxLength: 10),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'ب' * 10);
    await tester.enterText(find.byType(EditableText), '${'ب' * 10}\u0651');
    expect(controller.text, 'ب' * 10);
  });
}
