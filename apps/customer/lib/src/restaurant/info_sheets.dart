import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';

/// «أوقات العمل» (CU §9.1): the week from Saturday with today marked by the
/// city's clock, and the restaurant's description under it.
void showOpeningHours(BuildContext context, RestaurantPage page, DateTime now) {
  final l10n = AppLocalizations.of(context);
  unawaited(
    showFoxSheet<void>(
      context,
      title: l10n.customerOpeningHours,
      closeLabel: l10n.signInClose,
      fill: false,
      builder: (context) => _Hours(page: page, now: now),
    ),
  );
}

/// «نفس أسعار المحل» (CU §9.5): what it means, and the way to report a price
/// that differs.
void showSamePrices(BuildContext context, RestaurantPage page) {
  final l10n = AppLocalizations.of(context);
  final colors = Theme.of(context).extension<FoxColors>()!;
  unawaited(
    showFoxSheet<void>(
      context,
      title: l10n.customerSamePrices,
      closeLabel: l10n.signInClose,
      fill: false,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: FoxSpace.md,
        children: [
          Text(
            l10n.customerSamePricesExplained,
            style: FoxType.body.copyWith(color: colors.text2),
          ),
          FoxButton(
            key: const Key('report-price'),
            kind: FoxButtonKind.outline,
            glyph: FoxGlyph.edit,
            label: l10n.customerReportPrice,
            onPressed: () {
              Navigator.of(sheet).pop();
              unawaited(
                context.push<void>('/restaurants/${page.id}/price-report'),
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _Hours extends StatelessWidget {
  const _Hours({required this.page, required this.now});

  final RestaurantPage page;
  final DateTime now;

  /// From Saturday; Sunday is 0, as the API counts them.
  static const _week = [6, 0, 1, 2, 3, 4, 5];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final today = l10n.weekdayOf(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final day in _week)
          _Day(
            key: l10n.weekdayName(day) == today ? const Key('today') : null,
            weekday: day,
            today: l10n.weekdayName(day) == today,
            periods: [
              for (final period in page.schedule)
                if (period.weekday == day)
                  (opens: period.opensAt, closes: period.closesAt),
            ]..sort((a, b) => a.opens.compareTo(b.opens)),
          ),
        if (page.description case final description?)
          Padding(
            padding: const EdgeInsets.only(top: FoxSpace.md),
            child: Text(
              description,
              style: FoxType.body.copyWith(color: colors.text2),
            ),
          ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    super.key,
    required this.weekday,
    required this.today,
    required this.periods,
  });

  final int weekday;
  final bool today;
  final List<({int opens, int closes})> periods;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final style = today
        ? FoxType.strong.copyWith(color: colors.info)
        : FoxType.body.copyWith(color: colors.text);
    return MergeSemantics(
      child: Container(
        key: Key('day-$weekday'),
        padding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.md,
          vertical: FoxSpace.sm,
        ),
        decoration: today
            ? BoxDecoration(
                color: colors.infoGround,
                borderRadius: BorderRadius.circular(FoxRadius.md),
              )
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: FoxSpace.md,
          children: [
            Expanded(
              child: Wrap(
                spacing: FoxSpace.xs,
                children: [
                  Text(l10n.weekdayName(weekday), style: style),
                  if (today) Text(l10n.customerHoursToday, style: style),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: periods.isEmpty
                  ? Text(
                      l10n.customerHoursClosedAllDay,
                      textAlign: TextAlign.end,
                      style: today
                          ? style
                          : style.copyWith(color: colors.text2),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final period in periods)
                          Text(
                            l10n.customerHoursRange(
                              l10n.formatMinuteOfDay(period.opens),
                              l10n.formatMinuteOfDay(period.closes),
                            ),
                            textAlign: TextAlign.end,
                            style: style,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
