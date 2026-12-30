import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../home/opening.dart';
import '../home/rolling_digits.dart';
import '../router.dart';
import 'cart.dart';

/// How many things the cart holds, and what they cost.
({int count, String value, String currency}) cartSum(Cart cart) => (
  count: cart.lines.fold(0, (sum, line) => sum + line.quantity),
  value: cart.lines
      .fold(BigInt.zero, (sum, line) => sum + BigInt.parse(line.lineTotal))
      .toString(),
  currency: cart.lines.first.currency,
);

/// The page's ground behind what floats at its foot, which the page fades into;
/// in a [Stack] as high as what floats.
class FootFade extends StatelessWidget {
  const FootFade({super.key, required this.color, this.strength = 1});

  final Color color;
  final double strength;

  static const _over = 26.0;

  /// As far down as the tabs' bar's own fade is not whole yet.
  static const _below = 28.0;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    top: -_over,
    bottom: -_below,
    child: IgnorePointer(
      // smooth: one gradient at the foot of the page.
      child: Opacity(
        opacity: strength,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              stops: const [0.82, 1],
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The cart, one press away: how many things are in it and their value. Beside
/// a running order it is narrow.
class CartButton extends StatelessWidget {
  const CartButton({
    super.key,
    required this.cart,
    this.tight = false,
    this.strength = 1,
    this.word = AlignmentDirectional.center,
    this.restaurant,
    this.floats = true,
    this.answer = const AlwaysStoppedAnimation(1),
    this.numberKey,
    this.open,
  });

  final Cart cart;
  final bool tight;

  /// Whose cart it is, where that is another restaurant's page: it is said in
  /// place of «السلة».
  final String? restaurant;

  /// Whether it is over the page by itself, not on a card that is.
  final bool floats;

  /// How large its number is drawn, as it answers what was added.
  final Animation<double> answer;

  /// On the number, for what flies into it.
  final GlobalKey? numberKey;

  /// Opens the cart's page out of the whole card it is on; null to open it out
  /// of the button itself.
  final Future<void> Function(String path)? open;

  /// How much of its first part is seen.
  final double strength;

  /// Where «السلة» stands between the number and the value.
  final AlignmentGeometry word;

  static const _side = FoxSpace.xl;
  static const _tightEnd = 14.0;
  static const _tightGap = 6.0;
  static const _circle = 32.0;
  static const _badge = 22.0;

  /// What a long amount leaves for the number of things and «السلة».
  static const _forWords = 112.0;

  /// The largest text of which two lines fit its height.
  static const _twoLines = 1.07;

  /// The most of the line that it takes from the order.
  static const _most = 0.55;

  static TextStyle _style(FoxColors colors) =>
      FoxType.name.copyWith(color: colors.onAction);

  static String _value(AppLocalizations l10n, Cart cart) {
    final sum = cartSum(cart);
    return l10n.formatMoney(sum.value, sum.currency);
  }

  static double tightWidth(BuildContext context, Cart cart, double line) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final value = RollingDigits.widthOf(
      context,
      _value(AppLocalizations.of(context), cart),
      _style(colors),
    );
    return math.min(
      _side + FoxSize.icon + _tightGap + value + _tightEnd,
      line * _most,
    );
  }

  @override
  Widget build(BuildContext context) => switch (open) {
    final open? => _button(context, open),
    null => OpenFrom(
      radius: FoxRadius.full,
      ground: Theme.of(context).extension<FoxColors>()!.action,
      filled: true,
      wide: !tight,
      builder: _button,
    ),
  };

  Widget _button(
    BuildContext context,
    Future<void> Function(String path) open,
  ) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final count = cartSum(cart).count;
    final value = _value(l10n, cart);
    final style = _style(colors);
    return FoxPress(
      key: const Key('open-cart'),
      label: switch (restaurant) {
        null => l10n.customerCartSpoken(count, value),
        final name => l10n.customerCartOfSpoken(name, count, value),
      },
      onPressed: () {
        if (!uncoverCart(GoRouter.of(context))) unawaited(open('/cart'));
      },
      child: Container(
        padding: EdgeInsetsDirectional.only(
          start: _side,
          end: tight ? _tightEnd : _side,
        ),
        decoration: BoxDecoration(
          color: colors.action,
          borderRadius: BorderRadius.circular(FoxRadius.full),
          boxShadow: [if (floats) colors.float],
        ),
        child: LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              // smooth: a number, or one icon.
              Opacity(
                opacity: strength,
                child: tight ? _bag(colors, count) : _number(colors, count),
              ),
              Expanded(
                child: tight
                    ? const SizedBox.shrink()
                    // smooth: one word.
                    : Opacity(
                        opacity: strength,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: FoxSpace.sm,
                          ),
                          child: switch (restaurant) {
                            null => FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: word,
                              child: Text(
                                l10n.customerCart,
                                maxLines: 1,
                                style: style,
                              ),
                            ),
                            final name => Align(
                              alignment: word,
                              // Two lines of the name say more than one that
                              // is larger.
                              child: MediaQuery.withClampedTextScaling(
                                maxScaleFactor: _twoLines,
                                child: Text(
                                  l10n.customerCartOf(name),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: style,
                                ),
                              ),
                            ),
                          },
                        ),
                      ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.max(
                    0,
                    box.maxWidth -
                        (tight ? FoxSize.icon + _tightGap : _forWords),
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RollingDigits(value, style: style),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _number(FoxColors colors, int count) => KeyedOnce(
    id: numberKey,
    child: ScaleTransition(
      scale: answer,
      child: Container(
        key: const Key('cart-number'),
        constraints: const BoxConstraints(
          minWidth: _circle,
          minHeight: _circle,
        ),
        padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(FoxRadius.full),
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: RollingDigits(
            '$count',
            style: FoxType.strong.copyWith(color: colors.text),
          ),
        ),
      ),
    ),
  );

  Widget _bag(FoxColors colors, int count) => Stack(
    clipBehavior: Clip.none,
    children: [
      FoxIcon(FoxGlyph.bag, color: colors.onAction, ember: false),
      PositionedDirectional(
        top: -FoxSpace.sm,
        start: -FoxSpace.sm,
        child: Container(
          constraints: const BoxConstraints(
            minWidth: _badge,
            minHeight: _badge,
          ),
          padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(FoxRadius.full),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: RollingDigits(
              '$count',
              style: FoxType.caption.copyWith(
                color: colors.text,
                fontWeight: FoxType.bold,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
