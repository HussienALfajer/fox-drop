import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'page.dart';

Widget mainButtonPage(BuildContext context) => StatesPage([
  ('عادي', FoxButton(label: 'إرسال الرمز', onPressed: () {})),
  ('معطّل', const FoxButton(label: 'إرسال الرمز', onPressed: null)),
  (
    'مشغول',
    FoxButton(
      label: 'إرسال الرمز',
      busyLabel: 'جارٍ الإرسال',
      onPressed: () {},
    ),
  ),
  (
    'نص طويل',
    FoxButton(
      label: 'إرسال الرمز إلى واتساب على الرقم الذي كتبته في الخطوة السابقة',
      onPressed: () {},
    ),
  ),
  (
    'منخفض، داخل بطاقة',
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: FoxButton(
        wide: false,
        low: true,
        label: 'أعد الطلب',
        onPressed: () {},
      ),
    ),
  ),
]);

Widget secondButtonPage(BuildContext context) => StatesPage([
  (
    'عادي',
    FoxButton(
      kind: FoxButtonKind.second,
      label: 'لصق الرمز 482913',
      onPressed: () {},
    ),
  ),
  (
    'بأيقونة، وبعرض نصه',
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: FoxButton(
        kind: FoxButtonKind.second,
        wide: false,
        glyph: FoxGlyph.refresh,
        label: 'إعادة الإرسال',
        onPressed: () {},
      ),
    ),
  ),
  (
    'معطّل',
    const Align(
      alignment: AlignmentDirectional.centerStart,
      child: FoxButton(
        kind: FoxButtonKind.second,
        wide: false,
        label: 'إعادة الإرسال بعد 33 ث',
        onPressed: null,
      ),
    ),
  ),
  (
    'مشغول',
    FoxButton(
      kind: FoxButtonKind.second,
      label: 'إعادة الإرسال',
      busyLabel: 'جارٍ الإرسال',
      onPressed: () {},
    ),
  ),
]);

Widget outlineButtonPage(BuildContext context) => StatesPage([
  (
    'عادي',
    FoxButton(
      kind: FoxButtonKind.outline,
      glyph: FoxGlyph.pin,
      label: 'اختر على الخريطة',
      onPressed: () {},
    ),
  ),
  (
    'معطّل',
    const FoxButton(
      kind: FoxButtonKind.outline,
      label: 'اختر على الخريطة',
      onPressed: null,
    ),
  ),
  (
    'مشغول',
    FoxButton(
      kind: FoxButtonKind.outline,
      label: 'صوّت لمنطقتك',
      busyLabel: 'جارٍ إرسال صوتك',
      onPressed: () {},
    ),
  ),
]);

Widget quietButtonPage(BuildContext context) => StatesPage([
  (
    'عادي',
    FoxButton(
      kind: FoxButtonKind.quiet,
      label: 'تعديل الرقم',
      onPressed: () {},
    ),
  ),
  (
    'معطّل',
    const FoxButton(
      kind: FoxButtonKind.quiet,
      label: 'تعديل الرقم',
      onPressed: null,
    ),
  ),
  (
    'مشغول',
    FoxButton(
      kind: FoxButtonKind.quiet,
      label: 'تعديل الرقم',
      busyLabel: 'جارٍ التعديل',
      onPressed: () {},
    ),
  ),
]);

Widget roundButtonPage(BuildContext context) => StatesPage([
  (
    'عادي',
    Align(
      alignment: AlignmentDirectional.centerStart,
      child: FoxRoundButton(
        glyph: FoxGlyph.close,
        label: 'إغلاق',
        onPressed: () {},
      ),
    ),
  ),
  (
    'معطّل',
    const Align(
      alignment: AlignmentDirectional.centerStart,
      child: FoxRoundButton(
        glyph: FoxGlyph.close,
        label: 'إغلاق',
        onPressed: null,
      ),
    ),
  ),
]);

/// The loader in its three places: under the text of a button, over the first
/// block of a page, and above a list that is pulled.
Widget loaderPage(BuildContext context) => const _LoaderPage();

class _LoaderPage extends StatefulWidget {
  const _LoaderPage();

  @override
  State<_LoaderPage> createState() => _LoaderPageState();
}

class _LoaderPageState extends State<_LoaderPage> {
  double _pulled = 0.4;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return StatesPage([
      (
        'في زر',
        FoxButton(
          label: 'إرسال الرمز',
          busyLabel: 'جارٍ الإرسال',
          onPressed: () {},
        ),
      ),
      (
        'فوق أول مستطيل من صفحة تُحمَّل',
        Container(
          height: 122,
          decoration: BoxDecoration(
            color: colors.sunken,
            borderRadius: BorderRadius.circular(FoxRadius.lg),
          ),
          child: const Center(
            child: FoxLoader(label: 'جارٍ التحميل', width: 38),
          ),
        ),
      ),
      (
        'فوق قائمة تُسحب: يمتلئ مع السحب، ثم يكمل وحده',
        Row(
          spacing: FoxSpace.lg,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                boxShadow: [colors.float],
              ),
              child: Center(
                child: FoxLoader(
                  label: 'جارٍ التحديث',
                  pulled: _pulled < 1 ? _pulled : null,
                ),
              ),
            ),
            Expanded(
              child: Slider(
                value: _pulled,
                onChanged: (pulled) => setState(() => _pulled = pulled),
              ),
            ),
          ],
        ),
      ),
    ]);
  }
}
