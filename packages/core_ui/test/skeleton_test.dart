import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  const bones = FoxSkeleton(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: FoxSpace.sm,
      children: [
        FoxBone(height: 124, radius: FoxRadius.lg),
        FoxBone(width: 150, height: 18),
        FoxBone(width: 110, height: 14),
      ],
    ),
  );
  foxGolden('skeleton', () => const [bones]);

  double strength(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find.descendant(
          of: find.byType(FoxSkeleton),
          matching: find.byType(FadeTransition),
        ),
      )
      .opacity
      .value;

  testWidgets('it breathes while it waits', (tester) async {
    await tester.pumpWidget(stage(bones));
    expect(strength(tester), 1);
    await tester.pump(const Duration(milliseconds: 900));
    expect(strength(tester), closeTo(0.55, 0.01));
    await tester.pump(const Duration(milliseconds: 900));
    expect(strength(tester), closeTo(1, 0.01));
  });

  testWidgets('with reduced motion it stands still', (tester) async {
    await tester.pumpWidget(stage(bones, reducedMotion: true));
    await tester.pump(const Duration(milliseconds: 900));
    expect(strength(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a screen reader meets nothing in it', (tester) async {
    await tester.pumpWidget(stage(bones));
    expect(
      find.descendant(
        of: find.byType(FoxSkeleton),
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
  });
}
