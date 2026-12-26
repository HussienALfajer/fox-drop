import 'package:core_api/core_api.dart' show Date;
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/profile/birthday_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final _today = Date(2026, 12, 26);

/// What the sheet answered; null while it is open or closed with no choice.
class _Answer {
  BirthdayChoice? choice;
  bool closed = false;
}

Future<_Answer> _open(
  WidgetTester tester, {
  Date? chosen,
  Size size = const Size(390, 844),
  double text = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final answer = _Answer();
  await tester.pumpWidget(
    MaterialApp(
      theme: foxTheme(FoxApp.customer, Brightness.light),
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            answer
              ..choice = await showBirthdaySheet(
                context,
                chosen: chosen,
                today: _today,
              )
              ..closed = true;
          },
          child: const Text('open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return answer;
}

/// Turns the wheels, given as they are read: the day, the month, the year.
Future<void> _turn(WidgetTester tester, {int? day, int? month, int? year}) =>
    turnBirthday(tester, today: _today, day: day, month: month, year: year);

FoxButton _done(WidgetTester tester) =>
    tester.widget(find.widgetWithText(FoxButton, 'تم'));

void main() {
  testWidgets('says what is still to be chosen, and stays closed until then', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('تاريخ الميلاد'), findsOneWidget);
    expect(find.text('اختر اليوم والشهر والسنة'), findsOneWidget);
    expect(_done(tester).onPressed, isNull);
    expect(find.text('إزالة التاريخ'), findsNothing);

    await _turn(tester, month: 3);
    expect(find.text('اختر اليوم والسنة'), findsOneWidget);
    await _turn(tester, day: 15);
    expect(find.text('اختر السنة'), findsOneWidget);
    expect(_done(tester).onPressed, isNull);
  });

  testWidgets('answers the day that was chosen', (tester) async {
    final answer = await _open(tester);
    await _turn(tester, day: 15, month: 3, year: 1998);
    expect(find.text('15 آذار 1998'), findsOneWidget);
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();
    expect(answer.choice?.date, Date(1998, 3, 15));
  });

  testWidgets('a day its month does not have is said, and not taken', (
    tester,
  ) async {
    await _open(tester);
    await _turn(tester, day: 31, month: 2, year: 1998);
    expect(find.text('لا يوجد يوم 31 في شباط 1998'), findsOneWidget);
    expect(_done(tester).onPressed, isNull);

    await _turn(tester, day: 29);
    expect(find.text('لا يوجد يوم 29 في شباط 1998'), findsOneWidget);
    expect(_done(tester).onPressed, isNull);

    // A leap year.
    await _turn(tester, year: 2000);
    expect(find.text('29 شباط 2000'), findsOneWidget);
    expect(_done(tester).onPressed, isNotNull);
  });

  testWidgets('only a day before today', (tester) async {
    await _open(tester);
    await _turn(tester, day: 26, month: 12, year: 2026);
    expect(find.text('اختر تاريخاً قبل اليوم'), findsOneWidget);
    expect(_done(tester).onPressed, isNull);
    await _turn(tester, day: 27);
    expect(find.text('اختر تاريخاً قبل اليوم'), findsOneWidget);
    await _turn(tester, day: 25);
    expect(find.text('25 كانون الأول 2026'), findsOneWidget);
    expect(_done(tester).onPressed, isNotNull);
  });

  testWidgets('opens on the chosen day, and can take it away', (tester) async {
    final answer = await _open(tester, chosen: Date(1998, 3, 15));
    expect(find.text('15 آذار 1998'), findsOneWidget);
    await tester.tap(find.text('إزالة التاريخ'));
    await tester.pumpAndSettle();
    expect(answer.choice, isNotNull);
    expect(answer.choice!.date, isNull);
  });

  testWidgets('closing it chooses nothing', (tester) async {
    final answer = await _open(tester, chosen: Date(1998, 3, 15));
    await _turn(tester, day: 20);
    await tester.tap(find.bySemanticsLabel('إغلاق').last);
    await tester.pumpAndSettle();
    expect(answer.closed, isTrue);
    expect(answer.choice, isNull);
  });

  testWidgets('a tap on a line brings it to the middle', (tester) async {
    await _open(tester);
    await tester.tap(find.text('2 · شباط'));
    await tester.pumpAndSettle();
    expect(find.text('اختر اليوم والسنة'), findsOneWidget);
  });

  testWidgets('a screen reader turns each wheel by its name', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, chosen: Date(1998, 3, 15));
    final month = find.semantics.byLabel('الشهر');
    expect(
      month,
      isSemantics(
        label: 'الشهر',
        value: 'آذار',
        increasedValue: 'نيسان',
        decreasedValue: 'شباط',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    tester.semantics.increase(month);
    await tester.pumpAndSettle();
    expect(find.text('15 نيسان 1998'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('fits a short phone, with larger text', (tester) async {
    await _open(
      tester,
      chosen: Date(1998, 3, 15),
      size: const Size(360, 640),
      text: 1.3,
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('إزالة التاريخ'));
    await tester.pumpAndSettle();
    expect(find.text('إزالة التاريخ').hitTestable(), findsOneWidget);
  });
}
