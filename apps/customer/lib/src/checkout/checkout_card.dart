import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart_moves.dart';
import '../cart/cart_tells.dart';
import '../cart/fox_card.dart';
import '../fox/fox_head.dart';
import 'checkout_tells.dart';

(Color, Color) _colours(FoxColors colors, CartTone tone) => switch (tone) {
  CartTone.goal => (colors.surface, colors.text),
  CartTone.calm => (colors.sunken, colors.text),
  CartTone.warn => (colors.warnGround, colors.warn),
  CartTone.bad => (colors.badGround, colors.bad),
};

/// The fox at the top of checkout (CU §10.6): the one thing that stops the
/// order, whose way out stands on the page's button, or several, each with a
/// small button of its own.
class CheckoutCard extends StatelessWidget {
  const CheckoutCard({
    super.key,
    required this.tells,
    required this.shake,
    required this.onAct,
  });

  final CheckoutTells tells;

  /// Once the page came here for them, the lines of several shake.
  final Animation<double> shake;
  final void Function(CheckoutAct act, CheckoutReason reason) onAct;

  static const _gap = 10.0;
  static const _end = 14.0;
  static const _rowHeight = 52.0;
  static const _rowSpace = 6.0;
  static const _far = 5.0;
  static const _lineStrength = 0.22;

  /// The buttons here have whole words, such as «إكمال العنوان».
  static const _word = 0.24;

  /// [text] with each amount on one line with its sign.
  static String _whole(String text) => text.replaceAll(' ₺', '\u00a0₺');

  @override
  Widget build(BuildContext context) {
    final reasons = tells.reasons;
    final single = reasons.length == 1 ? reasons.single : null;
    if (single?.goal case final goal?) {
      return FoxCard(card: goal, onAdd: () => onAct(CheckoutAct.menu, single!));
    }
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final (ground, ink) = _colours(colors, tells.tone);
    final small = FoxType.label.copyWith(color: ink, fontWeight: FoxType.book);
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: single == null,
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(
          FoxSpace.md,
          _gap,
          _end,
          FoxSpace.sm,
        ),
        decoration: BoxDecoration(
          color: ground,
          borderRadius: BorderRadius.circular(FoxRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: _gap,
              children: [
                SizedBox.square(
                  dimension: FoxSize.touch,
                  child: Hop(
                    on: tells.text(l10n),
                    hops: (_) => true,
                    child: FoxHead(tells.face, size: FoxSize.touch),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _whole(tells.text(l10n)),
                        style: FoxType.strong.copyWith(color: ink),
                      ),
                      if (single?.line case final line?)
                        Text(_whole(line), style: small),
                      if (single?.second case final second?)
                        _Word(
                          key: const Key('checkout-second'),
                          second.word,
                          color: ink,
                          onPressed: () => onAct(second.act, single!),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (single == null) ...[
              const SizedBox(height: _rowSpace),
              for (final (at, reason) in reasons.indexed)
                Shakes(
                  way: shake,
                  far: _far,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: _rowHeight),
                    padding: const EdgeInsetsDirectional.only(
                      start: FoxSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: ink.withValues(alpha: _lineStrength),
                          width: FoxStroke.thin,
                        ),
                      ),
                    ),
                    child: Row(
                      spacing: _gap,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: _rowSpace,
                            ),
                            child: Text(
                              _whole(reason.among ?? reason.text),
                              style: FoxType.label.copyWith(color: ink),
                            ),
                          ),
                        ),
                        if (reason.act case final act?)
                          SmallWord(
                            key: Key('checkout-reason-$at'),
                            reason.word!,
                            color: ink,
                            most: _word,
                            onPressed: () => onAct(act, reason),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// In the place of a line that was deleted from here, for a while.
class RemovedCard extends StatelessWidget {
  const RemovedCard({super.key, required this.name, required this.onUndo});

  final String name;
  final VoidCallback onUndo;

  static const _height = 52.0;
  static const _pad = 2.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _height),
        padding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.lg,
          vertical: _pad,
        ),
        decoration: BoxDecoration(
          color: colors.sunken,
          borderRadius: BorderRadius.circular(FoxRadius.lg),
        ),
        child: Row(
          spacing: FoxSpace.md,
          children: [
            Expanded(
              child: Text(
                l10n.customerCartRemoved(name),
                style: FoxType.strong.copyWith(color: colors.text),
              ),
            ),
            _Word(l10n.customerCartUndo, color: colors.text, onPressed: onUndo),
          ],
        ),
      ),
    );
  }
}

/// A word that is pressed, under a text of the same colour.
class _Word extends StatelessWidget {
  const _Word(
    this.text, {
    super.key,
    required this.color,
    required this.onPressed,
  });

  final String text;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FoxPress(
    label: text,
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
          text,
          style: FoxType.label.copyWith(
            color: color,
            fontWeight: FoxType.bold,
            decoration: TextDecoration.underline,
            decorationColor: color,
          ),
        ),
      ),
    ),
  );
}

/// A small button on a coloured ground, 48 to a finger.
class SmallWord extends StatelessWidget {
  const SmallWord(
    this.text, {
    super.key,
    required this.color,
    required this.onPressed,
    this.spoken,
    this.most = 0.17,
  });

  final String text;
  final Color color;
  final VoidCallback? onPressed;

  /// What a screen reader says in place of [text].
  final String? spoken;

  /// The part of the screen's width that [text] takes at most.
  final double most;

  static const _inset = 6.0;

  @override
  Widget build(BuildContext context) => FoxPress(
    label: spoken ?? text,
    onPressed: onPressed,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: FoxSize.touch,
        minHeight: FoxSize.touch,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _inset),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).extension<FoxColors>()!.surface,
            borderRadius: BorderRadius.circular(FoxRadius.full),
            border: Border.all(color: color, width: FoxStroke.thin),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: FoxSpace.md),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              // A long word shrinks before it takes the room of the text
              // beside it.
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * most,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    style: FoxType.label.copyWith(
                      color: color,
                      fontWeight: FoxType.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
