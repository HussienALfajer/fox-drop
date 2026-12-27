import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../browsing/all_restaurants.dart';
import '../browsing/browsing.dart';
import '../browsing/rail.dart';
import '../browsing/restaurant_card.dart';
import '../cart/cart.dart';
import '../orders/my_orders.dart';
import '../orders/order_again.dart' hide RestaurantCard;
import 'opening.dart';
import 'parts.dart';

/// When an order was placed, in days of the city's calendar; a date after a
/// month.
String agoText(AppLocalizations l10n, DateTime placedAt, DateTime now) {
  DateTime day(DateTime moment) {
    final city = moment.toUtc().add(cityUtcOffset);
    return DateTime.utc(city.year, city.month, city.day);
  }

  final days = day(now).difference(day(placedAt)).inDays;
  if (days > 30) return l10n.formatDate(placedAt);
  return l10n.customerDaysAgo(days < 0 ? 0 : days);
}

/// «اطلب مرة أخرى» on the home (CU §8.1, §12.3): the customer's past orders
/// from the restaurants that are on it, one for each. A press puts the order in
/// the cart and stays here; what could not be added is said under the cards.
class AgainRail extends ConsumerWidget {
  const AgainRail({super.key, required this.home, required this.orders});

  final HomeView home;

  /// From [againHere], not empty.
  final List<OrderSummary> orders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cards = {for (final card in home.restaurants) card.id: card};
    final width = _AgainCard.widthOf(context);
    ref.listen(homeAgainProvider, (was, now) {
      final said = switch (now.note) {
        // A failure says itself, as every bad note.
        final AgainSkipped note when note != was?.note => _noteText(l10n, note),
        null when now.inCart != null && now.inCart != was?.inCart =>
          l10n.customerOrderAgainAdded,
        _ => null,
      };
      if (said == null) return;
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          said,
          TextDirection.rtl,
        ),
      );
    });
    final note = ref.watch(homeAgainProvider.select((state) => state.note));
    return Column(
      key: const Key('home-again'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHead(title: l10n.customerOrderAgain),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: RailPhysics(step: width + FoxSpace.md),
          padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
          child: Row(
            spacing: FoxSpace.md,
            children: [
              for (final order in orders)
                _AgainCard(
                  key: ValueKey(order.id),
                  order: order,
                  card: cards[order.restaurant.id]!,
                ),
            ],
          ),
        ),
        _InView(
          shows: note,
          child: AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : FoxMotion.swap,
            curve: FoxMotion.out,
            alignment: Alignment.topCenter,
            child: note == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      FoxSpace.lg,
                      FoxSpace.sm,
                      FoxSpace.lg,
                      0,
                    ),
                    child: _Note(note: note, text: _noteText(l10n, note)),
                  ),
          ),
        ),
      ],
    );
  }
}

/// Brings [child] over the bar and the cart when it has something new to say:
/// what a press did must not come out under them.
class _InView extends StatefulWidget {
  const _InView({required this.shows, required this.child});

  /// Null for nothing.
  final Object? shows;
  final Widget child;

  @override
  State<_InView> createState() => _InViewState();
}

class _InViewState extends State<_InView> {
  Object? _shown;

  @override
  Widget build(BuildContext context) {
    if (widget.shows != _shown) {
      _shown = widget.shows;
      if (_shown != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _bring());
      }
    }
    return widget.child;
  }

  void _bring() {
    if (!mounted) return;
    final box = context.findRenderObject();
    final page = Scrollable.maybeOf(context);
    final view = page?.context.findRenderObject();
    if (box is! RenderBox || view is! RenderBox) return;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : FoxMotion.swap;
    // Its size once it is all there.
    final height = box.getMaxIntrinsicHeight(box.size.width);
    final top = box.localToGlobal(Offset.zero, ancestor: view).dy;
    final free = view.size.height - MediaQuery.paddingOf(context).bottom;
    final hidden = top + height + FoxSpace.xl - free;
    if (hidden <= 0) return;
    final position = page!.position;
    final to = position.pixels + hidden;
    if (duration == Duration.zero) return position.jumpTo(to);
    unawaited(position.animateTo(to, duration: duration, curve: FoxMotion.out));
  }
}

String _noteText(AppLocalizations l10n, AgainNote note) => switch (note) {
  AgainSkipped(:final items) => l10n.customerNotAdded(
    items.join(l10n.listSeparator),
  ),
  AgainNothing() => l10n.customerOrderAgainNothing,
  AgainGone() => l10n.customerRestaurantUnavailable,
  AgainFailed() => l10n.customerOrderAgainFailed,
};

class _Note extends StatelessWidget {
  const _Note({required this.note, required this.text});

  final AgainNote note;
  final String text;

