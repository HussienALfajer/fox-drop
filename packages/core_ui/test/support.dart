import 'package:alchemist/alchemist.dart';
import 'package:core_ui/core_ui.dart';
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
      // What is busy moves without end: the first frame is the picture.
      pumpBeforeTest: (tester) => tester.pump(),
      builder: () => Theme(
        data: foxTheme(FoxApp.customer, brightness),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Builder(
            builder: (context) => ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: SizedBox(
                // The test font is a square per letter, wider than the brand's.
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
    );
  }
}
