import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox_scene.dart';
import '../home/parts.dart';
import 'browsing.dart';
import 'categories.dart';
import 'restaurant_card.dart';
import 'trade.dart';

/// «كل المطاعم», or a category's (CU §8.1): the title with how many there are,
/// the quick filters, and every restaurant once, as rows in the server's order.
class AllRestaurants extends ConsumerWidget {
  const AllRestaurants({super.key, required this.home, required this.category});

  final HomeView home;

  /// The category's id, or null for every restaurant.
  final String? category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final offers = home.offers.isNotEmpty;
    // A filter that is no longer shown filters nothing.
    final on = {
      for (final filter in ref.watch(homeFiltersProvider))
        if (filter != HomeFilter.offers || offers) filter,
    };
    final count = home.list(category, on).length;
    ref.listen(
      homeFiltersProvider,
      (_, now) => SemanticsService.sendAnnouncement(
        View.of(context),
        l10n.customerRestaurantsCount(home.list(category, now).length),
        TextDirection.rtl,
      ),
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(
              top: SectionHead.over(context),
              bottom: FoxSpace.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Title(
                  title: category == null
                      ? l10n.customerHomeAll
                      : categoryName(ref, home, category!) ??
                            l10n.customerCategory,
                  count: l10n.customerRestaurantsCount(count),
                ),
                _Filters(on: on, offers: offers),
              ],
            ),
          ),
        ),
        SliverTrade(
          value: _Asked(category, on),
          builder: (context, asked) => _List(home: home, asked: asked),
        ),
      ],
    );
  }
}

/// The name of a category: the panel's, else as its restaurants say it.
String? categoryName(WidgetRef ref, HomeView home, String id) {
  final all = ref.watch(categoriesProvider).value ?? const <Category>[];
  for (final category in all) {
    if (category.id == id) return category.name;
  }
  for (final card in home.restaurants) {
    for (final each in card.categories.nonNulls) {
      if (each.id == id) return each.name;
    }
  }
  return null;
}

/// What a list was asked for.
@immutable
class _Asked {
  const _Asked(this.category, this.filters);

  final String? category;
  final Set<HomeFilter> filters;

  @override
  bool operator ==(Object other) =>
      other is _Asked &&
      other.category == category &&
      other.filters.length == filters.length &&
      other.filters.containsAll(filters);

  @override
  int get hashCode => Object.hash(category, Object.hashAllUnordered(filters));
}

class _Title extends StatelessWidget {
  const _Title({required this.title, required this.count});

  final String title;
  final String count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final short = shortPhone(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        FoxSpace.lg,
        0,
        FoxSpace.lg,
        short ? FoxSpace.xs : FoxSpace.sm,
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: FoxSpace.md,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: (short ? FoxType.name : FoxType.heading).copyWith(
                color: colors.text,
              ),
            ),
          ),
          Padding(
            // On the title's own line.
            padding: const EdgeInsets.only(bottom: FoxSpace.xs),
            child: Text(
              count,
              key: const Key('restaurants-count'),
              style: FoxType.label.copyWith(color: colors.text2),
            ),
          ),
        ],
      ),
    );
  }
}

class _Filters extends ConsumerWidget {
  const _Filters({required this.on, required this.offers});

  final Set<HomeFilter> on;
  final bool offers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.customerFilters,
      container: true,
      explicitChildNodes: true,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
        child: Row(
          spacing: FoxSpace.sm,
          children: [
            for (final filter in HomeFilter.values)
              if (filter != HomeFilter.offers || offers)
                FoxChip(
                  key: Key('filter-${filter.name}'),
                  label: switch (filter) {
                    HomeFilter.open => l10n.customerFilterOpen,
                    HomeFilter.free => l10n.customerFreeDelivery,
                    HomeFilter.offers => l10n.customerFilterOffers,
                  },
                  chosen: on.contains(filter),
                  onPressed: () =>
                      ref.read(homeFiltersProvider.notifier).toggle(filter),
                ),
          ],
        ),
      ),
    );
  }
}

class _List extends ConsumerWidget {
  const _List({required this.home, required this.asked});

  final HomeView home;
  final _Asked asked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final category = asked.category;
    final cards = home.list(category, asked.filters);
    if (cards.isNotEmpty) return RestaurantRows(cards: cards);
    final filtered = asked.filters.isNotEmpty;
    return SliverToBoxAdapter(
      child: EmptyPart(
        key: const Key('no-results'),
        scene: FoxScene.noResults,
        title: filtered || category == null
            ? l10n.customerNoFiltered
            : l10n.customerNoCategory(
                categoryName(ref, home, category) ?? l10n.customerCategory,
              ),
        line: filtered || category == null
            ? l10n.customerNoFilteredLine
            : l10n.customerNoCategoryLine,
        action: filtered || category == null
            ? l10n.customerClearFilters
            : l10n.customerShowAllRestaurants,
        onAction: () => filtered
            ? ref.read(homeFiltersProvider.notifier).clear()
            : ref.read(chosenCategoryProvider.notifier).choose(null),
      ),
    );
  }
}

/// Restaurants one under the other, with a line between them.
class RestaurantRows extends StatelessWidget {
  const RestaurantRows({super.key, required this.cards});

  final List<RestaurantCard> cards;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return SliverList.separated(
      itemCount: cards.length,
      separatorBuilder: (context, _) => Divider(
        height: FoxStroke.thin,
        thickness: FoxStroke.thin,
        color: colors.divider,
      ),
      itemBuilder: (context, i) =>
          RestaurantRow(key: ValueKey(cards[i].id), card: cards[i]),
    );
  }
}

/// A title of the home, with a line under it and what is beside it (CU §8.1).
class SectionHead extends StatelessWidget {
  const SectionHead({super.key, required this.title, this.line, this.action});

  final String title;
  final String? line;
  final Widget? action;

  /// The space over each part of the home.
  static double over(BuildContext context) =>
      shortPhone(context) ? FoxSpace.md : _over;
  static const _over = 18.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final short = shortPhone(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        FoxSpace.lg,
        over(context),
        FoxSpace.lg,
        short ? FoxSpace.sm : FoxSpace.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: FoxSpace.md,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: (short ? FoxType.name : FoxType.heading).copyWith(
                      color: colors.text,
                    ),
                  ),
                ),
                if (line case final line?)
                  Text(
                    line,
                    style: FoxType.label.copyWith(color: colors.text2),
                  ),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
