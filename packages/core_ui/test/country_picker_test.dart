import 'package:core_ui/core_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _syria = (iso: 'SY', code: '963', ar: 'سوريا', en: 'Syria');
const _turkey = (iso: 'TR', code: '90', ar: 'تركيا', en: 'Türkiye');
const _germany = (iso: 'DE', code: '49', ar: 'ألمانيا', en: 'Germany');
const _emirates = (
  iso: 'AE',
  code: '971',
  ar: 'الإمارات العربية المتحدة',
  en: 'United Arab Emirates',
);
const _jordan = (iso: 'JO', code: '962', ar: 'الأردن', en: 'Jordan');
const _all = [_jordan, _germany, _emirates, _turkey, _syria];

FoxCountryPicker _picker({
  FoxCountry? last,
  String selected = 'SY',
  ValueChanged<FoxCountry>? onPicked,
}) => FoxCountryPicker(
  countries: _all,
  pinned: const ['SY', 'TR'],
  last: last?.iso,
  selected: selected,
  searchHint: 'ابحث باسم الدولة أو رمزها',
  pinnedTitle: 'الأكثر استعمالاً',
  allTitle: 'كل الدول',
  emptyText: 'لا دولة بهذا الاسم أو الرمز',
  onPicked: onPicked ?? (_) {},
);

/// The countries on screen, from the top.
List<String> _shown(WidgetTester tester) {
  final rows = [
    for (final country in _all)
      if (find.text(country.ar).evaluate().isNotEmpty)
        (tester.getTopLeft(find.text(country.ar)).dy, country.iso),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, iso) in rows) iso];
}

void main() {
  foxGolden(
    'country_picker',
    () => [SizedBox(height: 560, child: _picker(last: _germany))],
  );

  Future<void> show(WidgetTester tester, FoxCountryPicker picker) =>
      tester.pumpWidget(stage(SizedBox(height: 560, child: picker)));

  testWidgets('the pinned come first, then the last used, then the rest', (
    tester,
  ) async {
    await show(tester, _picker(last: _germany));
    expect(_shown(tester), ['SY', 'TR', 'DE', 'JO', 'AE']);
    expect(find.text('الأكثر استعمالاً'), findsOneWidget);
    expect(find.text('كل الدول'), findsOneWidget);

    // A pinned country used last is not shown twice.
    await show(tester, _picker(last: _turkey));
    expect(_shown(tester), ['SY', 'TR', 'JO', 'DE', 'AE']);
  });

  testWidgets('it finds by the Arabic name, the English one and the code', (
    tester,
  ) async {
    await show(tester, _picker());
    for (final (query, found) in [
      ('المانيا', ['DE']), // without the hamza
      ('الامارات', ['AE']),
      ('jord', ['JO']),
      ('turk', ['TR']),
      ('96', ['SY', 'JO']),
      ('+49', ['DE']),
      ('0090', ['TR']),
      ('٩٦٣', ['SY']),
      ('  سوريا ', ['SY']),
      ('', ['SY', 'TR', 'JO', 'DE', 'AE']),
    ]) {
      await tester.enterText(find.byType(EditableText), query);
      await tester.pump();
      expect(_shown(tester), found, reason: '«$query»');
    }
  });

  testWidgets('it says when nothing matches', (tester) async {
    await show(tester, _picker());
    await tester.enterText(find.byType(EditableText), 'قققق');
    await tester.pump();
    expect(_shown(tester), isEmpty);
    expect(find.text('لا دولة بهذا الاسم أو الرمز'), findsOneWidget);
    expect(find.text('كل الدول'), findsNothing);
  });

  testWidgets('a tap picks; the picked one is marked by more than a colour', (
    tester,
  ) async {
    FoxCountry? picked;
    await show(tester, _picker(onPicked: (country) => picked = country));
    expect(find.byType(FoxIcon), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('سوريا'))),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    await tester.tap(find.text('ألمانيا'));
    expect(picked, _germany);
  });

  testWidgets('each row is at least 48 high, and 130% fits', (tester) async {
    await tester.pumpWidget(
      stage(SizedBox(height: 560, child: _picker()), textScale: 1.3),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.bySemanticsLabel(RegExp('سوريا'))).height,
      greaterThanOrEqualTo(48),
    );
  });
}
