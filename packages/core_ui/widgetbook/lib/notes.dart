import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'page.dart';

Widget notePage(BuildContext context) => const StatesPage([
  ('هادئ', FoxNote('سنرسل لك رمزاً على واتساب')),
  ('يعمل الآن', FoxNote('جارٍ التحقق…', tone: FoxNoteTone.strong)),
  ('خطأ', FoxNote('ينقص 3 أرقام.', tone: FoxNoteTone.bad)),
  (
    'خطأ طويل',
    FoxNote(
      'تعذّر التحقق من هذا التطبيق. حدّثه من المتجر وحاول مرة أخرى، أو تواصل '
      'مع الدعم.',
      tone: FoxNoteTone.bad,
    ),
  ),
]);

Widget iconPage(BuildContext context) => StatesPage([
  for (final glyph in FoxGlyph.values)
    (
      glyph.name,
      Row(
        spacing: FoxSpace.lg,
        children: [
          FoxIcon(glyph),
          FoxIcon(glyph, ember: false),
          FoxIcon(glyph, size: FoxSize.iconSm),
        ],
      ),
    ),
]);
