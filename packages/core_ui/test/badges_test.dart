import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  group('Count badge', () {
    for (final size in FoxCountBadgeSize.values) {
      testWidgets('${size.name} is never narrower than high', (tester) async {
        await pumpFox(tester, FoxCountBadge(count: '3', size: size));
        final one = tester.getSize(find.byType(FoxCountBadge));
        expect(one.width, one.height);

        await pumpFox(tester, FoxCountBadge(count: '128', size: size));
        final three = tester.getSize(find.byType(FoxCountBadge));
        expect(three.height, one.height);
        expect(three.width, greaterThan(three.height));
      });
    }
  });

  group('Step badge', () {
    BorderRadius radius(WidgetTester tester, TextDirection direction) {
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: find.byType(FoxStepBadge),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      return decoration.borderRadius!.resolve(direction);
    }

    testWidgets('the current step has its square corner at the bottom end', (
      tester,
    ) async {
      const badge = FoxStepBadge(number: '1', state: FoxStepBadgeState.current);
      await pumpFox(tester, badge);
      expect(radius(tester, TextDirection.rtl).bottomLeft, Radius.zero);
      expect(radius(tester, TextDirection.rtl).bottomRight, isNot(Radius.zero));

      await pumpFox(tester, badge, direction: TextDirection.ltr);
      expect(radius(tester, TextDirection.ltr).bottomRight, Radius.zero);
      expect(radius(tester, TextDirection.ltr).bottomLeft, isNot(Radius.zero));
    });

    testWidgets('a done step shows a check, not its number', (tester) async {
      await pumpFox(
        tester,
        const FoxStepBadge(number: '2', state: FoxStepBadgeState.done),
      );
      expect(tester.widget<FoxIcon>(find.byType(FoxIcon)).icon, FoxIcons.check);
      expect(find.text('2'), findsNothing);
    });

    testWidgets('an upcoming number is text/primary', (tester) async {
      await pumpFox(
        tester,
        const FoxStepBadge(number: '3', state: FoxStepBadgeState.upcoming),
      );
      expect(textColor(tester, '3'), colors.textPrimary);
    });
  });

  group('Status badge', () {
    for (final tone in [
      FoxStatusBadgeTone.warning,
      FoxStatusBadgeTone.success,
    ]) {
      test('solid with ${tone.name} asserts', () {
        expect(
          () => FoxStatusBadge(
            label: 'x',
            tone: tone,
            emphasis: FoxStatusBadgeEmphasis.solid,
          ),
          throwsAssertionError,
        );
      });
    }

    test('solid with danger or neutral is allowed', () {
      for (final tone in [
        FoxStatusBadgeTone.danger,
        FoxStatusBadgeTone.neutral,
      ]) {
        expect(
          () => FoxStatusBadge(
            label: 'x',
            tone: tone,
            emphasis: FoxStatusBadgeEmphasis.solid,
          ),
          returnsNormally,
        );
      }
    });

    testWidgets('it is a pill of 24', (tester) async {
      await pumpFox(
        tester,
        const FoxStatusBadge(label: 'متأخر', tone: FoxStatusBadgeTone.danger),
      );
      expect(tester.getSize(find.byType(FoxStatusBadge)).height, 24);
      expect(textColor(tester, 'متأخر'), colors.textDanger);
    });
  });

  group('Tag', () {
    testWidgets('it is a pill of 28 with its optional icon', (tester) async {
      await pumpFox(
        tester,
        const FoxTag(label: 'توصيل 25 دقيقة', icon: FoxIcons.clock),
      );
      expect(tester.getSize(find.byType(FoxTag)).height, 28);
      expect(tester.widget<FoxIcon>(find.byType(FoxIcon)).icon, FoxIcons.clock);

      await pumpFox(tester, const FoxTag(label: 'توصيل 25 دقيقة'));
      expect(find.byType(FoxIcon), findsNothing);
    });
  });

  group('Status strip', () {
    for (final tone in FoxStatusStripTone.values) {
      testWidgets('the ${tone.name} icon follows its tone', (tester) async {
        await pumpFox(
          tester,
          SizedBox(
            width: 328,
            child: FoxStatusStrip(message: 'رسالة', tone: tone),
          ),
        );
        expect(
          tester.widget<FoxIcon>(find.byType(FoxIcon)).icon,
          tone == FoxStatusStripTone.success ? FoxIcons.check : FoxIcons.alert,
        );
      });
    }

    testWidgets('its action is called', (tester) async {
      var calls = 0;
      await pumpFox(
        tester,
        SizedBox(
          width: 328,
          child: FoxStatusStrip(
            message: 'تأخر الطلب',
            tone: FoxStatusStripTone.danger,
            action: 'التفاصيل',
            onAction: () => calls++,
          ),
        ),
      );
      await tester.tap(find.text('التفاصيل'));
      expect(calls, 1);
      expect(tester.getSize(find.byType(FoxStatusStrip)).height, 48);
    });

    testWidgets('at the top it is square', (tester) async {
      await pumpFox(
        tester,
        const SizedBox(
          width: 360,
          child: FoxStatusStrip(
            message: 'لا يوجد اتصال',
            tone: FoxStatusStripTone.neutral,
            placement: FoxStatusStripPlacement.top,
          ),
        ),
      );
      final box = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(FoxStatusStrip),
              matching: find.byType(DecoratedBox),
            ),
          )
          .first;
      expect((box.decoration as BoxDecoration).borderRadius, isNull);
    });

    test('an action needs its callback', () {
      expect(
        () => FoxStatusStrip(
          message: 'x',
          tone: FoxStatusStripTone.neutral,
          action: 'y',
        ),
        throwsAssertionError,
      );
    });
  });
}
