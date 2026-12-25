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
