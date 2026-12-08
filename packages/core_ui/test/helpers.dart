import 'package:core_theme/core_theme.dart';
import 'package:core_ui/src/fox_box_shape.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const colors = FoxColors.light;

/// Pumps [child] centred in the light theme, right to left by default.
Future<void> pumpFox(
  WidgetTester tester,
  Widget child, {
  TextDirection direction = TextDirection.rtl,
}) => tester.pumpWidget(
  MaterialApp(
    theme: ThemeData(extensions: const [colors]),
    home: Directionality(
      textDirection: direction,
      child: Center(child: child),
    ),
  ),
);

/// The family's box painters inside [of], outermost first.
List<FoxBoxPainter> boxes(WidgetTester tester, Finder of) => tester
    .widgetList<CustomPaint>(
      find.descendant(of: of, matching: find.byType(CustomPaint)),
    )
    .map((paint) => paint.painter)
    .whereType<FoxBoxPainter>()
    .toList();

/// The finder of the CustomPaint that draws the family's box inside [of].
Finder boxFinder(Finder of) => find.descendant(
  of: of,
  matching: find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is FoxBoxPainter,
  ),
);

Color? textColor(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;
