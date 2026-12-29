import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../browsing/restaurant_card.dart';
import '../home/opening.dart';
import '../home/parts.dart';
import '../home/place_panel.dart';
import '../media_image.dart';
import 'info_sheets.dart';
import 'top_bar.dart';

/// How high the cover stands over the page; the words cover [coverOverlap] of
/// it.
double coverHeight(BuildContext context) =>
    shortPhone(context) ? _shortCover : _cover;
const _cover = 212.0;
const _shortCover = 136.0;
const coverOverlap = FoxRadius.xl;

/// The logo's side, and how much of it is over the cover.
({double side, double over}) logoSize(BuildContext context) =>
    shortPhone(context) ? (side: 64, over: 34) : (side: 76, over: 44);

/// The page's ground around the logo.
const logoRing = 4.0;

/// The space over the words, and between their parts.
({double top, double gap}) headSpace(BuildContext context) =>
    shortPhone(context)
    ? (top: FoxSpace.md, gap: _shortGap)
    : (top: FoxSpace.lg, gap: FoxSpace.md);
const _shortGap = 10.0;

/// How high a pill of the head is, inside its 48.
const headPill = 40.0;

/// Who the restaurant is and whether it delivers now, and for how much (CU
/// §9.1, §9.2).
class RestaurantHeader extends ConsumerWidget {
  const RestaurantHeader({
    super.key,
    required this.page,
    required this.now,
    required this.scroll,
    required this.nameKey,
    required this.messageKey,
  });

  final RestaurantPage page;

  /// By the server's clock.
  final DateTime now;

  /// The page's, which the cover goes up slower than.
  final ScrollController scroll;

  /// On the name, for the bar to know when it is out of sight.
  final GlobalKey nameKey;

  /// On its first message, for the cart's bar to say it once it is out of
  /// sight.
  final GlobalKey messageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final cover = coverHeight(context);
    final logo = logoSize(context);
    final space = headSpace(context);
    final shut = const {'closed', 'holiday'}.contains(page.state.state.name);
    final messages = _Message.of(l10n, page, now);
    final categories = [
      if (page.testMode) l10n.customerTestMode,
      ?categoriesText(l10n, page.categories.nonNulls.map((each) => each.name)),
    ].join(l10n.listSeparator);
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: cover,
          child: _Cover(page: page, scroll: scroll, shut: shut),
        ),
        Padding(
          padding: EdgeInsets.only(top: cover - coverOverlap),
          child: Container(
            decoration: BoxDecoration(
              color: colors.canvas,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(FoxRadius.xl),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              FoxSpace.lg,
              space.top,
              FoxSpace.lg,
              FoxSpace.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: space.gap,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: FoxSpace.md,
                  children: [
                    // The rest of the logo is over the cover.
                    SizedBox(width: logo.side, height: logo.side - logo.over),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: EvenTitle(
                              page.nameAr,
                              key: nameKey,
                              style: _nameStyle(
                                context,
                              ).copyWith(color: colors.text),
                            ),
                          ),
                          if (categories.isNotEmpty)
                            Text(
                              categories,
                              style: FoxType.label.copyWith(
                                color: colors.text2,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                for (final (i, message) in messages.indexed)
                  if (i == 0)
                    KeyedSubtree(key: messageKey, child: message)
                  else
                    message,
                _Facts(page: page),
                ?_rules(l10n, colors),
                _Pills(page: page, now: now),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          top: cover - coverOverlap + space.top - logo.over - logoRing,
          start: FoxSpace.lg - logoRing,
          child: Container(
            key: const Key('restaurant-logo'),
            padding: const EdgeInsets.all(logoRing),
            decoration: BoxDecoration(
              color: colors.canvas,
              shape: BoxShape.circle,
            ),
            child: TravelsTo(
              under: PageBar.heightOf(context),
              child: RestaurantLogo(
                id: page.id,
                categoryIds: page.categories.nonNulls.map((each) => each.id),
                logoKey: page.logoKey,
                name: page.nameAr,
                side: logo.side,
                radius: FoxRadius.full,
                art: shortPhone(context) ? _shortArt : _art,
                closed: shut,
                groundStays: true,
              ),
            ),
          ),
        ),
      ],
    );
  }

  static const _art = 54.0;
  static const _shortArt = 46.0;

  /// A name longer than this is a size smaller.
  static const _long = 20;

  TextStyle _nameStyle(BuildContext context) =>
      switch ((shortPhone(context), page.nameAr.length > _long)) {
        (false, false) => FoxType.title,
        (true, true) => FoxType.name,
        _ => FoxType.heading,
      };

  /// The minimum, and from how much the delivery is free unless it is already;
  /// neither where it does not deliver.
  Widget? _rules(AppLocalizations l10n, FoxColors colors) {
    if (!page.deliversHere) return null;
    final minimum = page.minimumOrder;
    final free = page.deliveryFee?.free ?? false ? null : page.freeDeliveryFrom;
    if (minimum == null && free == null) return null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: FoxStroke.thick,
      children: [
        if (minimum != null)
          _Lead(
            glyph: FoxGlyph.bag,
            ink: colors.text,
            child: Text(
              l10n.customerMinimumOrder(
                _amount(l10n, minimum.amount, minimum.currency),
              ),
              style: FoxType.label.copyWith(color: colors.text),
            ),
          ),
        if (free != null)
          _Lead(
            glyph: FoxGlyph.gift,
            ink: colors.text,
            child: Text(
              l10n.customerFreeDeliveryFrom(
                _amount(l10n, free.amount, free.currency),
              ),
              style: FoxType.label.copyWith(color: colors.text),
            ),
          ),
      ],
    );
  }
}

