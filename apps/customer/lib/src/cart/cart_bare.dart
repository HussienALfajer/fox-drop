import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox_scene.dart';
import '../home/parts.dart';

/// Why there is nothing to order.
enum BareCart {
  empty,

  /// Its 24 hours have passed.
  expired,

  /// Customers do not see its restaurant any more.
  gone,
}

/// The cart without lines (CU §10.1): the fox says why, with the way to the
/// restaurants.
class CartBare extends StatelessWidget {
  const CartBare({
    super.key,
    required this.why,
    required this.onBrowse,
    this.onUndo,
  });

  final BareCart why;
  final VoidCallback onBrowse;

  /// Gives back the line whose removing emptied it.
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (scene, title, line) = switch (why) {
      BareCart.empty => (
        FoxScene.emptyCart,
        l10n.customerCartEmpty,
        l10n.customerCartEmptyLine,
      ),
      BareCart.expired => (
        FoxScene.expired,
        l10n.customerCartExpired,
        l10n.customerCartExpiredLine,
      ),
      BareCart.gone => (
        FoxScene.gone,
        l10n.customerRestaurantUnavailable,
        l10n.customerCartGoneLine,
      ),
    };
    return EmptyView(
      scene: scene,
      title: title,
      line: line,
      button: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: FoxSpace.sm,
        children: [
          FoxButton(
            key: const Key('cart-browse'),
            label: l10n.customerBrowseRestaurants,
            onPressed: onBrowse,
          ),
          if (onUndo case final onUndo?)
            FoxButton(
              key: const Key('cart-undo'),
              kind: FoxButtonKind.quiet,
              glyph: FoxGlyph.refresh,
              label: l10n.customerCartUndoLast,
              onPressed: onUndo,
            ),
        ],
      ),
    );
  }
}
