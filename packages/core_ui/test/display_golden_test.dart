import 'package:alchemist/alchemist.dart';
import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';

// Every variant of the read-only components of wave 1: the pages «Basics»,
// «Badge» and «Card» of «Fox Drop · Components», in Arabic, right to left,
// light and dark. The images are compared with the Figma boards by the owner
// before they are locked.

Widget _themed(FoxColors colors, Widget child) => Theme(
  data: ThemeData(
    fontFamily: FoxTextStyles.titleMd.fontFamily,
    extensions: [colors],
  ),
  child: Directionality(
    textDirection: TextDirection.rtl,
    child: ColoredBox(color: colors.bgCanvas, child: child),
  ),
);

GoldenTestScenario _scenario(String name, Widget child) => GoldenTestScenario(
  name: name,
  child: Padding(padding: const EdgeInsets.all(FoxSpace.space8), child: child),
);

// The card's content slot, as the Figma board draws it: a dashed hint box.
class _Slot extends StatelessWidget {
  const _Slot();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(FoxRadius.radiusXs),
        border: Border.all(color: colors.borderStrong),
      ),
      child: Text(
        'ضع المحتوى هنا',
        style: FoxTextStyles.bodySm.copyWith(color: colors.textSecondary),
      ),
    );
  }
}

void _golden(String name, String file, Widget Function() build) {
  for (final (theme, colors) in [
    ('light', FoxColors.light),
    ('dark', FoxColors.dark),
  ]) {
    goldenTest(
      '$name, $theme',
      fileName: '${file}_$theme',
      builder: () => _themed(colors, build()),
    );
  }
}

const _messages = {
  FoxStatusStripTone.danger: 'تأخر الطلب 6 دقائق عن موعده',
  FoxStatusStripTone.warning: 'المطعم يغلق بعد 15 دقيقة',
  FoxStatusStripTone.success: 'وصل الكابتن إلى المطعم',
  FoxStatusStripTone.neutral: 'التوصيل متوقف مؤقتاً',
};

const _statuses = {
  FoxStatusBadgeTone.danger: 'متأخر',
  FoxStatusBadgeTone.warning: 'قيد التحضير',
  FoxStatusBadgeTone.success: 'تم التوصيل',
  FoxStatusBadgeTone.neutral: 'مغلق',
};

void main() {
  _golden(
    'Basics',
    'basics',
    () => GoldenTestGroup(
      columns: 3,
      children: [
        // The extra large thumb (the item row's photo, Blocks review,
        // 2026-12-14) joins the image with the thumb's code slice
        // (docs/backlog.md, "The thumb in code after its review").
        for (final size in FoxThumbSize.values.take(3))
          _scenario('Thumb · ${size.name}', FoxThumb(size: size)),
        for (final size in FoxAvatarSize.values)
          for (final active in [false, true])
            _scenario(
              'Avatar · ${size.name} · ${active ? 'active' : 'default'}',
              FoxAvatar(initial: 'ش', size: size, active: active),
            ),
        for (final kind in FoxDividerKind.values)
          _scenario(
            'Divider · ${kind.name}',
            SizedBox(width: 200, child: FoxDivider(kind: kind)),
          ),
      ],
    ),
  );

  _golden(
    'Badges',
    'badges',
    () => GoldenTestGroup(
      columns: 4,
      children: [
        for (final tone in FoxCountBadgeTone.values)
          for (final size in FoxCountBadgeSize.values)
            for (final count in ['3', '12'])
              _scenario(
                'Count · ${tone.name} · ${size.name} · $count',
                FoxCountBadge(count: count, tone: tone, size: size),
              ),
        for (final size in FoxStepBadgeSize.values)
          for (final state in FoxStepBadgeState.values)
            _scenario(
              'Step · ${size.name} · ${state.name}',
              FoxStepBadge(number: '1', size: size, state: state),
            ),
        for (final emphasis in FoxStatusBadgeEmphasis.values)
          for (final tone in FoxStatusBadgeTone.values)
            if (emphasis == FoxStatusBadgeEmphasis.subtle ||
                tone == FoxStatusBadgeTone.danger ||
                tone == FoxStatusBadgeTone.neutral)
              _scenario(
                'Status · ${emphasis.name} · ${tone.name}',
                FoxStatusBadge(
                  label: _statuses[tone]!,
                  tone: tone,
                  emphasis: emphasis,
                ),
              ),
        _scenario(
          'Status · no dot',
          const FoxStatusBadge(
            label: 'مغلق',
            tone: FoxStatusBadgeTone.neutral,
            dot: false,
          ),
        ),
        for (final tone in FoxTagTone.values)
          for (final icon in [FoxIcons.clock, null])
            _scenario(
              'Tag · ${tone.name}${icon == null ? '' : ' · icon'}',
              FoxTag(label: 'توصيل 25 دقيقة', tone: tone, icon: icon),
            ),
        for (final tone in FoxStatusStripTone.values)
          for (final action in [false, true])
            _scenario(
              'Strip · ${tone.name}${action ? ' · action' : ''}',
              SizedBox(
                width: 328,
                child: FoxStatusStrip(
                  message: _messages[tone]!,
                  tone: tone,
                  action: action ? 'التفاصيل' : null,
                  onAction: action ? () {} : null,
                ),
              ),
            ),
      ],
    ),
  );

  _golden(
    'Cards',
    'cards',
    () => GoldenTestGroup(
      columns: 2,
      children: [
        for (final size in FoxCardSize.values)
          for (final tone in FoxCardTone.values)
            _scenario(
              'Card · ${size.name} · ${tone.name}',
              SizedBox(
                width: 328,
                child: FoxCard(
                  title: 'عنوان التوصيل',
                  size: size,
                  tone: tone,
                  child: const _Slot(),
                ),
              ),
            ),
        for (final tone in [FoxCardTone.surface, FoxCardTone.dark])
          _scenario(
            'Card · step and action · ${tone.name}',
            SizedBox(
              width: 328,
              child: FoxCard(
                title: 'عنوان التوصيل',
                step: '1',
                action: 'تغيير',
                onAction: () {},
                tone: tone,
                child: const _Slot(),
              ),
            ),
          ),
        for (final size in FoxNumberCardSize.values)
          for (final (tone, caption, value, unit, note) in [
            (
              FoxNumberCardTone.surface,
              'طلبات اليوم',
              '128',
              'طلب',
              '+12 عن أمس',
            ),
            (
              FoxNumberCardTone.dark,
              'المبلغ المستحق',
              '1,250',
              '₺',
              'نقداً عند الاستلام',
            ),
            (
              FoxNumberCardTone.danger,
              'طلبات متأخرة',
              '3',
              'طلب',
              'أقدمها منذ 12 دقيقة',
            ),
          ])
            _scenario(
              'Number card · ${size.name} · ${tone.name}',
              SizedBox(
                width: size == FoxNumberCardSize.md ? 156 : 220,
                child: FoxNumberCard(
                  caption: caption,
                  value: value,
                  unit: unit,
                  note: note,
                  size: size,
                  tone: tone,
                ),
              ),
            ),
      ],
    ),
  );
}
