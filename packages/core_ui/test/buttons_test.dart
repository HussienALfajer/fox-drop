import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:core_ui/src/fox_box_shape.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _label = 'تأكيد الطلب';
const _colors = FoxColors.light;

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  TextDirection direction = TextDirection.rtl,
}) => tester.pumpWidget(
  MaterialApp(
    theme: ThemeData(extensions: const [_colors]),
    home: Directionality(
      textDirection: direction,
      child: Center(child: child),
    ),
  ),
);

// The painter that draws the family's box inside the widget [of].
FoxBoxPainter _box(WidgetTester tester, Finder of) => tester
    .widgetList<CustomPaint>(
      find.descendant(of: of, matching: find.byType(CustomPaint)),
    )
    .map((paint) => paint.painter)
    .whereType<FoxBoxPainter>()
    .single;

Color? _labelColor(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  group('disabled', () {
    testWidgets('a null onPressed shows the disabled look', (tester) async {
      await _pump(tester, const FoxButton(label: _label, onPressed: null));
      final box = _box(tester, find.byType(FoxButton));
      expect(box.fill, _colors.bgTrack);
      expect(box.outline, isNull);
      expect(_labelColor(tester, _label), _colors.textSecondary);
    });

    testWidgets('an outline kind loses its outline when disabled', (
      tester,
    ) async {
      await _pump(
        tester,
        const FoxButton(
          label: _label,
          onPressed: null,
          tone: FoxButtonTone.outline,
        ),
      );
      final box = _box(tester, find.byType(FoxButton));
      expect(box.fill, _colors.bgTrack);
      expect(box.outline, isNull);
    });

    testWidgets('a kind without a fill stays unfilled', (tester) async {
      await _pump(
        tester,
        const FoxButton(
          label: _label,
          onPressed: null,
          tone: FoxButtonTone.text,
        ),
      );
      expect(_box(tester, find.byType(FoxButton)).fill, isNull);
      expect(_labelColor(tester, _label), _colors.textSecondary);
    });

    testWidgets('a disabled button ignores taps', (tester) async {
      await _pump(tester, const FoxButton(label: _label, onPressed: null));
      await tester.tap(find.byType(FoxButton), warnIfMissed: false);
      await tester.pump();
      expect(tester.takeException(), isNull);
      final semantics = tester.getSemantics(find.byType(FoxButton));
      expect(
        semantics,
        isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
      );
    });

    testWidgets('a disabled link and icon button ignore taps', (tester) async {
      await _pump(
        tester,
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FoxLink(label: 'تغيير', onPressed: null),
            FoxIconButton(
              icon: FoxIcons.plus,
              semanticLabel: 'إضافة',
              onPressed: null,
            ),
          ],
        ),
      );
      expect(
        tester.getSemantics(find.byType(FoxLink)),
        isSemantics(isEnabled: false, hasTapAction: false),
      );
      expect(
        tester.getSemantics(find.byType(FoxIconButton)),
        isSemantics(isEnabled: false, hasTapAction: false),
      );
    });
  });

  group('loading', () {
    testWidgets('keeps the width and blocks taps', (tester) async {
      var taps = 0;
      await _pump(tester, FoxButton(label: _label, onPressed: () => taps++));
      final idle = tester.getSize(find.byType(FoxButton));
      await tester.tap(find.byType(FoxButton));
      expect(taps, 1);

      await _pump(
        tester,
        FoxButton(label: _label, onPressed: () => taps++, loading: true),
      );
      expect(tester.getSize(find.byType(FoxButton)), idle);
      await tester.tap(find.byType(FoxButton), warnIfMissed: false);
      expect(taps, 1);
      // The label is hidden by opacity, so it still takes its width and is
      // still read.
      expect(find.text(_label), findsOneWidget);
    });

    testWidgets('the price button keeps its size and blocks taps', (
      tester,
    ) async {
      var taps = 0;
      Widget button({required bool loading}) => SizedBox(
        width: 328,
        child: FoxPriceButton(
          label: 'إرسال الطلب',
          amount: '250 ₺',
          onPressed: () => taps++,
          loading: loading,
        ),
      );
      await _pump(tester, button(loading: false));
      final idle = tester.getSize(find.byType(FoxPriceButton));
      await _pump(tester, button(loading: true));
      expect(tester.getSize(find.byType(FoxPriceButton)), idle);
      await tester.tap(find.byType(FoxPriceButton), warnIfMissed: false);
      expect(taps, 0);
    });
  });

  group('touch area', () {
    testWidgets('a small button is at least 48 high', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        FoxButton(
          label: _label,
          onPressed: () => taps++,
          size: FoxButtonSize.sm,
        ),
      );
      final area = tester.getRect(find.byType(FoxButton));
      expect(area.height, greaterThanOrEqualTo(48));
      // The drawn box is 36 high: a tap just above it still counts.
      final drawn = tester.getRect(
        find.descendant(
          of: find.byType(FoxButton),
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is FoxBoxPainter,
          ),
        ),
      );
      expect(drawn.height, FoxSize.size36);
      await tester.tapAt(Offset(area.center.dx, area.top + 2));
      expect(taps, 1);
    });

    testWidgets('a small icon button is at least 48 by 48', (tester) async {
      await _pump(
        tester,
        FoxIconButton(
          icon: FoxIcons.plus,
          semanticLabel: 'إضافة',
          onPressed: () {},
          size: FoxIconButtonSize.sm,
        ),
      );
      final area = tester.getSize(find.byType(FoxIconButton));
      expect(area.width, greaterThanOrEqualTo(48));
      expect(area.height, greaterThanOrEqualTo(48));
    });

    testWidgets('a standalone link is at least 48 high', (tester) async {
      await _pump(tester, FoxLink(label: 'تغيير', onPressed: () {}));
      expect(
        tester.getSize(find.byType(FoxLink)).height,
        greaterThanOrEqualTo(48),
      );
    });
  });

  group('shape', () {
    testWidgets('the square corner sits at the bottom end', (tester) async {
      await _pump(tester, FoxButton(label: _label, onPressed: () {}));
      final rtl = _box(tester, find.byType(FoxButton)).borderRadius;
      expect(rtl.bottomLeft, Radius.zero);
      expect(rtl.bottomRight, const Radius.circular(FoxRadius.radiusSm));
      expect(rtl.topLeft, const Radius.circular(FoxRadius.radiusSm));
      expect(rtl.topRight, const Radius.circular(FoxRadius.radiusSm));

      await _pump(
        tester,
        FoxButton(label: _label, onPressed: () {}),
        direction: TextDirection.ltr,
      );
      final ltr = _box(tester, find.byType(FoxButton)).borderRadius;
      expect(ltr.bottomRight, Radius.zero);
      expect(ltr.bottomLeft, const Radius.circular(FoxRadius.radiusSm));
    });

    testWidgets('pressing tightens the round corners', (tester) async {
      await _pump(tester, FoxButton(label: _label, onPressed: () {}));
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(FoxButton)),
      );
      await tester.pump();
      final pressed = _box(tester, find.byType(FoxButton)).borderRadius;
      expect(pressed.topLeft, const Radius.circular(FoxRadius.radiusXs));
      expect(pressed.bottomLeft, Radius.zero);
      await gesture.up();
      await tester.pump();
      expect(
        _box(tester, find.byType(FoxButton)).borderRadius.topLeft,
        const Radius.circular(FoxRadius.radiusSm),
      );
    });

    testWidgets('a kind without a fill shows the track when pressed', (
      tester,
    ) async {
      await _pump(
        tester,
        FoxButton(
          label: _label,
          onPressed: () {},
          tone: FoxButtonTone.text,
          statesController: WidgetStatesController({WidgetState.pressed}),
        ),
      );
      expect(_box(tester, find.byType(FoxButton)).fill, _colors.bgTrack);
      expect(_labelColor(tester, _label), _colors.textPrimary);
    });

    testWidgets('focus draws the ring', (tester) async {
      await _pump(
        tester,
        FoxButton(
          label: _label,
          onPressed: () {},
          statesController: WidgetStatesController({WidgetState.focused}),
        ),
      );
      expect(_box(tester, find.byType(FoxButton)).ring, _colors.borderSelected);
    });
  });

  group('semantics', () {
    testWidgets('a button is read by its label', (tester) async {
      await _pump(tester, FoxButton(label: _label, onPressed: () {}));
      expect(
        tester.getSemantics(find.byType(FoxButton)),
        isSemantics(
          label: _label,
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
          isFocusable: true,
        ),
      );
    });

    testWidgets('an icon button is read by its semantic label', (tester) async {
      await _pump(
        tester,
        FoxIconButton(
          icon: FoxIcons.plus,
          semanticLabel: 'إضافة',
          onPressed: () {},
        ),
      );
      expect(
        tester.getSemantics(find.byType(FoxIconButton)),
        isSemantics(label: 'إضافة', isButton: true, hasTapAction: true),
      );
    });

    testWidgets('a link is read as a link', (tester) async {
      await _pump(tester, FoxLink(label: 'عرض الكل', onPressed: () {}));
      expect(
        tester.getSemantics(find.byType(FoxLink)),
        isSemantics(label: 'عرض الكل', isLink: true, hasTapAction: true),
      );
    });

    testWidgets('the price button reads its label and amount', (tester) async {
      await _pump(
        tester,
        SizedBox(
          width: 328,
          child: FoxPriceButton(
            label: 'إرسال الطلب',
            amount: '250 ₺',
            onPressed: () {},
          ),
        ),
      );
      final semantics = tester.getSemantics(find.byType(FoxPriceButton));
      expect(semantics.label, contains('إرسال الطلب'));
      expect(semantics.label, contains('250 ₺'));
    });
  });

  group('keyboard', () {
    testWidgets('Enter activates a focused button', (tester) async {
      var taps = 0;
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await _pump(
        tester,
        FoxButton(label: _label, onPressed: () => taps++, focusNode: focus),
      );
      focus.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(taps, 1);
    });
  });
}
