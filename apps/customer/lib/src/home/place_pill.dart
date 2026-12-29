import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../location/delivery_point.dart';
import '../opening_ride/ride_spots.dart';
import 'place.dart';
import 'place_panel.dart';

/// «التوصيل إلى» with the place's name, over the scenery; it opens the panel
/// that changes the place (CU §7.2).
class PlacePill extends StatelessWidget {
  const PlacePill({super.key, required this.place, this.checking = false});

  final PointChecked place;

  /// Whether another place is being checked while this one shows.
  final bool checking;

  static const _minHeight = 56.0;
  static const _most = 236.0;

  /// Large text has a wider pill and a second line for a long name.
  static bool _large(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > 1.1;
  static const _largeMost = 246.0;

  static double _side(BuildContext context) =>
      _large(context) ? FoxSpace.md : FoxSpace.lg;
  static double _width(BuildContext context) =>
      _large(context) ? _largeMost : _most;
  static int _lines(BuildContext context) => _large(context) ? 2 : 1;

  /// How high it stands with this name and the phone's text.
  static double heightOf(BuildContext context, PointChecked place) {
    final l10n = AppLocalizations.of(context);
    final room =
        _width(context) -
        2 * (_side(context) + FoxStroke.thin) -
        FoxSize.icon -
        FoxSize.iconSm -
        2 * FoxSpace.sm;
    double text(String text, TextStyle style, int lines) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: lines,
        ellipsis: '…',
      )..layout(maxWidth: room);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    return math.max(
      _minHeight,
      2 * (FoxSpace.xs + FoxStroke.thin) +
          text(l10n.customerDeliverTo, FoxType.caption, 1) +
          text(placeName(l10n, place), FoxType.strong, _lines(context)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = placeName(l10n, place);
    return RidePill(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _width(context)),
        child: PlacePanelOrigin(
          builder: (context, open) => FoxPress(
            key: const Key('place-pill'),
            label: l10n.customerChangePlace(name),
            value: checking ? l10n.customerPlaceChecking : null,
            onPressed: open,
            child: _Pill(name: name, checking: checking),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.name, required this.checking});

  final String name;
  final bool checking;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      constraints: const BoxConstraints(minHeight: PlacePill._minHeight),
      padding: EdgeInsets.symmetric(
        horizontal: PlacePill._side(context),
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
          RideMarkPlace(
            child: checking
                ? FoxLoader(label: l10n.customerPlaceChecking)
                : const FoxMark(),
          ),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.customerDeliverTo,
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
