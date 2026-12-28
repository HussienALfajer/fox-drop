import 'package:customer/src/home/steady.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late ValueNotifier<Widget?> shown;
  var pressed = 0;
  final banner = GestureDetector(
    onTap: () => pressed++,
    child: const SizedBox(height: 100, child: Text('إعلان')),
  );

  Future<void> open(WidgetTester tester, {bool still = false}) async {
    pressed = 0;
    shown = ValueNotifier(banner);
    addTearDown(shown.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Align(
            alignment: Alignment.topCenter,
            child: ValueListenableBuilder(
              valueListenable: shown,
              builder: (context, child, _) => SoftSize(child: child),
            ),
          ),
        ),
      ),
    );
  }

  double height(WidgetTester tester) =>
      tester.getSize(find.byType(SoftSize)).height;

  testWidgets('what goes is seen until its place is closed', (tester) async {
    await open(tester);
    expect(find.semantics.byLabel('إعلان'), findsOne);
    shown.value = null;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(height(tester), inExclusiveRange(0, 100));
    expect(find.text('إعلان'), findsOneWidget);
    // It is on its way out: no finger and no screen reader finds it.
    await tester.tapAt(tester.getTopLeft(find.byType(SoftSize)));
    expect(pressed, 0);
    expect(find.semantics.byLabel('إعلان'), findsNothing);

    await tester.pumpAndSettle();
    expect(height(tester), 0);
    expect(find.text('إعلان'), findsNothing);
  });

  testWidgets('what comes back before it is gone stays', (tester) async {
    await open(tester);
    shown.value = null;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    shown.value = banner;
    await tester.pumpAndSettle();
    expect(height(tester), 100);
    await tester.tap(find.text('إعلان'));
    expect(pressed, 1);
  });

  testWidgets('a row narrower than the page starts at its start', (
    tester,
  ) async {
    await open(tester);
    // Two orders on a wide screen: a row that scrolls takes the page's width
    // only when it is told to.
    shown.value = const SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(width: 300, height: 100, child: Text('طلبان')),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopRight(find.text('طلبان')).dx,
      tester.getTopRight(find.byType(SoftSize)).dx,
    );
    expect(tester.getSize(find.byType(SoftSize)).width, 800);
  });

  testWidgets('with reduced motion it goes at once', (tester) async {
    await open(tester, still: true);
    shown.value = null;
    await tester.pump();
    expect(height(tester), 0);
    expect(find.text('إعلان'), findsNothing);
  });
}
