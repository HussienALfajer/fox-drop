import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox_scene.dart';
import '../home/opening.dart';
import '../home/parts.dart';
import 'all_restaurants.dart';
import 'browsing.dart';
import 'rail.dart';
import 'restaurant_card.dart';

/// A section's title and the line under it; a custom one has the admin's title
/// alone. Null when there is no title to show.
(String, String?)? sectionWords(AppLocalizations l10n, HomeSection section) =>
    switch (section.kind) {
      HomeSectionKind.nearest => (
        l10n.customerHomeNearest,
        l10n.customerHomeNearestLine,
      ),
      HomeSectionKind.mostOrdered => (
        l10n.customerHomeMostOrdered,
        l10n.customerHomeMostOrderedLine,
      ),
      HomeSectionKind.new_ => (l10n.customerHomeNew, l10n.customerHomeNewLine),
      HomeSectionKind.offers => (
        l10n.customerHomeOffers,
        l10n.customerHomeOffersLine,
      ),
      _ => switch (section.title) {
        final title? => (title, null),
        null => null,
      },
    };

/// A section of the home (CU §8.1): its title, a line, and its restaurants as
/// cards that go sideways, with «عرض الكل» when they are more than two.
class HomeSectionView extends StatelessWidget {
  const HomeSectionView({
    super.key,
    required this.section,
    required this.title,
    required this.line,
    required this.cards,
  });

  final HomeSection section;
  final String title;
  final String? line;
  final List<RestaurantCard> cards;

  /// This many are seen without going sideways far.
  static const _few = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final height = RestaurantCardView.heightOf(context, cards);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHead(
          title: title,
          line: line,
          action: cards.length <= _few
              ? null
              : OpenFrom(
                  radius: FoxRadius.sm,
                  builder: (context, open) => FoxPress(
                    label: l10n.customerSeeAllOf(title),
                    radius: FoxRadius.sm,
                    onPressed: () => unawaited(open(_path)),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: FoxSize.touch,
                      ),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          l10n.customerSeeAll,
                          style: FoxType.label.copyWith(
                            color: colors.text,
                            decoration: TextDecoration.underline,
                            decorationColor: colors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const RailPhysics(
              step: RestaurantCardView.width + FoxSpace.md,
            ),
            padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
            itemCount: cards.length,
            separatorBuilder: (_, _) => const SizedBox(width: FoxSpace.md),
            itemBuilder: (context, i) => RestaurantCardView(
              key: ValueKey(cards[i].id),
              card: cards[i],
              height: height,
            ),
          ),
        ),
      ],
    );
  }

  String get _path => Uri(
    path: '/sections/${section.kind.name}',
    queryParameters: section.title == null ? null : {'title': section.title},
  ).toString();
}

/// «عرض الكل»: the whole of a section, as rows.
class SectionScreen extends ConsumerWidget {
  const SectionScreen({super.key, required this.kind, this.title});

  final String kind;

  /// A custom section's own.
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final home = ref.watch(homeHereProvider);
    final section = home.value?.sectionOf(kind, title);
    final words = section == null ? null : sectionWords(l10n, section);
    final cards = section == null
        ? const <RestaurantCard>[]
        : home.requireValue.cardsOf(section);
    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            PinnedHeaderSliver(child: PageTop(title: words?.$1 ?? title ?? '')),
            if (home.isLoading && !home.hasValue)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: FoxLoader(label: l10n.customerRestaurantsLoading),
                ),
              )
            else if (home.hasError && !home.hasValue)
              SliverToBoxAdapter(
                child: EmptyPart(
                  scene: FoxScene.offline,
                  title: l10n.customerRestaurantsFailed,
                  line: l10n.customerRestaurantsFailedLine,
                  action: l10n.customerRetry,
                  onAction: () => ref.invalidate(homeProvider),
                ),
              )
            else if (cards.isEmpty)
              // Gone from the panel, or from the place, since it was pressed.
              SliverToBoxAdapter(
                child: EmptyPart(
                  scene: FoxScene.noRestaurants,
                  title: l10n.customerNoRestaurantsHere,
                  action: l10n.customerShowAllRestaurants,
                  onAction: () => context.go('/'),
                ),
              )
            else
              RestaurantRows(cards: cards),
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.paddingOf(context).bottom + FoxSpace.lg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
