import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox_head.dart';
import 'cart_tells.dart';

/// The fox's face, his sentence, and how far the cart is (CU §10.2): at the top
/// of the cart, and at its foot once that one is scrolled away. Pressed while
/// something is left to add, it leads to the menu.
class FoxCard extends StatelessWidget {
  const FoxCard({
    super.key,
    required this.card,
    required this.onAdd,
    this.foot = false,
  });

  final CartCard card;
  final VoidCallback onAdd;

  /// Over the button at the foot: lower, and on the ground that is there.
  final bool foot;

  static const _gap = 10.0;
  static const _end = 14.0;
  static const _footRadius = 30.0;
  static const _footPad = 6.0;

  /// Under this width a large text leaves room for few words.
  static const _narrow = 380.0;
  static const _large = 1.2;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final few =
        MediaQuery.sizeOf(context).width < _narrow &&
        MediaQuery.textScalerOf(context).scale(1) > _large;
    final goal = card.tone == CartTone.goal;
    final (ground, ink) = switch (card.tone) {
      CartTone.goal => (foot ? null : colors.surface, colors.text),
      CartTone.calm => (colors.sunken, colors.text),
      CartTone.warn => (colors.warnGround, colors.warn),
      CartTone.bad => (colors.badGround, colors.bad),
    };
    final done = goal && !card.adds;
    final style = switch ((goal, foot)) {
      (true, _) => done ? FoxType.strong : FoxType.label,
      (false, true) => FoxType.label,
      (false, false) =>
        few ? FoxType.label.copyWith(fontWeight: FoxType.bold) : FoxType.strong,
    }.copyWith(color: done ? colors.ok : ink);
    final text = foot && few ? card.short : card.text;
    final row = Container(
      padding: foot
          ? EdgeInsetsDirectional.fromSTEB(
              FoxSpace.md,
              goal ? FoxSpace.xs : _footPad,
              _end,
              goal ? FoxSpace.sm : _footPad,
            )
          : EdgeInsetsDirectional.fromSTEB(
              FoxSpace.md,
              goal ? FoxSpace.sm : _gap,
              _end,
              _gap,
            ),
      decoration: BoxDecoration(
        color: ground,
        borderRadius: BorderRadius.circular(foot ? _footRadius : FoxRadius.lg),
        border: goal && !foot
            ? Border.all(color: colors.line, width: FoxStroke.thin)
            : null,
      ),
      child: Row(
        spacing: _gap,
        children: [
          SizedBox.square(
            dimension: FoxSize.touch,
            child: FoxHead(card.face, size: FoxSize.touch),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _Sentence(text, amount: card.amount, style: style),
                if (card.line case final line? when !foot)
                  Text(
                    line,
                    style: FoxType.label.copyWith(
                      color: ink,
                      fontWeight: FoxType.book,
                    ),
                  ),
                if (card.bar case final bar?) ...[
                  const SizedBox(height: FoxSpace.xs),
                  _Bar(bar),
                ],
              ],
            ),
          ),
          if (card.adds)
            FoxIcon(
              FoxGlyph.chevronLeft,
              size: FoxSize.iconSm,
              color: colors.text2,
            ),
        ],
      ),
    );
    if (card.adds) {
      return FoxPress(
        label: text,
        radius: foot ? _footRadius : FoxRadius.lg,
        onPressed: onAdd,
        child: row,
      );
    }
    // What stops the order is said as it comes, once.
    return Semantics(container: true, liveRegion: !foot, child: row);
  }
}

/// [text] with [amount] in it bold.
class _Sentence extends StatelessWidget {
  const _Sentence(this.text, {required this.amount, required this.style});

  final String text;
  final String? amount;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final amount = this.amount;
    final at = amount == null ? -1 : text.indexOf(amount);
    if (at == -1) return Text(text, style: style);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, at)),
          TextSpan(
            text: amount,
            style: style.copyWith(fontWeight: FoxType.bold),
          ),
          TextSpan(text: text.substring(at + amount!.length)),
        ],
      ),
    );
  }
}

/// One bar for both aims: the minimum order has its own place on it, and the
/// free delivery is its end.
class _Bar extends StatelessWidget {
  const _Bar(this.bar);

  final CartBar bar;

  static const _mark = 26.0;
  static const _high = 6.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    Widget line(Color color) => DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(FoxRadius.full),
      ),
      child: const SizedBox.expand(),
    );
    // The sentence over it says as much.
    return ExcludeSemantics(
      child: SizedBox(
        key: const Key('cart-bar'),
        height: _mark,
        child: LayoutBuilder(
          builder: (context, box) {
            final way = box.maxWidth - _mark;
            return Stack(
              children: [
                PositionedDirectional(
                  top: (_mark - _high) / 2,
                  start: 0,
                  width: way,
                  height: _high,
                  child: Stack(
                    children: [
                      line(colors.divider),
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: bar.share.clamp(0, 1),
                        child: line(colors.action),
                      ),
                    ],
                  ),
                ),
                for (final mark in bar.marks)
                  PositionedDirectional(
                    // The last one stands at the end, the other on its place.
                    start: way * mark.at - (mark.at < 1 ? _mark / 2 : 0),
                    child: Container(
                      width: _mark,
                      height: _mark,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: mark.reached ? colors.okGround : colors.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: mark.reached ? colors.ok : colors.outline,
                          width: mark.reached
                              ? FoxStroke.thick
                              : FoxStroke.thin,
                        ),
                      ),
                      child: FoxIcon(
                        mark.reached ? FoxGlyph.check : mark.glyph,
                        size: FoxSize.iconSm,
                        color: mark.reached ? colors.ok : colors.text,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
