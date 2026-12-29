import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart.dart';
import '../cart/item_choice.dart';
import '../cart/new_cart_question.dart';
import '../home/parts.dart';
import 'ember.dart';

/// What the rows of a menu need to add from it. The rows stay as they are when
/// it changes: only what adds in them builds again.
class MenuOrders extends InheritedWidget {
  const MenuOrders({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
    required this.blocked,
    required super.child,
  });

  final String restaurantId;
  final String restaurantName;

  /// Why nothing can be ordered now, or null (CU §9.2).
  final String? blocked;

  static MenuOrders of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MenuOrders>()!;

  @override
  bool updateShouldNotify(MenuOrders old) =>
      restaurantId != old.restaurantId ||
      restaurantName != old.restaurantName ||
      blocked != old.blocked;
}

/// How many of an item the cart holds, and the line that «+» and «−» change:
/// null when it has choices or a note, or when there are several.
typedef _InCart = ({int count, CartLine? line});

/// «+» on an item of the menu (CU §9.1, U40). Without a required choice it adds
/// at once and becomes the counter; with one, or when the cart holds the item
/// with choices or a note, it opens the item's page and says how many there
/// are.
class RowCounter extends ConsumerStatefulWidget {
  const RowCounter({super.key, required this.item, required this.onOpen});

  final MenuItem item;
  final VoidCallback onOpen;

  @override
  ConsumerState<RowCounter> createState() => _RowCounterState();
}

class _RowCounterState extends ConsumerState<RowCounter> {
  _InCart _held(CartState? carts, String restaurantId) {
    final cart = carts?.cart;
    if (cart == null || cart.restaurantId != restaurantId) {
      return (count: 0, line: null);
    }
    final lines = [
      for (final line in cart.lines)
        if (line.itemId == widget.item.id) line,
    ];
    final only = lines.singleOrNull;
    return (
      count: lines.fold(0, (sum, line) => sum + line.quantity),
      line: only != null && only.optionIds.isEmpty && only.note == null
          ? only
          : null,
    );
  }

  Future<void> _add() async {
    final menu = MenuOrders.of(context);
    final l10n = AppLocalizations.of(context);
    final view = View.of(context);
    final embers = ref.read(embersProvider);
    final fail = badNoteOn(context);
    final from = _plus();
    final carts = ref.read(cartProvider).value;
    final first = _held(carts, menu.restaurantId).count == 0;
    final line = ItemChoice(widget.item).toLine();
    final CartPut put;
    try {
      put = await putInCart(
        context,
        ref,
        restaurantId: menu.restaurantId,
        restaurantName: menu.restaurantName,
        line: line,
      );
    } on Object {
      fail(l10n.customerSaveFailed);
      return;
    }
    if (put == CartPut.left) return;
    if (put == CartPut.added) embers.fly(from);
    // After it the number says itself.
    if (!first) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        l10n.customerAddedToCart(line.name),
        TextDirection.rtl,
      ),
    );
  }

  Future<void> _less(CartLine line) async {
    final l10n = AppLocalizations.of(context);
    final fail = badNoteOn(context);
    try {
      await ref.read(cartProvider.notifier).takeOne(line.key);
    } on Object {
      fail(l10n.customerSaveFailed);
    }
  }

  /// The middle of «+» on the screen, at the counter's end.
  Offset _plus() {
    final box = context.findRenderObject()! as RenderBox;
    const half = FoxSize.touch / 2;
    return box.localToGlobal(
      Offset(
        Directionality.of(context) == TextDirection.rtl
            ? half
            : box.size.width - half,
        box.size.height / 2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = widget.item.name;
    final MenuOrders(:blocked, :restaurantId) = MenuOrders.of(context);
    final (:count, :line) = ref.watch(
      cartProvider.select((carts) => _held(carts.value, restaurantId)),
    );
    final steps =
        !widget.item.optionGroups.any((group) => group.minChoices > 0) &&
        (count == 0 || line != null);
    final value = steps && blocked == null ? count : 0;
    final counter = FoxStepper.small(
      value: value,
      spoken: l10n.customerQuantity(value),
      lessLabel: value > 1
          ? l10n.customerRowLess(name)
          : l10n.customerRowRemove(name),
      moreLabel: blocked != null
          ? l10n.customerRowAddOff(name, blocked)
          : value > 0
          ? l10n.customerRowMore(name)
          : count > 0
          ? l10n.customerRowAddMore(name, count)
          : l10n.customerRowAdd(name),
      onLess: value > 0 ? () => unawaited(_less(line!)) : null,
      onMore: blocked != null || value >= maxQuantity
          ? null
          : steps
          ? () => unawaited(_add())
          : widget.onOpen,
    );
    if (steps || blocked != null || count == 0) return counter;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        counter,
        PositionedDirectional(
          top: -FoxSpace.xs,
          start: -FoxSpace.xs,
          child: IgnorePointer(child: ExcludeSemantics(child: _Count(count))),
        ),
      ],
    );
  }
}

/// How many are in the cart, on «+» when it opens the item's page.
class _Count extends StatelessWidget {
  const _Count(this.count);

  final int count;

  static const _side = 22.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      constraints: const BoxConstraints(minWidth: _side, minHeight: _side),
      padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
      decoration: BoxDecoration(
        color: colors.tintEmber,
        borderRadius: BorderRadius.circular(FoxRadius.full),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          '$count',
          style: FoxType.caption.copyWith(
            color: colors.text,
            fontWeight: FoxType.bold,
          ),
        ),
      ),
    );
  }
}
