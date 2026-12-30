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

  group('four with their icons, two in a row', () {
    const glyphs = {
      'البيت': FoxGlyph.home,
      'العمل': FoxGlyph.work,
      'الأهل': FoxGlyph.family,
      'آخر': FoxGlyph.pin,
    };
    FoxChoice<String> names({String? chosen}) => FoxChoice(
      label: 'اسم العنوان',
      options: [for (final name in glyphs.keys) (name, name)],
      perRow: 2,
      glyph: (name) => glyphs[name]!,
      chosen: chosen,
      onChosen: (_) {},
    );

    foxGolden('choice_icons', () => [names(), names(chosen: 'الأهل')]);

    testWidgets('each stands in its place with its own icon at its end', (
      tester,
    ) async {
      await tester.pumpWidget(stage(names(chosen: 'العمل')));
      Rect at(String name) => tester.getRect(_option(name));
      expect(at('البيت').top, at('العمل').top);
      expect(at('الأهل').top, greaterThan(at('البيت').bottom));
      expect(at('الأهل').top, at('آخر').top);
      expect(at('البيت').left, greaterThan(at('العمل').right));
      expect(at('البيت').size, at('آخر').size);
      for (final MapEntry(key: name, value: glyph) in glyphs.entries) {
        final icon = find.descendant(
          of: _option(name),
          matching: find.byType(FoxIcon),
        );
        expect(tester.widget<FoxIcon>(icon).glyph, glyph);
        // Right to left: the end is on the left of the word.
        expect(
          tester.getCenter(icon).dx,
          lessThan(tester.getRect(find.text(name)).left),
        );
        // On the blue ground it has the word's colour alone.
        expect(tester.widget<FoxIcon>(icon).ember, name != 'العمل');
      }
    });

    testWidgets('they fit at 130%', (tester) async {
      await tester.pumpWidget(stage(names(), textScale: 1.3));
      expect(tester.takeException(), isNull);
      for (final name in glyphs.keys) {
        expect(tester.getSize(_option(name)).height, greaterThanOrEqualTo(48));
      }
    });
  });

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
