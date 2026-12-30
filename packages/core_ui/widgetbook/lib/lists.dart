import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'page.dart';

/// The quick filters: each is on or off by itself.
Widget chipPage(BuildContext context) => const _Chips();

class _Chips extends StatefulWidget {
  const _Chips();

  @override
  State<_Chips> createState() => _ChipsState();
}

class _ChipsState extends State<_Chips> {
  final _on = {'مفتوح الآن'};
  var _sum = '300 ₺';

  @override
  Widget build(BuildContext context) => StatesPage([
    (
      'اضغط لتجرّب',
      Wrap(
        spacing: FoxSpace.sm,
        children: [
          for (final label in ['مفتوح الآن', 'توصيل مجاني', 'عروض'])
            FoxChip(
              label: label,
              chosen: _on.contains(label),
              onPressed: () => setState(
                () => _on.contains(label) ? _on.remove(label) : _on.add(label),
              ),
            ),
        ],
      ),
    ),
    (
      'واحد منها',
      Wrap(
        spacing: FoxSpace.sm,
        children: [
          for (final label in ['المبلغ تماماً', '300 ₺', '400 ₺'])
            FoxChip(
              label: label,
              chosen: _sum == label,
              oneOf: true,
              onPressed: () => setState(() => _sum = label),
            ),
        ],
      ),
    ),
  ]);
}

/// The one message across the top of a screen, in each of its tones.
Widget stripPage(BuildContext context) => StatesPage([
  (
    'يوقف لوقت',
    const FoxStrip(
      tone: FoxStripTone.warn,
      glyph: FoxGlyph.alert,
      text: 'توقفنا مؤقتاً بسبب العاصفة. تصفّح الآن، واطلب حين نعود.',
    ),
  ),
  (
    'يوقف هذا الزبون',
    FoxStrip(
      tone: FoxStripTone.bad,
      glyph: FoxGlyph.alert,
      text: 'طلباتك متوقفة حتى تتواصل معنا.',
      actions: [
        FoxStripAction(label: 'اتصل بالدعم', onPressed: () {}),
        FoxStripAction(label: 'واتساب', onPressed: () {}),
      ],
    ),
  ),
  (
    'خبر',
    FoxStrip(
      tone: FoxStripTone.info,
      glyph: FoxGlyph.edit,
      text: 'وافق على الشروط الجديدة لتتمكن من الطلب',
      actions: [FoxStripAction(label: 'عرض', onPressed: () {})],
    ),
  ),
  (
    'ينقص الهاتف',
    FoxStrip(
      tone: FoxStripTone.calm,
      glyph: FoxGlyph.alert,
      text: 'لا يوجد اتصال. هذا آخر ما حُفظ في هاتفك.',
      actions: [FoxStripAction(label: 'إعادة المحاولة', onPressed: () {})],
    ),
  ),
  (
    'يعمل الآن',
    FoxStrip(
      tone: FoxStripTone.calm,
      glyph: FoxGlyph.alert,
      text: 'لا يوجد اتصال. هذا آخر ما حُفظ في هاتفك.',
      actions: [
        FoxStripAction(
          label: 'إعادة المحاولة',
          busyLabel: 'جارٍ التحميل…',
          onPressed: () {},
        ),
      ],
    ),
  ),
]);

/// The places of what is on its way.
Widget skeletonPage(BuildContext context) => const StatesPage([
  (
    'ينتظر',
    FoxSkeleton(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: FoxSpace.sm,
        children: [
          FoxBone(height: 124, radius: FoxRadius.lg),
          FoxBone(width: 150, height: 18),
          FoxBone(width: 110, height: 14),
        ],
      ),
    ),
  ),
]);