String _amount(AppLocalizations l10n, String amount, String currency) =>
    fromLeft(l10n.formatMoney(amount, currency));

/// The cover, or the mark on the restaurant's ground.
class _Cover extends ConsumerWidget {
  const _Cover({required this.page, required this.scroll, required this.shut});

  final RestaurantPage page;
  final ScrollController scroll;
  final bool shut;

  static const _lag = 0.35;
  static const _mark = 52.0;
  static const _shortMark = 40.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final height = coverHeight(context);
    final mark = Padding(
      padding: const EdgeInsets.only(bottom: coverOverlap),
      child: Center(
        // smooth: one small mark, still.
        child: Opacity(
          opacity: 0.5,
          child: FoxMark(width: shortPhone(context) ? _shortMark : _mark),
        ),
      ),
    );
    final picture = Faded(
      closed: shut,
      child: ColoredBox(
        color: RestaurantStand(
          ref,
          colors,
          id: page.id,
          categoryIds: page.categories.nonNulls.map((each) => each.id),
        ).tint,
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: switch (page.coverKey) {
            final cover? => MediaImage(
              imageKey: cover,
              width: MediaQuery.sizeOf(context).width,
              height: height,
              label: page.nameAr,
              missing: mark,
            ),
            null => mark,
          },
        ),
      ),
    );
    return ColoredBox(
      key: const Key('restaurant-cover'),
      color: colors.sunken,
      child: AnimatedBuilder(
        animation: scroll,
        child: picture,
        builder: (context, child) => Transform.translate(
          offset: Offset(
            0,
            scroll.hasClients ? scroll.offset.clamp(0, height) * _lag : 0,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// An icon on the first line of what stands beside it.
class _Lead extends StatelessWidget {
  const _Lead({
    required this.glyph,
    required this.ink,
    this.gap = FoxSpace.sm,
    required this.child,
  });

  final FoxGlyph glyph;
  final Color ink;
  final double gap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: gap,
    children: [
      SizedBox(
        height: math.max(FoxSize.iconSm, lineHeight(context, FoxType.label)),
        child: Center(
          child: FoxIcon(glyph, size: FoxSize.iconSm, color: ink, ember: false),
        ),
      ),
      Expanded(child: child),
    ],
  );
}

/// Its state when that is more than open (CU §9.2), or that it does not deliver
/// to the place, on a ground that says how it reads.
class _Message extends StatelessWidget {
  const _Message({
    super.key,
    required this.tone,
    required this.glyph,
    required this.text,
    this.more,
    this.place = false,
  });

  final FoxStripTone tone;
  final FoxGlyph glyph;
  final String text;

  /// The restaurant's or the operations' own words.
  final String? more;

  /// Whether another place can be chosen in it.
  final bool place;

  /// Its state, and that it does not deliver here; that alone where it takes
  /// orders, since the longer time of a busy hour then says nothing.
  static List<_Message> of(
    AppLocalizations l10n,
    RestaurantPage page,
    DateTime now,
  ) => [
    if (page.deliversHere || !RestaurantState.ofPage(page).takesOrders)
      ?_ofState(l10n, page, now),
    if (!page.deliversHere)
      _Message(
        key: const Key('restaurant-not-here'),
        tone: FoxStripTone.warn,
        glyph: FoxGlyph.pin,
        text: l10n.customerNotCovered,
        place: true,
      ),
  ];

  static _Message? _ofState(
    AppLocalizations l10n,
    RestaurantPage page,
    DateTime now,
  ) {
    final state = RestaurantState.ofPage(page);
    final text = restaurantStateText(l10n, state.withoutMessage, now);
    if (text == null) return null;
    return _Message(
      tone: switch (state.state) {
        'open' => FoxStripTone.info,
        'busy' || 'paused' => FoxStripTone.warn,
        _ => FoxStripTone.calm,
      },
      glyph: state.state == 'holiday' ? FoxGlyph.calendar : FoxGlyph.clock,
      text: text,
      more: const {'paused', 'holiday'}.contains(state.state)
          ? state.message
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final (ground, ink) = switch (tone) {
      FoxStripTone.warn => (colors.warnGround, colors.warn),
      FoxStripTone.bad => (colors.badGround, colors.bad),
      FoxStripTone.info => (colors.infoGround, colors.info),
      FoxStripTone.calm => (colors.sunken, colors.text),
    };
    final style = FoxType.label.copyWith(color: ink);
    return Container(
      key: const Key('restaurant-state'),
      padding: EdgeInsets.fromLTRB(
        FoxSpace.lg,
        FoxSpace.md,
        FoxSpace.lg,
        // The button has its own space.
        place ? 0 : FoxSpace.md,
      ),
      decoration: BoxDecoration(
        color: ground,
        borderRadius: BorderRadius.circular(FoxRadius.md),
      ),
      child: _Lead(
        glyph: glyph,
        ink: ink,
        gap: FoxSpace.md,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: more == null ? style : FoxType.strong.copyWith(color: ink),
            ),
            if (more case final more?) Text(more, style: style),
            if (place)
              PlacePanelOrigin(
                builder: (context, open) =>
                    _PlaceButton(ink: ink, onPressed: open),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlaceButton extends StatelessWidget {
  const _PlaceButton({required this.ink, required this.onPressed});

  final Color ink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context).customerChangeAddress;
    return FoxPress(
      key: const Key('restaurant-place'),
      label: words,
      radius: FoxRadius.sm,
      onPressed: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: FoxSize.touch,
          minHeight: FoxSize.touch,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            words,
            style: FoxType.label.copyWith(
              color: ink,
              fontWeight: FoxType.bold,
              decoration: TextDecoration.underline,
              decorationColor: ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// The band of what decides an order: the rating, the time and the fee. No time
/// while it takes no orders; neither the time nor the fee where it does not
/// deliver, but the minimum. A fee the server does not know is left out.
class _Facts extends StatelessWidget {
  const _Facts({required this.page});

  final RestaurantPage page;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final here = page.deliversHere;
    final fee = page.deliveryFee;
    final facts = [
      switch (page.rating) {
        final rating? => _Fact(
          key: const Key('fact-rating'),
          glyph: FoxGlyph.star,
          value: rating.toStringAsFixed(1),
          label: l10n.customerRatingsCount(page.ratingCount ?? 0),
        ),
        null => _Fact(
          key: const Key('fact-rating'),
          glyph: FoxGlyph.stars,
          value: l10n.customerNew,
          label: l10n.customerRatingLabel,
        ),
      },
      if (here && RestaurantState.ofPage(page).takesOrders)
        _Fact(
          key: const Key('fact-time'),
          glyph: FoxGlyph.clock,
          slow: page.state.busyMode,
          value: estimateText(l10n, page.estimate.fromMin, page.estimate.toMin),
          label: l10n.customerDeliveryTimeLabel,
        ),
      if (here && fee != null)
        fee.free
            ? _Fact(
                key: const Key('fact-fee'),
                glyph: FoxGlyph.scooter,
                ink: colors.ok,
                value: l10n.customerFree,
                label: l10n.customerDeliveryLabel,
              )
            : _Fact(
                key: const Key('fact-fee'),
                glyph: FoxGlyph.scooter,
                value: _amount(l10n, fee.fee.amount, fee.fee.currency),
                label: l10n.customerDeliveryLabel,
              ),
      if (!here)
        if (page.minimumOrder case final minimum?)
          _Fact(
            key: const Key('fact-minimum'),
            glyph: FoxGlyph.bag,
            value: _amount(l10n, minimum.amount, minimum.currency),
            label: l10n.customerMinimumLabel,
          ),
    ];
    return Container(
      padding: EdgeInsets.symmetric(
        vertical: shortPhone(context) ? FoxSpace.sm : FoxSpace.md,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(FoxRadius.lg),
        border: Border.all(color: colors.line, width: FoxStroke.thin),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, fact) in facts.indexed) ...[
              if (i > 0)
                VerticalDivider(
                  width: FoxStroke.thin,
                  thickness: FoxStroke.thin,
                  color: colors.divider,
                ),
              Expanded(child: fact),
            ],
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    super.key,
    required this.glyph,
    required this.value,
    required this.label,
    this.ink,
    this.slow = false,
  });

  final FoxGlyph glyph;
  final String value;
  final String label;

  /// The colour of the icon and the value, when they have one of their own.
  final Color? ink;

  /// The time is longer than it usually is.
  final bool slow;

  static const _side = 6.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _side),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: FoxSpace.xs),
              child: FoxIcon(
                glyph,
                color: slow ? colors.info : ink ?? colors.text,
                ember: ink == null && !slow,
              ),
            ),
            // A long amount is smaller, never cut.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: FoxType.strong.copyWith(color: ink ?? colors.text),
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: FoxType.caption.copyWith(color: colors.text2),
            ),
          ],
        ),
      ),
    );
  }
}

