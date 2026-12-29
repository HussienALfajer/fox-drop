import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../home/parts.dart';
import '../home/rolling_digits.dart';
import '../item/item_photo.dart' show rowPhotoSide;
import '../restaurant/item_row.dart' show RowPhoto;
import 'cart.dart';
import 'cart_moves.dart';
import 'cart_sum.dart';

/// It answers nothing now.
const _still = AlwaysStoppedAnimation(1.0);

/// A line of the cart (CU §10.1): the menu's own row with all that was chosen,
/// its counter, «تعديل», and under it what waits for the customer.
class CartLineRow extends StatelessWidget {
  const CartLineRow({
    super.key,
    required this.index,
    required this.line,
    required this.photoKey,
    required this.trouble,
    required this.blocked,
    required this.hot,
    this.noticeAnswer = _still,
    this.counterAnswer = _still,
    required this.onOpen,
    required this.onLess,
    required this.onMore,
    required this.onRemove,
    required this.onAccept,
  });

  /// Its place, for the keys of what is pressed.
  final int index;
  final CartLine line;

  /// Null for an item without a photo, and while the menu is not read.
  final String? photoKey;
  final LineTrouble? trouble;

  /// The whole order is stopped: nothing is added, and the item is read only.
  final bool blocked;

  /// «راجع» led here: what is asked of the customer stands out.
  final bool hot;

  /// How far what waits, or the counter, is in answering the page's button.
  final Animation<double> noticeAnswer;
  final Animation<double> counterAnswer;

  final VoidCallback onOpen;
  final VoidCallback onLess;
  final VoidCallback onMore;
  final VoidCallback onRemove;
  final void Function(String price) onAccept;

  /// The counter stands over the photo's foot, a little over its side.
  static const _counterTop = 80.0;
  static const _counterOut = FoxSpace.sm;

  /// What the counter has around its orange, to part it from a photo.
  static const _ring = FoxSpace.xs;
  static const _beside = FoxSpace.sm;

  /// How far they go to each side as they answer.
  static const _noticeShakes = 7.0;
  static const _counterShakes = 5.0;

