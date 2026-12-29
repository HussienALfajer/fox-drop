import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../food/food_art.dart';
import '../home/opening.dart';
import '../home/parts.dart';
import '../media_image.dart';
import 'browsing.dart';
import 'categories.dart';
import 'category_row.dart';
import 'heart_button.dart';

/// What a restaurant's card and row say (CU §8.2), in the app's words.
class _Facts {
  _Facts(this.l10n, this.card, DateTime now)
    : badge = restaurantBadge(l10n, RestaurantState.ofCard(card.state), now),
      closed = const {'closed', 'holiday'}.contains(card.state.state.name);

  final AppLocalizations l10n;
  final RestaurantCard card;

  /// Its state when it takes no orders now.
  final String? badge;

  /// Faded: it does not open again within the hour, as a busy one does.
  final bool closed;

  /// Its categories; «تجريبي» first, which only an admin's test account sees.
  String get categories => [
    if (card.testMode) l10n.customerTestMode,
    ?categoriesText(l10n, card.categories.nonNulls.map((each) => each.name)),
  ].join(l10n.listSeparator);

  String? get rating => card.rating?.toStringAsFixed(1);

  String get estimate =>
      estimateText(l10n, card.estimate.fromMin, card.estimate.toMin);

  bool get free => card.deliveryFee?.free ?? false;

  /// «توصيل 15 ₺», or null when it is free or not known.
  String? get fee => switch (card.deliveryFee?.fee) {
    final fee? when !free => l10n.customerDeliveryFeeShort(
      fromLeft(l10n.formatMoney(fee.amount, fee.currency)),
    ),
    _ => null,
  };

  /// All of it, for a screen reader.
  String get spoken => [
    card.nameAr,
    if (categories.isNotEmpty) categories,
    switch (rating) {
      final rating? => l10n.customerRatingSpoken(rating),
      null => l10n.customerNew,
    },
    estimate,
    if (free) l10n.customerFreeDelivery else ?fee,
    ?badge,
  ].join(l10n.listSeparator);
}

_Facts _factsOf(BuildContext context, WidgetRef ref, RestaurantCard card) =>
    _Facts(
      AppLocalizations.of(context),
      card,
      ref.watch(serverClockProvider).now(),
    );

/// What stands for a restaurant without a picture of its own: the food of its
/// first category on that category's ground, else the fox mark.
class RestaurantStand {
  factory RestaurantStand(
    WidgetRef ref,
    FoxColors colors, {
    required String id,
    required Iterable<String> categoryIds,
  }) {
    final all = ref.watch(categoriesProvider).value ?? const <Category>[];
    for (final each in categoryIds) {
      final index = all.indexWhere((category) => category.id == each);
      if (index >= 0) {
        return RestaurantStand._(
          categoryTint(colors, index),
          all[index].drawing,
        );
      }
    }
    return RestaurantStand._(categoryTint(colors, id.hashCode.abs()), null);
  }

  const RestaurantStand._(this.tint, this.drawing);

  final Color tint;
  final String? drawing;

  Widget picture(double art, double mark) => Center(
    child: FoodArt.has(drawing)
        ? SizedBox.square(
            dimension: art,
            child: FoodArt(code: drawing),
          )
        // smooth: one small mark, still.
        : Opacity(opacity: 0.5, child: FoxMark(width: mark)),
  );
}

/// [child] without its colours, and faint unless [whole]: the restaurant is
/// closed, or the item cannot be ordered.
class Faded extends StatelessWidget {
  const Faded({
    super.key,
    required this.closed,
    this.whole = false,
    required this.child,
  });

  final bool closed;
  final bool whole;
  final Widget child;

  static ColorFilter _grey(double alpha) => ColorFilter.matrix([
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, alpha, 0, //
  ]);
  static final _faint = _grey(0.5);
  static final _whole = _grey(1);

  @override
  Widget build(BuildContext context) => closed
      ? ColorFiltered(colorFilter: whole ? _whole : _faint, child: child)
      : child;
}