/// «نفس أسعار المحل» and «أوقات العمل», each with its sheet.
class _Pills extends StatelessWidget {
  const _Pills({required this.page, required this.now});

  final RestaurantPage page;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: FoxSpace.sm,
      children: [
        _Pill(
          key: const Key('same-prices'),
          glyph: FoxGlyph.shop,
          label: l10n.customerSamePrices,
          onPressed: () => showSamePrices(context, page),
        ),
        _Pill(
          key: const Key('opening-hours'),
          glyph: FoxGlyph.clock,
          label: l10n.customerOpeningHours,
          onPressed: () => showOpeningHours(context, page, now),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
  });

  final FoxGlyph glyph;
  final String label;
  final VoidCallback onPressed;

  static const _end = 14.0;
  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return FoxPress(
      label: label,
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: (FoxSize.touch - headPill) / 2,
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: headPill),
          padding: const EdgeInsetsDirectional.only(
            start: FoxSpace.md,
            end: _end,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(FoxRadius.full),
            border: Border.all(color: colors.line, width: FoxStroke.thin),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: _gap,
            children: [
              FoxIcon(
                glyph,
                size: FoxSize.iconSm,
                color: colors.text,
                ember: false,
              ),
              Flexible(
                child: Text(
                  label,
                  style: FoxType.label.copyWith(color: colors.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
