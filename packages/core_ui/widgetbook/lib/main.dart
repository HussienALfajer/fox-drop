import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';

import 'buttons.dart';
import 'countries.dart';
import 'fields.dart';
import 'food.dart';
import 'fox.dart';
import 'lists.dart';
import 'navigation.dart';
import 'notes.dart';

/// The workshop: `flutter run -d chrome` from this folder.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadFoxFonts();
  runApp(const Workshop());
}

class Workshop extends StatelessWidget {
  const Workshop({super.key});

  @override
  Widget build(BuildContext context) => Widgetbook(
    initialRoute: '/?path=buttons/main',
    appBuilder: (context, child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      // A navigator of its own: the app's would read the browser's address,
      // which names the workshop's page.
      builder: (context, _) => Directionality(
        textDirection: TextDirection.rtl,
        child: Navigator(
          pages: [MaterialPage<void>(child: child)],
          onDidRemovePage: (_) {},
        ),
      ),
    ),
    addons: [
      ViewportAddon([
        Viewports.none,
        IosViewports.iPhone13,
        AndroidViewports.samsungGalaxyA50,
      ]),
      ThemeAddon<ThemeData>(
        themes: [
          for (final (name, brightness) in [
            ('day', Brightness.light),
            ('night', Brightness.dark),
          ])
            WidgetbookTheme(
              name: name,
              data: foxTheme(FoxApp.customer, brightness),
            ),
        ],
        themeBuilder: (context, theme, child) =>
            Theme(data: theme, child: child),
      ),
      TextScaleAddon(min: 1, max: 1.3, divisions: 3),
    ],
    directories: [
      WidgetbookComponent(
        name: 'buttons',
        useCases: [
          WidgetbookUseCase(name: 'main', builder: mainButtonPage),
          WidgetbookUseCase(name: 'second', builder: secondButtonPage),
          WidgetbookUseCase(name: 'outline', builder: outlineButtonPage),
          WidgetbookUseCase(name: 'quiet', builder: quietButtonPage),
          WidgetbookUseCase(name: 'round', builder: roundButtonPage),
          WidgetbookUseCase(name: 'loader', builder: loaderPage),
        ],
      ),
      WidgetbookComponent(
        name: 'fields',
        useCases: [
          WidgetbookUseCase(name: 'phone', builder: phoneFieldPage),
          WidgetbookUseCase(name: 'code', builder: codeFieldPage),
          WidgetbookUseCase(name: 'text', builder: textFieldPage),
          WidgetbookUseCase(name: 'area', builder: textAreaPage),
          WidgetbookUseCase(name: 'choice', builder: choicePage),
          WidgetbookUseCase(name: 'option', builder: optionPage),
          WidgetbookUseCase(name: 'stepper', builder: stepperPage),
        ],
      ),
      WidgetbookComponent(
        name: 'countries',
        useCases: [
          WidgetbookUseCase(name: 'sheet', builder: countrySheetPage),
          WidgetbookUseCase(name: 'try', builder: countryTryPage),
        ],
      ),
      WidgetbookComponent(
        name: 'fox',
        useCases: [
          WidgetbookUseCase(name: 'scenes', builder: foxScenesPage),
          WidgetbookUseCase(name: 'try', builder: foxTryPage),
          WidgetbookUseCase(name: 'heads', builder: foxHeadsPage),
          WidgetbookUseCase(name: 'order', builder: orderFoxPage),
          WidgetbookUseCase(name: 'order-try', builder: orderTryPage),
        ],
      ),
      WidgetbookComponent(
        name: 'food',
        useCases: [WidgetbookUseCase(name: 'categories', builder: foodPage)],
      ),
      WidgetbookComponent(
        name: 'navigation',
        useCases: [WidgetbookUseCase(name: 'bar', builder: navBarPage)],
      ),
      WidgetbookComponent(
        name: 'lists',
        useCases: [
          WidgetbookUseCase(name: 'chips', builder: chipPage),
          WidgetbookUseCase(name: 'strip', builder: stripPage),
          WidgetbookUseCase(name: 'skeleton', builder: skeletonPage),
        ],
      ),
      WidgetbookComponent(
        name: 'texts',
        useCases: [
          WidgetbookUseCase(name: 'note', builder: notePage),
          WidgetbookUseCase(name: 'icons', builder: iconPage),
        ],
      ),
    ],
  );
}
