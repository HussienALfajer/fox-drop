import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Material's own buttons keep the contrast rule (design method §5): white on
/// the orange only at 19 bold, and the orange never a text colour.
void main() {
  for (final app in FoxApp.values) {
    for (final brightness in Brightness.values) {
      testWidgets('${app.name}, ${brightness.name}', (tester) async {
        await tester.pumpWidget(
          Theme(
            data: foxTheme(app, brightness),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Column(
                children: [
                  FilledButton(onPressed: () {}, child: const Text('filled')),
                  ElevatedButton(onPressed: () {}, child: const Text('raised')),
                  OutlinedButton(onPressed: () {}, child: const Text('edged')),
                  TextButton(onPressed: () {}, child: const Text('plain')),
                ],
              ),
            ),
          ),
        );
        TextStyle style(String text) => tester
            .widget<RichText>(
              find.descendant(
                of: find.text(text),
                matching: find.byType(RichText),
              ),
            )
            .text
            .style!;
        final colors = switch (brightness) {
          Brightness.light => FoxColors.day,
          Brightness.dark => FoxColors.night,
        };

        expect(style('filled').color, app.onMain(colors));
        expect(style('filled').fontSize, greaterThanOrEqualTo(19));
        expect(style('filled').fontWeight, FoxType.bold);
        for (final text in ['raised', 'edged', 'plain']) {
          expect(style(text).color, colors.pick, reason: text);
        }
      });
    }
  }
}
