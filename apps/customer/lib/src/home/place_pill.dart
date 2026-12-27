import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../location/delivery_point.dart';
import 'place.dart';
import 'place_panel.dart';

/// «التوصيل إلى» with the place's name, over the scenery; it opens the panel
/// that changes the place (CU §7.2).
class PlacePill extends StatelessWidget {
  const PlacePill({super.key, required this.place});

  final PointChecked place;

  static const minHeight = 56.0;
  static const _most = 236.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = placeName(l10n, place);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _most),
      child: PlacePanelOrigin(
        builder: (context, open) => FoxPress(
          key: const Key('place-pill'),
          label: l10n.customerChangePlace(name),
          onPressed: open,
          child: _Pill(name: name),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.1;
    return Container(
      constraints: const BoxConstraints(minHeight: PlacePill.minHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: FoxSpace.lg,
        vertical: FoxSpace.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(FoxRadius.full),
        border: Border.all(color: colors.line, width: FoxStroke.thin),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: FoxSpace.sm,
        children: [
          const FoxMark(),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).customerDeliverTo,
                  style: FoxType.caption.copyWith(color: colors.text2),
                ),
                AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : FoxMotion.swap,
                  layoutBuilder: (now, before) => Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [...before, ?now],
                  ),
                  child: Text(
                    name,
                    key: ValueKey(name),
                    // Large text has a second line for a long name.
                    maxLines: large ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: FoxType.strong.copyWith(color: colors.text),
                  ),
                ),
              ],
            ),
          ),
          FoxIcon(
            FoxGlyph.chevronDown,
            size: FoxSize.iconSm,
            color: colors.text,
          ),
        ],
      ),
    );
  }
}
