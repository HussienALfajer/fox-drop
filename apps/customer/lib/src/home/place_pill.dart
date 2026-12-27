import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../location/delivery_point.dart';
import 'parts.dart';
import 'place.dart';
import 'place_panel.dart';

/// «التوصيل إلى» with the place's name, over the scenery; it opens the panel
/// that changes the place (CU §7.2).
class PlacePill extends StatelessWidget {
  const PlacePill({super.key, required this.place, this.origin});

  final PointChecked place;

  /// Where the panel can be opened from without a press.
  final GlobalKey<PlacePanelOriginState>? origin;

  static const _minHeight = 56.0;
  static const _most = 236.0;

  /// Large text has a second line for a long name, where the phone has room.
  static int _lines(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > 1.1 && !shortPhone(context)
      ? 2
      : 1;

  /// The most it takes, with the phone's text.
  static double heightOf(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    double line(TextStyle style) =>
        (scaler.scale(style.fontSize!) * style.height!).ceilToDouble();
    return math.max(
      _minHeight,
      2 * (FoxSpace.xs + FoxStroke.thin) +
          line(FoxType.caption) +
          _lines(context) * line(FoxType.strong),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = placeName(l10n, place);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _most),
      child: PlacePanelOrigin(
        key: origin,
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
    return Container(
      constraints: const BoxConstraints(minHeight: PlacePill._minHeight),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                    maxLines: PlacePill._lines(context),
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
