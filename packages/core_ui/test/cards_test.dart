import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_ui/src/fox_box_shape.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _content = SizedBox(height: 72);

Widget _sized(Widget card) => SizedBox(width: 328, child: card);

void main() {
  group('ember', () {
    for (final direction in TextDirection.values) {
      testWidgets('sits in the square corner, ${direction.name}', (
        tester,
      ) async {
        await pumpFox(
          tester,
          _sized(const FoxCard(title: 'عنوان', child: _content)),
          direction: direction,
        );
        final card = tester.getRect(find.byType(FoxCard));
        final ember = tester.getRect(find.byType(FoxEmber));
        expect(ember.size, const Size.square(FoxSize.size20));
        expect(ember.bottom, card.bottom);
        if (direction == TextDirection.rtl) {
          expect(ember.left, card.left);
        } else {
          expect(ember.right, card.right);
        }
        final radius = foxBoxRadius(FoxRadius.radiusSm, direction);
        expect(
          direction == TextDirection.rtl
              ? radius.bottomLeft
              : radius.bottomRight,
          Radius.zero,
        );
      });
    }

    testWidgets('a number card carries it too', (tester) async {
      await pumpFox(
        tester,
        const FoxNumberCard(caption: 'طلبات اليوم', value: '128'),
      );
      expect(find.byType(FoxEmber), findsOneWidget);
    });
  });

  group('selected', () {
    testWidgets('keeps its fill and shows the outline and the check', (
      tester,
    ) async {
      await pumpFox(
        tester,
        _sized(const FoxCard(tone: FoxCardTone.selected, child: _content)),
      );
      final box = boxes(tester, find.byType(FoxCard)).first;
      expect(box.fill, colors.bgSurface);
      expect(box.outline, colors.borderSelected);
      expect(box.outlineWidth, FoxStroke.strokeThick);
      expect(
        tester
            .widgetList<FoxIcon>(find.byType(FoxIcon))
            .map((icon) => icon.icon),
        contains(FoxIcons.check),
      );
    });

    test('a selected card with a header action asserts', () {
      expect(
        () => FoxCard(
          title: 'عنوان',
          tone: FoxCardTone.selected,
          action: 'تغيير',
          onAction: () {},
          child: _content,
        ),
        throwsAssertionError,
      );
    });
  });

  group('header', () {
    testWidgets('the action is a standalone link with no chevron', (
      tester,
    ) async {
      var calls = 0;
      await pumpFox(
        tester,
        _sized(
          FoxCard(
            title: 'عنوان التوصيل',
            action: 'تغيير',
            onAction: () => calls++,
            child: _content,
          ),
        ),
      );
      final link = tester.widget<FoxLink>(find.byType(FoxLink));
      expect(link.kind, FoxLinkKind.standalone);
      expect(link.chevron, isNull);
      expect(link.label, 'تغيير');
      await tester.tap(find.byType(FoxLink));
      expect(calls, 1);
    });

    testWidgets('the step badge shows beside the title', (tester) async {
      await pumpFox(
        tester,
        _sized(const FoxCard(title: 'عنوان', step: '2', child: _content)),
      );
      final badge = tester.widget<FoxStepBadge>(find.byType(FoxStepBadge));
      expect(badge.number, '2');
      expect(badge.state, FoxStepBadgeState.current);
    });

    testWidgets('without a title there is no header', (tester) async {
      await pumpFox(tester, _sized(const FoxCard(child: _content)));
      expect(find.byType(Text), findsNothing);
    });
  });

  group('Number card', () {
    testWidgets('the danger value is text/danger', (tester) async {
      await pumpFox(
        tester,
        const FoxNumberCard(
          caption: 'طلبات متأخرة',
          value: '3',
          unit: 'طلب',
          tone: FoxNumberCardTone.danger,
        ),
      );
      expect(textColor(tester, '3'), colors.textDanger);
      expect(textColor(tester, 'طلب'), colors.textSecondary);
    });

    testWidgets('unit and note are optional', (tester) async {
      await pumpFox(
        tester,
        const FoxNumberCard(caption: 'طلبات اليوم', value: '128'),
      );
      expect(find.byType(Text), findsNWidgets(2));
    });
  });
}
