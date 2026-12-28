import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart.dart';
import '../cart/cart_button.dart';
import '../home/parts.dart';
import '../home/spring.dart';

/// The cart over the foot of a restaurant's page (CU §9.1), whosever it is; it
/// comes up with the first thing in it.
class CartDock extends ConsumerWidget {
  const CartDock({super.key});

  static const _shortUnder = 10.0;

  /// How far under its place it begins.
  static const _from = 90.0;
  static const _whole = 1.0;
  static final _there = Tween<double>(begin: 0, end: _whole);
  static final _curve = SpringCurve(FoxMotion.soft);

  static double _under(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom +
      (shortPhone(context) ? _shortUnder : FoxSpace.lg);

  /// What it takes of the page's foot, with the space over it.
  static double heightOf(BuildContext context) =>
      FoxSize.main + _under(context) + FoxSpace.lg;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider).value?.cart;
    if (cart == null) return const SizedBox.shrink();
    final under = _under(context);
    // As over the tabs' bar: there is no room for more.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: SizedBox(
        height: FoxSize.main + under,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            FootFade(color: Theme.of(context).extension<FoxColors>()!.canvas),
            // The page is hidden there: a finger that misses the cart must not
            // press what it cannot see.
            const Positioned.fill(
              child: MetaData(behavior: HitTestBehavior.opaque),
            ),
            Positioned(
              left: FoxSpace.lg,
              right: FoxSpace.lg,
              bottom: under,
              height: FoxSize.main,
              child: TweenAnimationBuilder<double>(
                tween: _there,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : _curve.time,
                curve: _curve,
                builder: (context, up, child) => Transform.translate(
                  offset: Offset(0, (1 - up) * _from),
                  child: child,
                ),
                child: CartButton(
                  cart: cart,
                  word: AlignmentDirectional.centerStart,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
