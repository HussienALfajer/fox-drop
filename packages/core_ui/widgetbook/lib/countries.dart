import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'page.dart';

/// Enough countries to scroll; the app passes the server's list.
const _countries = <FoxCountry>[
  (iso: 'JO', code: '962', ar: 'الأردن', en: 'Jordan'),
  (iso: 'DE', code: '49', ar: 'ألمانيا', en: 'Germany'),
  (iso: 'AE', code: '971', ar: 'الإمارات العربية المتحدة', en: 'UAE'),
  (iso: 'IT', code: '39', ar: 'إيطاليا', en: 'Italy'),
  (iso: 'BE', code: '32', ar: 'بلجيكا', en: 'Belgium'),
  (iso: 'TR', code: '90', ar: 'تركيا', en: 'Türkiye'),
  (iso: 'SA', code: '966', ar: 'السعودية', en: 'Saudi Arabia'),
  (iso: 'SY', code: '963', ar: 'سوريا', en: 'Syria'),
  (iso: 'SE', code: '46', ar: 'السويد', en: 'Sweden'),
  (iso: 'IQ', code: '964', ar: 'العراق', en: 'Iraq'),
  (iso: 'FR', code: '33', ar: 'فرنسا', en: 'France'),
  (iso: 'LB', code: '961', ar: 'لبنان', en: 'Lebanon'),
  (iso: 'EG', code: '20', ar: 'مصر', en: 'Egypt'),
  (iso: 'NL', code: '31', ar: 'هولندا', en: 'Netherlands'),
];

FoxCountryPicker _picker({
  required String selected,
  required ValueChanged<FoxCountry> onPicked,
}) => FoxCountryPicker(
  countries: _countries,
  pinned: const ['SY', 'TR'],
  last: 'DE',
  selected: selected,
  searchHint: 'ابحث باسم الدولة أو رمزها',
  pinnedTitle: 'الأكثر استعمالاً',
  allTitle: 'كل الدول',
  emptyText: 'لا دولة بهذا الاسم أو الرمز',
  onPicked: onPicked,
);

/// The sheet as it lies over a screen, open from the start.
Widget countrySheetPage(BuildContext context) {
  final colors = Theme.of(context).extension<FoxColors>()!;
  return Stack(
    children: [
      const StatesPage([('الشاشة خلف اللوحة', FoxNote('أدخل رقم هاتفك'))]),
      Positioned.fill(child: ColoredBox(color: colors.scrim)),
      Padding(
        padding: const EdgeInsets.only(top: FoxSpace.xxl * 2),
        child: FoxSheet(
          title: 'اختر الدولة',
          closeLabel: 'إغلاق',
          onClose: () {},
          child: _picker(selected: 'SY', onPicked: (_) {}),
        ),
      ),
    ],
  );
}

/// The sheet opened, moved and closed as the app does it.
Widget countryTryPage(BuildContext context) => const _Try();

class _Try extends StatefulWidget {
  const _Try();

  @override
  State<_Try> createState() => _TryState();
}

class _TryState extends State<_Try> {
  FoxCountry _picked = _countries.firstWhere((each) => each.iso == 'SY');

  Future<void> _open() async {
    final picked = await showFoxSheet<FoxCountry>(
      context,
      title: 'اختر الدولة',
      closeLabel: 'إغلاق',
      builder: (context) => _picker(
        selected: _picked.iso,
        onPicked: (country) => Navigator.of(context).pop(country),
      ),
    );
    if (picked != null) setState(() => _picked = picked);
  }

  @override
  Widget build(BuildContext context) => StatesPage([
    (
      'اضغط لفتح اللوحة',
      FoxButton(
        label: _picked.ar,
        kind: FoxButtonKind.second,
        onPressed: _open,
      ),
    ),
  ]);
}
