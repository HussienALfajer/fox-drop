import 'package:alchemist/alchemist.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

const longArabic =
    'تعذّر التحقق من هذا التطبيق. حدّثه من المتجر وحاول مرة أخرى، أو تواصل مع '
    'فريق الدعم ليساعدك على تسجيل الدخول وإكمال طلبك من المطعم';

/// [child] as the customer app shows it: Arabic, right to left, on a small
/// phone's width.
Widget stage(
  Widget child, {
  Brightness brightness = Brightness.light,
  double textScale = 1,
  bool reducedMotion = false,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: foxTheme(FoxApp.customer, brightness),
  builder: (context, page) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(textScale),
      disableAnimations: reducedMotion,
    ),
    child: Directionality(textDirection: TextDirection.rtl, child: page!),
  ),
  home: Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 328),
        child: child,
      ),
    ),
  ),
);

/// Two pictures of a component, `<name>_day` and `<name>_night`: each of
/// [states] under the one before it.
void foxGolden(String name, List<Widget> Function() states) {
  for (final brightness in Brightness.values) {
    final time = brightness == Brightness.light ? 'day' : 'night';
    goldenTest(
      '$name, every state by $time',
      fileName: '${name}_$time',
      // What is busy moves without end, so nothing is waited for but the edge
      // of a field that takes the focus.
      pumpBeforeTest: (tester) async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      },
      // Alchemist draws the invisible input of a digit field as a black block
      // over the digits: it is scrolled out of its own frame.
      whilePerforming: (tester) async {
        for (final input
            in tester.allRenderObjects.whereType<RenderEditable>()) {
          if (input.text?.style?.color?.a == 0) {
            input.offset = ViewportOffset.fixed(10000);
          }
        }
        return null;
      },
      builder: () => Theme(
        data: foxTheme(FoxApp.customer, brightness),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            // Without motion, so what springs in is there in the first frame.
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: DefaultTextStyle(
                style: Theme.of(context).textTheme.bodyLarge!,
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.surface,
                  child: SizedBox(
                    // The test font is a square per letter, wider than the
                    // brand's.
                    width: 600,
                    child: Padding(
                      padding: const EdgeInsets.all(FoxSpace.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: FoxSpace.lg,
                        children: states(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