/// The restaurant's logo on its ground, or what stands for it.
class RestaurantLogo extends ConsumerWidget {
  const RestaurantLogo({
    super.key,
    required this.id,
    required this.categoryIds,
    required this.logoKey,
    required this.name,
    required this.side,
    required this.radius,
    required this.art,
    this.closed = false,
    this.groundStays = false,
  });

  RestaurantLogo.ofCard(
    RestaurantCard card, {
    super.key,
    required this.side,
    required this.radius,
    required this.art,
    this.closed = false,
    this.groundStays = false,
  }) : id = card.id,
       categoryIds = card.categories.nonNulls.map((each) => each.id),
       logoKey = card.logoKey,
       name = card.nameAr;

  final String id;
  final Iterable<String> categoryIds;
  final String? logoKey;
  final String name;
  final double side;
  final double radius;
  final double art;
  final bool closed;

  /// On a card the ground keeps its colour when the picture has none.
  final bool groundStays;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final stand = RestaurantStand(
      ref,
      colors,
      id: id,
      categoryIds: categoryIds,
    );
    final other = stand.picture(art, FoxSize.icon);
    final picture = switch (logoKey) {
      final logo? => MediaImage(
        imageKey: logo,
        width: side,
        height: side,
        label: name,
        missing: other,
      ),
      null => other,
    };
    return Faded(
      closed: closed && !groundStays,
      child: Container(
        width: side,
        height: side,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: stand.tint,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Faded(closed: closed && groundStays, child: picture),
      ),
    );
  }
}

/// The name with its rating, and its categories under it.
class _Who extends StatelessWidget {
  const _Who(this.facts);

  final _Facts facts;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final rated = FoxType.label.copyWith(
      color: colors.text,
      fontWeight: FoxType.bold,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: FoxSpace.sm,
          children: [
            Expanded(
              child: Text(
                facts.card.nameAr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FoxType.strong.copyWith(
                  color: facts.closed ? colors.text2 : colors.text,
                ),
              ),
            ),
            if (facts.rating case final rating?)
              Row(
                spacing: FoxSpace.xs,
                children: [
                  const FoxIcon(FoxGlyph.star, size: FoxSize.iconSm),
                  Text(rating, style: rated),
                ],
              )
            else
              Text(facts.l10n.customerNew, style: rated),
          ],
        ),
        Text(
          facts.categories,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: FoxType.caption.copyWith(color: colors.text2),
        ),
      ],
    );
  }
}

/// «القطعة الواحدة»: a restaurant in a section of the home (CU §8.1, §8.2), its
/// photo and its facts in one piece. The page of the restaurant grows out of
/// it.
class RestaurantCardView extends ConsumerWidget {
  const RestaurantCardView({
    super.key,
    required this.card,
    required this.height,
  });

  final RestaurantCard card;

  /// Its row's, from [heightOf].
  final double height;

  static const width = 268.0;
  static const _radius = 28.0;
  static const _inner = 22.0;
  static const _edge = 6.0;
  static const _logo = 52.0;
  static const _ring = 4.0;

  /// How much of the logo is over the photo.
  static const _over = 30.0;
  static const _side = 10.0;
  static const _pill = 30.0;
  static const _heart = 12.0;

  static double _cover(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.1;
    final wide = !shortPhone(context) ? 2.0 : (large ? 2.35 : 3.3);
    return ((width - 2 * _edge) / wide).ceilToDouble();
  }

  static double _pillHeight(BuildContext context) =>
      math.max(_pill, lineHeight(context, FoxType.label) + FoxSpace.xs);