  /// The page's own, which the counter goes over.
  static const _sides = EdgeInsets.symmetric(horizontal: FoxSpace.lg);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final gone = trouble?.kind == TroubleKind.gone;
    final priced = !(trouble?.waits ?? false);
    final ink = gone ? colors.text2 : colors.text;
    final quiet = FoxType.label.copyWith(
      color: colors.text2,
      fontWeight: FoxType.book,
    );
    String money(BigInt minor) =>
        fromLeft(l10n.formatMoney('$minor', line.currency));
    final unit = BigInt.parse(trouble?.price ?? line.unitPrice);
    final each = priced && line.quantity > 1
        ? l10n.customerCartEach(money(unit))
        : null;
    final whole = unit * BigInt.from(line.quantity);
    final amount = priced ? money(whole) : null;
    final note = line.note == null ? null : l10n.customerCartNote(line.note!);
    final choices = line.optionNames.join(l10n.listSeparator);
    final counter = gone ? null : _counter(l10n);
    final photo = photoKey;
    final words = FoxPress(
      key: Key('cart-open-$index'),
      label: [
        line.name,
        if (choices.isNotEmpty) choices,
        ?note,
        ?each,
        ?amount,
      ].join(l10n.listSeparator),
      radius: FoxRadius.sm,
      onPressed: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: double.infinity,
          minHeight: FoxSize.touch,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(line.name, style: FoxType.strong.copyWith(color: ink)),
            if (choices.isNotEmpty) Text(choices, style: quiet),
            if (note != null) Text(note, style: quiet.copyWith(color: ink)),
            if (each != null) Text(each, style: quiet),
          ],
        ),
      ),
    );
    final foot = Row(
      children: [
        Expanded(
          child: _foot(
            context,
            priced ? l10n.formatMoney('$whole', line.currency) : null,
          ),
        ),
        // Its place: the counter's own ring goes over the page's edge.
        if (photo == null && counter != null)
          const SizedBox(
            width: FoxStepper.smallWidth - _ring,
            height: FoxSize.touch,
          ),
      ],
    );
    return Padding(
      key: Key('cart-line-$index'),
      padding: const EdgeInsets.symmetric(vertical: FoxSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Padding(
                padding: _sides,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: FoxSpace.md,
                  children: [
                    Expanded(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: photo == null ? 0 : rowPhotoSide,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            words,
                            if (!gone)
                              Padding(
                                padding: EdgeInsetsDirectional.only(
                                  // Alone, the amount would read as one more
                                  // line of the words.
                                  top: blocked && line.quantity == 1
                                      ? FoxSpace.sm
                                      : 0,
                                  end: photo == null ? 0 : _beside,
                                ),
                                child: foot,
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (photo != null)
                      // The words beside it open the item too, and say it.
                      GestureDetector(
                        excludeFromSemantics: true,
                        onTap: onOpen,
                        child: Padding(
                          // The counter reaches lower than the photo.
                          padding: EdgeInsets.only(
                            bottom: gone
                                ? 0
                                : _counterTop -
                                      FoxSpace.lg +
                                      FoxSize.touch -
                                      rowPhotoSide,
                          ),
                          child: RowPhoto(photoKey: photo, grey: gone),
                        ),
                      ),
                  ],
                ),
              ),
              if (counter != null)
                PositionedDirectional(
                  end: FoxSpace.lg - (photo == null ? _ring : _counterOut),
                  top: photo == null ? null : _counterTop - FoxSpace.lg,
                  bottom: photo == null ? 0 : null,
                  child: Shakes(
                    way: counterAnswer,
                    far: _counterShakes,
                    child: counter,
                  ),
                ),
            ],
          ),
          if (_notice(context, l10n, colors, money) case final notice?)
            Padding(
              padding: _sides,
              child: Shakes(
                way: noticeAnswer,
                far: _noticeShakes,
                child: KeyedSubtree(
                  key: Key('cart-notice-$index'),
                  child: notice,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _counter(AppLocalizations l10n) => FoxStepper.small(
    key: Key('cart-count-$index'),
    value: line.quantity,
    spoken: l10n.customerQuantity(line.quantity),
    lessLabel: line.quantity > 1
        ? l10n.customerRowLess(line.name)
        : l10n.customerRowRemove(line.name),
    moreLabel: l10n.customerRowMore(line.name),
    onLess: onLess,
    onMore: blocked || line.quantity >= maxQuantity ? null : onMore,
  );

  /// The amount, «تعديل», and the bin where the counter shows none.
  Widget _foot(BuildContext context, String? amount) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final strong = FoxType.strong.copyWith(color: colors.text);
    final bin = line.quantity > 1;
    return LayoutBuilder(
      builder: (context, box) {
        final taken =
            (amount == null
                ? 0
                : RollingDigits.widthOf(context, amount, strong) +
                      _Link.apart) +
            (bin ? _Link.apart + FoxSize.touch : 0);
        final worded =
            taken + _Link.widthOf(context, l10n.customerEdit) <= box.maxWidth;
        return Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: _Link.apart,
          children: [
            // The words over it say it to a screen reader.
            if (amount != null)
              RollingDigits(
                key: Key('cart-amount-$index'),
                amount,
                style: strong,
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: _Link.apart,
              children: [
                if (!blocked)
                  FoxPress(
                    key: Key('cart-edit-$index'),
                    label: l10n.customerCartEditItem(line.name),
                    onPressed: onOpen,
                    child: _Link(
                      glyph: FoxGlyph.edit,
                      word: worded ? l10n.customerEdit : null,
                      color: colors.text,
                    ),
                  ),
                if (bin)
                  FoxPress(
                    key: Key('cart-remove-$index'),
                    label: l10n.customerRowRemove(line.name),
                    onPressed: onRemove,
                    child: _Link(glyph: FoxGlyph.trash, color: colors.bad),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget? _notice(
    BuildContext context,
    AppLocalizations l10n,
    FoxColors colors,
    String Function(BigInt minor) money,
  ) {
    final trouble = this.trouble;
    if (trouble == null) {
      return line.quantity < maxQuantity
          ? null
          : _Notice(
              text: l10n.customerItemMost(maxQuantity),
              ground: colors.sunken,
              ink: colors.text,
            );
    }
    final (String text, String word, VoidCallback act) = switch (trouble.kind) {
      TroubleKind.gone => (
        l10n.customerItemGone(line.name),
        l10n.customerRemove,
        onRemove,
      ),
      TroubleKind.option when trouble.option != null => (
        l10n.customerCartOptionGone(trouble.option!),
        l10n.customerCartChooseAnother,
        onOpen,
      ),
      TroubleKind.option || TroubleKind.choices => (
        l10n.customerCartChoicesChanged(line.name),
        l10n.customerEdit,
        onOpen,
      ),
      TroubleKind.price => (
        l10n.customerPriceChanged(
          line.name,
          money(BigInt.parse(line.unitPrice)),
          money(BigInt.parse(trouble.price!)),
        ),
        l10n.customerOk,
        () => onAccept(trouble.price!),
      ),
    };
    final gone = trouble.kind == TroubleKind.gone;
    // Nothing can be chosen while the order is stopped.
    final off = blocked && trouble.kind != TroubleKind.price && !gone;
    return _Notice(
      text: text,
      ground: gone ? colors.badGround : colors.warnGround,
      ink: gone ? colors.bad : colors.warn,
      hot: hot,
      action: off
          ? null
          : (
              key: Key('cart-fix-$index'),
              word: word,
              label: [word, line.name].join(l10n.listSeparator),
              onPressed: act,
            ),
    );
  }
}

/// A small action beside the amount: an icon, with its word where there is room.
class _Link extends StatelessWidget {
  const _Link({required this.glyph, this.word, required this.color});

  final FoxGlyph glyph;
  final String? word;
  final Color color;

  /// Between two of them: one of them removes.
  static const apart = 10.0;
  static const _pad = 6.0;
  static const _gap = 5.0;

  static double widthOf(BuildContext context, String word) =>
      FoxSize.iconSm +
      _gap +
      textWidth(context, word, FoxType.label) +
      2 * _pad;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(
      minWidth: FoxSize.touch,
      minHeight: FoxSize.touch,
    ),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: word == null ? 0 : _pad),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: _gap,
        children: [
          FoxIcon(glyph, size: FoxSize.iconSm, color: color),
          if (word case final word?)
            Text(word, style: FoxType.label.copyWith(color: color)),
        ],
      ),
    ),
  );
}

typedef _Action = ({
  Key key,
  String word,
  String label,
  VoidCallback onPressed,
});

/// Something said of a line, under it.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.text,
    required this.ground,
    required this.ink,
    this.hot = false,
    this.action,
  });

  final String text;
  final Color ground;
  final Color ink;
  final bool hot;
  final _Action? action;

  static const _over = 14.0;
  static const _start = 14.0;
  static const _end = 6.0;
  static const _halo = 3.0;
  static const _haloInk = 0.25;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final style = FoxType.label.copyWith(color: ink);
    return Container(
      margin: const EdgeInsets.only(top: _over),
      padding: const EdgeInsetsDirectional.fromSTEB(
        _start,
        FoxStroke.thick,
        _end,
        FoxStroke.thick,
      ),
      decoration: BoxDecoration(
        color: ground,
        borderRadius: BorderRadius.circular(FoxRadius.md),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final words = Row(
            spacing: FoxSpace.sm,
            children: [
              FoxIcon(FoxGlyph.alert, size: FoxSize.iconSm, color: ink),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: FoxSpace.sm),
                  child: Text(text, style: style),
                ),
              ),
            ],
          );
          final action = this.action;
          if (action == null) return words;
          final button = FoxPress(
            key: action.key,
            label: action.label,
            onPressed: action.onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: FoxSize.touch,
                minHeight: FoxSize.touch,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: _pill(colors, style, action.word),
              ),
            ),
          );
          final left =
              box.maxWidth -
              FoxSize.iconSm -
              2 * FoxSpace.sm -
              2 * FoxSpace.md -
              textWidth(context, action.word, _bold(style));
          final longest = [
            for (final word in text.split(' ')) textWidth(context, word, style),
          ].reduce(math.max);
          // Beside each other, a word would be cut in two: the button goes
          // under.
          if (longest > left) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                words,
                Align(alignment: AlignmentDirectional.centerEnd, child: button),
              ],
            );
          }
          return Row(
            spacing: FoxSpace.sm,
            children: [
              Expanded(child: words),
              button,
            ],
          );
        },
      ),
    );
  }

  static TextStyle _bold(TextStyle style) =>
      style.copyWith(fontWeight: FoxType.bold);

  Widget _pill(FoxColors colors, TextStyle style, String word) => Container(
    constraints: const BoxConstraints(minHeight: FoxSize.chip),
    padding: const EdgeInsets.symmetric(horizontal: FoxSpace.md),
    decoration: BoxDecoration(
      color: colors.surface,
      borderRadius: BorderRadius.circular(FoxRadius.full),
      border: Border.all(
        color: ink,
        width: hot ? FoxStroke.thick : FoxStroke.thin,
      ),
      boxShadow: [
        if (hot)
          BoxShadow(
            color: ink.withValues(alpha: _haloInk),
            spreadRadius: _halo,
          ),
      ],
    ),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Text(word, style: _bold(style)),
    ),
  );
}
