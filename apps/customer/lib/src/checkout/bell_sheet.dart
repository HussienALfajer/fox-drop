import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// «اسمح بالإشعارات» at the first order (CU §4.4, §10.7 item 4), with one as it
/// will come. Closed, it is «ليس الآن».
Future<bool> askBell(BuildContext context, {required String restaurant}) async {
  final l10n = AppLocalizations.of(context);
  final allow = await showFoxSheet<bool>(
    context,
    title: l10n.customerNotificationsAsk,
    closeLabel: l10n.signInClose,
    fill: false,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Sample(restaurant: restaurant),
        const SizedBox(height: FoxSpace.lg),
        FoxButton(
          label: l10n.customerNotificationsAllow,
          onPressed: () => Navigator.of(sheet).pop(true),
        ),
        const SizedBox(height: FoxSpace.sm),
        FoxButton(
          kind: FoxButtonKind.outline,
          label: l10n.customerNotificationsNotNow,
          onPressed: () => Navigator.of(sheet).pop(false),
        ),
      ],
    ),
  );
  return allow ?? false;
}

class _Sample extends StatelessWidget {
  const _Sample({required this.restaurant});

  final String restaurant;

  static const _mark = 26.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final small = FoxType.label.copyWith(
      color: colors.text2,
      fontWeight: FoxType.book,
    );
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.lg,
          vertical: FoxSpace.md,
        ),
        decoration: BoxDecoration(
          color: colors.sunken,
          borderRadius: BorderRadius.circular(FoxRadius.md),
        ),
        child: Row(
          spacing: FoxSpace.md,
          children: [
            const FoxMark(width: _mark),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.customerSamplePush,
                    style: FoxType.strong.copyWith(color: colors.text),
                  ),
                  Text(l10n.customerSamplePushLine(restaurant), style: small),
                ],
              ),
            ),
            Text(l10n.customerSamplePushNow, style: small),
          ],
        ),
      ),
    );
  }
}