  @override
  Widget build(BuildContext context) {
    if (note is! AgainSkipped) return BadNote(text);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: FoxSpace.lg,
        vertical: FoxSpace.md,
      ),
      decoration: BoxDecoration(
        color: colors.warnGround,
        borderRadius: BorderRadius.circular(FoxRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: FoxSpace.sm,
        children: [
          FoxIcon(FoxGlyph.alert, size: FoxSize.iconSm, color: colors.warn),
          Expanded(
            child: Text(
              text,
              style: FoxType.label.copyWith(color: colors.warn),
            ),
          ),
        ],
      ),
    );
  }
}

/// A past order: its restaurant, its first items, its total and when, and the
/// button that puts it in the cart.
class _AgainCard extends ConsumerWidget {
  const _AgainCard({super.key, required this.order, required this.card});

  final OrderSummary order;
  final RestaurantCard card;

  static const _width = 252.0;
  static const _largeWidth = 288.0;
  static const _logo = 48.0;
  static const _button = 132.0;

  /// The most of the card that the button takes from the amount.
  static const _most = 0.6;

  /// This many items are named.
  static const _named = 2;

  static double widthOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > 1.1 ? _largeWidth : _width;

  String _items(AppLocalizations l10n) {
    final names = {for (final line in order.lines) line.name};
    final first = names.take(_named).join(l10n.listSeparator);
    return names.length <= _named
        ? first
        : l10n.customerItemsMore(first, names.length - _named);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final total = order.total;
    return Container(
      width: widthOf(context),
      padding: const EdgeInsets.all(FoxSpace.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(FoxRadius.lg),
        border: Border.all(color: colors.line, width: FoxStroke.thin),
      ),
      child: Column(
        spacing: FoxSpace.sm,
        children: [
          MergeSemantics(
            child: Row(
              spacing: FoxSpace.md,
              children: [
                ExcludeSemantics(
                  child: RestaurantLogo(
                    card: card,
                    side: _logo,
                    radius: FoxRadius.md,
                    art: 37,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.restaurant.nameAr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FoxType.strong.copyWith(color: colors.text),
                      ),
                      Text(
                        _items(l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FoxType.caption.copyWith(color: colors.text2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Row(
            spacing: FoxSpace.sm,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (total != null)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          fromLeft(
                            l10n.formatMoney(total.amount, total.currency),
                          ),
                          maxLines: 1,
                          style: FoxType.strong.copyWith(color: colors.text),
                        ),
                      ),
                    Text(
                      agoText(
                        l10n,
                        order.placedAt,
                        ref.watch(serverClockProvider).now(),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FoxType.caption.copyWith(color: colors.text2),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: _button,
                  maxWidth: widthOf(context) * _most,
                ),
                child: IntrinsicWidth(child: _Again(order: order)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// «أعد الطلب», and once the order is in the cart «في السلة», which opens it.
class _Again extends ConsumerWidget {
  const _Again({required this.order});

  final OrderSummary order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final state = ref.watch(homeAgainProvider);
    final inCart = state.inCart == order.id && state.busy != order.id;
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : FoxMotion.swap,
      child: inCart
          ? OpenFrom(
              key: const ValueKey('in-cart'),
              radius: FoxRadius.full,
              ground: colors.surface,
              builder: (context, open) => FoxButton(
                key: Key('in-cart-${order.id}'),
                kind: FoxButtonKind.outline,
                low: true,
                glyph: FoxGlyph.check,
                label: l10n.customerInCart,
                onPressed: () => unawaited(open('/cart')),
              ),
            )
          : FoxButton(
              key: Key('again-${order.id}'),
              low: true,
              label: l10n.customerOrderAgainAction,
              spoken: l10n.customerOrderAgainFrom(order.restaurant.nameAr),
              busyLabel: state.busy == order.id
                  ? l10n.customerOrderingAgain
                  : null,
              onPressed: () => unawaited(
                ref
                    .read(homeAgainProvider.notifier)
                    .run(
                      order.id,
                      mayReplace: (cart) => _mayReplace(context, cart),
                    ),
              ),
            ),
    );
  }

  /// CU §10.1's question, before a cart that holds something is emptied.
  Future<bool> _mayReplace(BuildContext context, Cart cart) async {
    if (!context.mounted) return false;
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return await showFoxSheet<bool>(
          context,
          title: l10n.customerCartHolds(cart.lines.length, cart.restaurantName),
          closeLabel: l10n.signInClose,
          fill: false,
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: FoxSpace.md,
            children: [
              Text(
                cart.restaurantId == order.restaurant.id
                    ? l10n.customerCartReplaceSame
                    : l10n.customerCartStartNew(order.restaurant.nameAr),
                style: FoxType.body.copyWith(color: colors.text),
              ),
              FoxButton(
                key: const Key('replace-cart'),
                label: l10n.customerNewCart,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              FoxButton(
                key: const Key('keep-cart'),
                kind: FoxButtonKind.outline,
                label: l10n.customerCancel,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ) ??
        false;
  }
}
