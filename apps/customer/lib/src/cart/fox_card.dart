import 'dart:async';

import 'package:core_ui/core_ui.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox_head.dart';
import '../home/opening.dart';
import 'cart_moves.dart';
import 'cart_tells.dart';

/// The fox's face, his sentence, and how far the cart is (CU §10.2): at the top
/// of the cart, and at its foot once that one is scrolled away. Pressed while
/// something is left to add, it leads to the menu.
class FoxCard extends StatefulWidget {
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

  @override
  State<FoxCard> createState() => _FoxCardState();
}

/// What moves is kept here: the card may become another thing as it changes,
/// one that is pressed or one that is not.
class _FoxCardState extends State<FoxCard> with SingleTickerProviderStateMixin {
  static const _gap = 10.0;
  static const _end = 14.0;
  static const _footRadius = 30.0;
  static const _footPad = 6.0;

  /// Under this width a large text leaves room for few words.
  static const _narrow = 380.0;
  static const _large = 1.2;

  late final _share = AnimationController.unbounded(
    vsync: this,
    value: widget.card.bar?.share ?? 0,
  );
  final _content = GlobalKey();

  @override
  void didUpdateWidget(FoxCard old) {
    super.didUpdateWidget(old);
    final (was, now) = (old.card.bar, widget.card.bar);
    if (now == null || now.share == was?.share) return;
    // It goes on from where it was; one that was not there begins at its place.
    if (was == null || MediaQuery.disableAnimationsOf(context)) {
      _share.value = now.share;
      return;
    }
    unawaited(
      _share.animateWith(
        SpringSimulation(
          FoxMotion.sheet,
          _share.value,
          now.share,
          _share.velocity,
          snapToEnd: true,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _share.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final FoxCard(:card, :foot) = widget;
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
    final head = FoxHead(card.face, size: FoxSize.touch);
    final chevron = card.adds
        ? Padding(
            padding: const EdgeInsetsDirectional.only(start: _gap),
            child: FoxIcon(
              FoxGlyph.chevronLeft,
              size: FoxSize.iconSm,
              color: colors.text2,
            ),
          )
        : const SizedBox.shrink();
    final row = Container(
      key: _content,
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
        children: [
          SizedBox.square(
            dimension: FoxSize.touch,
            child: Hop(
              on: card.face,
              hops: (_) => true,
              // He comes here from the bar the page was opened from.
              child: foot ? head : TravelsTo(child: head),
            ),
          ),
          const SizedBox(width: _gap),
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
                  _Bar(bar, share: _share),
                ],
              ],
            ),
          ),
          // The bar grows into its place as it leaves.
          if (MediaQuery.disableAnimationsOf(context))
            chevron
          else
            AnimatedSize(
              duration: FoxMotion.swap,
              curve: FoxMotion.out,
              alignment: AlignmentDirectional.centerStart,
              child: chevron,
            ),
        ],
      ),
    );
    if (card.adds) {
      return FoxPress(
        label: text,
        radius: foot ? _footRadius : FoxRadius.lg,
        onPressed: widget.onAdd,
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
  const _Bar(this.bar, {required this.share});

  final CartBar bar;

  /// How much of it is full now, on its way to the bar's own.
  final Animation<double> share;

  static const _mark = 26.0;
  static const _high = 6.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    Widget line(Color color, {Key? key}) => DecoratedBox(
      key: key,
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
                      AnimatedBuilder(
                        animation: share,
                        child: line(
                          colors.action,
                          key: const Key('cart-bar-fill'),
                        ),
                        builder: (context, child) => FractionallySizedBox(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: share.value.clamp(0, 1),
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
                for (final (at, mark) in bar.marks.indexed)
                  PositionedDirectional(
                    // The last one stands at the end, the other on its place.
                    start: way * mark.at - (mark.at < 1 ? _mark / 2 : 0),
                    child: Hop(
                      on: mark.reached,
                      hops: (_) => mark.reached,
                      child: Container(
                        key: Key('cart-mark-$at'),
                        width: _mark,
                        height: _mark,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: mark.reached
                              ? colors.okGround
                              : colors.surface,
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
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
