import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../notifications/notifications.dart';
import 'opening.dart';
import 'parts.dart';
import 'place.dart';

/// The search and the bell (CU §8.1, §13), which stay at the top while the
/// restaurants go under them.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key, required this.held});

  /// Whether it is at the top of the screen, where its ground has no corners.
  final bool held;

  static const _button = 52.0;

  static double _side(BuildContext context) =>
      shortPhone(context) ? FoxSize.touch : _button;

  /// How high it is with the phone's text, its padding with it.
  static double heightOf(BuildContext context) {
    final short = shortPhone(context);
    const style = FoxType.body;
    final line = MediaQuery.textScalerOf(
      context,
    ).scale(style.fontSize! * style.height!);
    return (short ? FoxSpace.sm : FoxSpace.lg) +
        math.max(_side(context), line.ceilToDouble() + 2 * FoxSpace.sm) +
        FoxSpace.sm;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      height: heightOf(context),
      padding: EdgeInsets.fromLTRB(
        FoxSpace.lg,
        shortPhone(context) ? FoxSpace.sm : FoxSpace.lg,
        FoxSpace.lg,
        FoxSpace.sm,
      ),
      decoration: BoxDecoration(
        color: colors.canvas,
        borderRadius: held
            ? null
            : const BorderRadius.vertical(top: Radius.circular(FoxRadius.xl)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: FoxSpace.sm,
        children: [
          Expanded(
            child: FoxPress(
              key: const Key('home-search'),
              label: l10n.customerSearchHint,
              onPressed: () => context.go('/search'),
              child: _Search(l10n.customerSearchHint),
            ),
          ),
          if (ref.watch(signedInProvider))
            SizedBox(
              width: _side(context),
              child: _Bell(count: ref.watch(newNotificationsProvider)),
            ),
        ],
      ),
    );
  }
}

BoxDecoration _edge(FoxColors colors) => BoxDecoration(
  color: colors.surface,
  borderRadius: BorderRadius.circular(FoxRadius.full),
  border: Border.all(color: colors.outline, width: FoxStroke.thin),
);

class _Search extends StatelessWidget {
  const _Search(this.hint);

  final String hint;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
      decoration: _edge(colors),
      child: Row(
        spacing: FoxSpace.md,
        children: [
          FoxIcon(FoxGlyph.search, color: colors.text),
          Expanded(
            child: Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: FoxType.body.copyWith(color: colors.text2),
            ),
          ),
        ],
      ),
    );
  }
}

/// «الإشعارات», with how many came since the last look.
class _Bell extends StatelessWidget {
  const _Bell({required this.count});

  final int count;

  static const _least = 20.0;

  /// More than this is only «many».
  static const _most = 9;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return OpenFrom(
      radius: FoxRadius.full,
      ground: colors.surface,
      builder: (context, open) => FoxPress(
        key: const Key('home-bell'),
        label: count == 0
            ? l10n.customerNotificationsTitle
            : l10n.customerNotificationsNew(count),
        onPressed: () => unawaited(open('/notifications')),
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            Container(
              alignment: Alignment.center,
              decoration: _edge(colors),
              child: FoxIcon(FoxGlyph.bell, color: colors.text),
            ),
            if (count > 0)
              PositionedDirectional(
                top: FoxSpace.xs,
                end: FoxStroke.thick,
                child: Container(
                  key: const Key('home-bell-count'),
                  height: _least,
                  constraints: const BoxConstraints(minWidth: _least),
                  padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.pick,
                    borderRadius: BorderRadius.circular(FoxRadius.full),
                  ),
                  // A count in a circle keeps its size: the label says it.
                  child: Text(
                    count > _most ? '$_most+' : '$count',
                    textDirection: TextDirection.ltr,
                    textScaler: TextScaler.noScaling,
                    style: FoxType.caption.copyWith(
                      color: colors.onPick,
                      fontWeight: FoxType.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