  /// How high a row of [cards] is with the phone's text: every card of it is
  /// the same, and only a state's badge makes the last line higher.
  static double heightOf(BuildContext context, List<RestaurantCard> cards) {
    final fee =
        FoxSpace.xs +
        math.max(FoxSize.iconSm, lineHeight(context, FoxType.label));
    final badged = cards.any((card) => card.state.state.name != 'open');
    final last = badged ? math.max(fee, _edge + _pillHeight(context)) : fee;
    return _edge +
        _cover(context) +
        (_logo - _over) +
        _edge +
        lineHeight(context, FoxType.strong) +
        lineHeight(context, FoxType.caption) +
        last +
        FoxSpace.md;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final facts = _factsOf(context, ref, card);
    return SizedBox(
      width: width,
      height: height,
      child: OpenFrom(
        radius: _radius,
        ground: colors.surface,
        builder: (context, open) => Stack(
          children: [
            FoxPress(
              key: Key('card-${card.id}'),
              label: facts.spoken,
              radius: _radius,
              onPressed: () => unawaited(open('/restaurants/${card.id}')),
              child: Container(
                width: width,
                height: height,
                padding: const EdgeInsets.all(_edge - FoxStroke.thin),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(_radius),
                  border: Border.all(color: colors.line, width: FoxStroke.thin),
                ),
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: _cover(context),
                          child: _Cover(card: card, facts: facts),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            _side,
                            _logo - _over + _edge,
                            _side,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [_Who(facts), _Last(facts)],
                          ),
                        ),
                      ],
                    ),
                    PositionedDirectional(
                      top: _cover(context) - _over - _ring,
                      start: _side - _ring,
                      child: Container(
                        padding: const EdgeInsets.all(_ring),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          shape: BoxShape.circle,
                        ),
                        child: TravelsFrom(
                          radius: _logo / 2,
                          child: RestaurantLogo.ofCard(
                            card,
                            side: _logo,
                            radius: FoxRadius.full,
                            art: 38,
                            closed: facts.closed,
                            groundStays: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            PositionedDirectional(
              top: _heart,
              end: _heart,
              child: FoxHeart(
                key: Key('card-heart-${card.id}'),
                restaurantId: card.id,
                restaurantName: card.nameAr,
                favourite: card.favourite,
                ground: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The restaurant's photo with the estimate over it, or its food on a plate.
class _Cover extends ConsumerWidget {
  const _Cover({required this.card, required this.facts});

  final RestaurantCard card;
  final _Facts facts;

  static const _mark = 34.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final stand = RestaurantStand(
      ref,
      colors,
      id: card.id,
      categoryIds: card.categories.nonNulls.map((each) => each.id),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(RestaurantCardView._inner),
      child: LayoutBuilder(
        builder: (context, box) {
          final (width, height) = (box.maxWidth, box.maxHeight);
          final other = Stack(
            alignment: Alignment.center,
            children: [
              if (FoodArt.has(stand.drawing))
                OverflowBox(
                  maxWidth: height * 1.24,
                  maxHeight: height * 1.24,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.surface.withValues(alpha: 0.45),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              stand.picture(height * 0.7, _mark),
            ],
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              Faded(
                closed: facts.closed,
                child: ColoredBox(
                  color: stand.tint,
                  child: switch (card.coverKey) {
                    final cover? => MediaImage(
                      imageKey: cover,
                      width: width,
                      height: height,
                      label: card.nameAr,
                      missing: other,
                    ),
                    null => other,
                  },
                ),
              ),
              if (facts.badge == null)
                PositionedDirectional(
                  bottom: FoxSpace.sm,
                  end: FoxSpace.sm,
                  child: _Pill(
                    text: facts.estimate,
                    ground: colors.surface,
                    ink: colors.text,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A clock and a word: the estimate, or the state.
class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.ground, required this.ink});

  final String text;
  final Color ground;
  final Color ink;

  @override
  Widget build(BuildContext context) => Container(
    height: RestaurantCardView._pillHeight(context),
    padding: const EdgeInsets.symmetric(horizontal: FoxSpace.md),
    decoration: BoxDecoration(
      color: ground,
      borderRadius: BorderRadius.circular(FoxRadius.full),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: FoxSpace.xs,
      children: [
        FoxIcon(FoxGlyph.clock, size: FoxSize.iconSm, color: ink),
        Flexible(
          // With large text the opening time is smaller, never cut.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              style: FoxType.label.copyWith(
                color: ink,
                fontWeight: FoxType.bold,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The card's last line: the fee, or the state when it takes no orders.
class _Last extends StatelessWidget {
  const _Last(this.facts);

  final _Facts facts;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    if (facts.badge case final badge?) {
      return Padding(
        padding: const EdgeInsets.only(top: RestaurantCardView._edge),
        child: _Pill(
          text: badge,
          ground: colors.warnGround,
          ink: facts.closed ? colors.text2 : colors.warn,
        ),
      );
    }
    final fee = facts.fee;
    if (fee == null && !facts.free) return const SizedBox.shrink();
    final style = FoxType.label.copyWith(color: colors.text);
    return Padding(
      padding: const EdgeInsets.only(top: FoxSpace.xs),
      child: Row(
        spacing: FoxSpace.xs,
        children: [
          FoxIcon(FoxGlyph.scooter, size: FoxSize.iconSm, color: colors.text),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: fee,
                children: [
                  if (facts.free) ...[
                    TextSpan(text: '${facts.l10n.customerDeliveryWord} '),
                    TextSpan(
                      text: facts.l10n.customerFree,
                      style: style.copyWith(
                        color: colors.ok,
                        fontWeight: FoxType.bold,
                      ),
                    ),
                  ],
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

/// A restaurant as a row (CU §8.1 «كل المطاعم», §8.2): in the whole list, in a
/// category and in a section's own page.
class RestaurantRow extends ConsumerWidget {
  const RestaurantRow({super.key, required this.card});

  final RestaurantCard card;

  static const _dot = 3.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final facts = _factsOf(context, ref, card);
    final label = FoxType.label.copyWith(color: colors.text);
    return OpenFrom(
      radius: FoxRadius.md,
      builder: (context, open) => Padding(
        padding: const EdgeInsetsDirectional.only(
          start: FoxSpace.lg,
          end: FoxSpace.sm,
        ),
        child: Row(
          spacing: FoxSpace.xs,
          children: [
            Expanded(
              child: FoxPress(
                key: Key('restaurant-${card.id}'),
                label: facts.spoken,
                radius: FoxRadius.md,
                onPressed: () => unawaited(open('/restaurants/${card.id}')),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: FoxSpace.md),
                  child: Row(
                    spacing: FoxSpace.md,
                    children: [
                      TravelsFrom(
                        radius: FoxRadius.md,
                        child: RestaurantLogo.ofCard(
                          card,
                          side: FoxSize.tileLg,
                          radius: FoxRadius.md,
                          art: 56,
                          closed: facts.closed,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Who(facts),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: FoxSpace.sm,
                              children: [
                                Text(facts.estimate, style: label),
                                if (facts.free || facts.fee != null)
                                  Container(
                                    width: _dot,
                                    height: _dot,
                                    decoration: BoxDecoration(
                                      color: colors.text2,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (facts.free)
                                  Text(
                                    facts.l10n.customerFreeDelivery,
                                    style: label.copyWith(color: colors.ok),
                                  )
                                else if (facts.fee case final fee?)
                                  Text(fee, style: label),
                              ],
                            ),
                            if (facts.badge case final badge?)
                              _RowBadge(
                                text: badge,
                                ink: facts.closed ? colors.text2 : colors.warn,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            FoxHeart(
              key: Key('heart-${card.id}'),
              restaurantId: card.id,
              restaurantName: card.nameAr,
              favourite: card.favourite,
            ),
          ],
        ),
      ),
    );
  }
}

class _RowBadge extends StatelessWidget {
  const _RowBadge({required this.text, required this.ink});

  final String text;
  final Color ink;

  @override
  Widget build(BuildContext context) => Row(
    spacing: FoxSpace.xs,
    children: [
      FoxIcon(FoxGlyph.clock, size: FoxSize.iconSm, color: ink),
      Expanded(
        child: Text(text, style: FoxType.label.copyWith(color: ink)),
      ),
    ],
  );
}
