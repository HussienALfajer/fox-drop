import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../browsing/restaurant_card.dart' show Faded;
import '../cart/item_choice.dart';
import '../home/parts.dart';
import '../item/item_photo.dart';
import '../item/item_route.dart';
import '../media_image.dart';
import 'row_counter.dart';

/// An item in the menu (CU §9.3): its words, its photo at the end side, and the
/// price at the foot. What cannot be ordered now is faded, says why, and opens
/// too, for reading.
class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.restaurantId,
    required this.item,
    required this.window,
    this.near,
  });

  final String restaurantId;
  final MenuItem item;

  /// Its category's hours, when it has some.
  final MenuWindow? window;

  /// Whether it is near the screen, so its photo is asked for; always when
  /// null.
  final ValueListenable<bool>? near;

  /// The foot of the row, which leaves room for what adds the item.
  static const _foot = 40.0;
  static const _bare = FoxSize.touch;

  /// Over a finger that presses it, beside the words.
  static const _beside = FoxSpace.sm;

  /// Where the counter is: over the photo's foot, or on the price's line.
  static const _counterTop = 80.0;
  static const _counterEnd = FoxSpace.xs;
  static const _counterBottom = FoxSpace.sm;

  /// What the price leaves for it without a photo.
  static const _forCounter = FoxStepper.smallWidth + FoxSpace.xs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final money = item.fromPrice ?? item.price!;
    final amount = fromLeft(l10n.formatMoney(money.amount, money.currency));
    final price = item.fromPrice == null
        ? amount
        : l10n.customerFromPrice(amount);
    final reason = itemBlock(l10n, item, window);
    final tag = itemTag(l10n, colors, item.badge);
    final ink = item.available ? colors.text : colors.text2;
    Widget addable(VoidCallback open, Widget row) => !item.available
        ? row
        : Stack(
            children: [
              row,
              // Beside the row's own press, not in it.
              if (item.photoKey == null)
                PositionedDirectional(
                  end: _counterEnd,
                  bottom: _counterBottom,
                  child: _counter(open),
                )
              else
                PositionedDirectional(
                  end: 0,
                  top: _counterTop,
                  child: _counter(open),
                ),
            ],
          );
    return ItemFrom(
      photoKey: item.photoKey,
      radius: FoxRadius.md,
      grey: !item.available,
      builder: (context, open, photo) => addable(
        () => unawaited(open('/restaurants/$restaurantId/items/${item.id}')),
        FoxPress(
          key: Key('item-${item.id}'),
          label: [
            item.name,
            ?tag?.$1,
            ?item.description,
            price,
            ?reason,
          ].join(l10n.listSeparator),
          radius: FoxRadius.md,
          onPressed: () =>
              unawaited(open('/restaurants/$restaurantId/items/${item.id}')),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: _beside,
              vertical: FoxSpace.lg,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: FoxSpace.md,
              children: [
                Expanded(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: item.photoKey == null ? _bare : rowPhotoSide,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (tag case (final words, final ground))
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: FoxSpace.xs,
                                ),
                                child: ItemTag(words, ground: ground),
                              ),
                            Text(
                              item.name,
                              style: FoxType.strong.copyWith(color: ink),
                            ),
                            if (item.description case final description?)
                              Text(
                                description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: FoxType.label.copyWith(
                                  color: colors.text2,
                                  fontWeight: FoxType.book,
                                ),
                              ),
                          ],
                        ),
                        _Foot(
                          price: price,
                          reason: reason,
                          ink: ink,
                          end: item.available && item.photoKey == null
                              ? _forCounter
                              : 0,
                        ),
                      ],
                    ),
                  ),
                ),
                if (item.photoKey case final key?)
                  photo(
                    RowPhoto(photoKey: key, grey: !item.available, near: near),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _counter(VoidCallback open) =>
      RowCounter(key: Key('add-${item.id}'), item: item, onOpen: open);
}

/// The price, and beside it why the item cannot be ordered.
class _Foot extends StatelessWidget {
  const _Foot({
    required this.price,
    required this.reason,
    required this.ink,
    required this.end,
  });

  final String price;
  final String? reason;
  final Color ink;

  /// What it leaves at its end.
  final double end;

  static const _over = 6.0;
  static const _between = 10.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final words = Text(price, style: FoxType.strong.copyWith(color: ink));
    return Container(
      constraints: const BoxConstraints(minHeight: ItemRow._foot),
      padding: EdgeInsetsDirectional.only(top: _over, end: end),
      alignment: AlignmentDirectional.centerStart,
      child: switch (reason) {
        null => words,
        final reason => Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: _between,
          children: [
            words,
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: _over,
              children: [
                FoxIcon(
                  FoxGlyph.clock,
                  size: FoxSize.iconSm,
                  color: colors.text2,
                ),
                Flexible(
                  child: Text(
                    reason,
                    style: FoxType.label.copyWith(color: colors.text2),
                  ),
                ),
              ],
            ),
          ],
        ),
      },
    );
  }
}

/// The photo of an item at the end of its row, on the menu and in the cart.
class RowPhoto extends StatelessWidget {
  const RowPhoto({
    super.key,
    required this.photoKey,
    required this.grey,
    this.near,
  });

  final String photoKey;
  final bool grey;
  final ValueListenable<bool>? near;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    // The words beside it name it.
    final picture = MediaImage(
      imageKey: photoKey,
      width: rowPhotoSide,
      height: rowPhotoSide,
      label: '',
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(FoxRadius.md),
      child: Container(
        width: rowPhotoSide,
        height: rowPhotoSide,
        color: colors.sunken,
        child: Faded(
          closed: grey,
          child: switch (near) {
            null => picture,
            final near => ValueListenableBuilder(
              valueListenable: near,
              child: picture,
              builder: (context, near, picture) =>
                  near ? picture! : const SizedBox.expand(),
            ),
          },
        ),
      ),
    );
  }
}

/// A badge of the item and its ground, or null for none (CU §9.3). One that the
/// panel added after this version of the app is left out.
(String, Color)? itemTag(
  AppLocalizations l10n,
  FoxColors colors,
  String? badge,
) => switch (badge) {
  'new' => (l10n.customerTagNew, colors.tintSky),
  'most_ordered' => (l10n.customerTagMostOrdered, colors.tintButter),
  'spicy' => (l10n.customerTagSpicy, colors.tintEmber),
  _ => null,
};

class ItemTag extends StatelessWidget {
  const ItemTag(this.words, {super.key, required this.ground});

  final String words;
  final Color ground;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: FoxSize.tag),
    padding: const EdgeInsets.symmetric(
      horizontal: FoxSpace.sm,
      vertical: FoxStroke.thick,
    ),
    decoration: BoxDecoration(
      color: ground,
      borderRadius: BorderRadius.circular(FoxRadius.full),
    ),
    child: Text(
      words,
      style: FoxType.caption.copyWith(
        color: Theme.of(context).extension<FoxColors>()!.text,
      ),
    ),
  );
}
