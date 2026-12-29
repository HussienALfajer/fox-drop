import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../home/parts.dart';
import '../home/place_panel.dart';
import 'cart_button.dart' show FootFade;
import 'cart_sum.dart';
import 'cart_tells.dart';
import 'fox_card.dart';

/// Over the foot of the cart (CU §10.1): the one button that leads to the next
/// thing, with what its amount includes, or the fox's card once the page's own
/// is scrolled away.
class CartFoot extends StatelessWidget {
  const CartFoot({
    super.key,
    required this.tells,
    required this.sum,
    required this.code,
    required this.counting,
    required this.away,
    required this.onAct,
  });

  final CartTells tells;
  final CartSum sum;
  final String? code;

  /// Whether the total is on its way.
  final bool counting;

  /// Whether the page's own card is out of sight.
  final ValueListenable<bool> away;
  final void Function(CartAct act) onAct;

  static const _pad = 6.0;
  static const _radius = 36.0;
  static const _shortUnder = 10.0;
  static const _most = 1.3;

  static double _side(BuildContext context) =>
      shortPhone(context) ? FoxSpace.md : FoxSpace.lg;

  static double _under(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom +
      (shortPhone(context) ? _shortUnder : FoxSpace.lg);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    // As over the tabs' bar: there is no room for more.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _most,
      child: Builder(
        builder: (context) => Stack(
          clipBehavior: Clip.none,
          children: [
            FootFade(color: colors.canvas),
            // The page is hidden there: a finger that misses the button must
            // not press what it cannot see.
            const Positioned.fill(
              child: MetaData(behavior: HitTestBehavior.opaque),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                _side(context),
                0,
                _side(context),
                _under(context),
              ),
              child: DecoratedBox(
                key: const Key('cart-foot'),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(_radius),
                  border: Border.all(color: colors.line, width: FoxStroke.thin),
                  boxShadow: [colors.float],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(_pad),
                  child: ValueListenableBuilder(
                    valueListenable: away,
                    builder: (context, away, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ..._over(context, away: away),
                        _next(context),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// What it takes of the page's end, with the card over it: the page always
  /// leaves as much, so nothing is covered when the card comes there.
  Widget room(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: _most,
    child: Builder(
      builder: (context) => _Room(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            _side(context) + _pad,
            FoxSpace.md + _pad,
            _side(context) + _pad,
            _under(context) + _pad,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._over(context, away: true),
              const SizedBox(height: FoxSize.main),
            ],
          ),
        ),
      ),
    ),
  );

  /// The count and the amount belong to «متابعة»; any other word stands alone.
  bool _counts(AppLocalizations l10n) =>
      tells.word == l10n.customerContinue && sum.pieces > 0;

  List<Widget> _over(BuildContext context, {required bool away}) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    if (tells.card case final card? when away) {
      return [
        FoxCard(
          key: const Key('cart-foot-card'),
          card: card,
          foot: true,
          onAdd: () => onAct(CartAct.add),
        ),
        if (card.bar == null) const SizedBox(height: _pad),
      ];
    }
    final fee = sum.fee;
    final line = [
      if (code != null) l10n.customerCartBeforeCode,
      if (fee != null && fee > BigInt.zero)
        l10n.customerCartIncludes(
          fromLeft(l10n.formatMoney('$fee', sum.currency)),
        ),
    ];
    // Without it, the page's own card said another amount a moment before.
    if (!_counts(l10n) || counting || line.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          FoxSpace.md,
          FoxSpace.xs,
          FoxSpace.md,
          FoxSpace.sm,
        ),
        child: Text(
          line.join(l10n.listSeparator),
          textAlign: TextAlign.center,
          style: FoxType.label.copyWith(color: colors.text),
        ),
      ),
    ];
  }

  Widget _next(BuildContext context) {
    final act = tells.act;
    // The place's panel grows out of what was pressed.
    if (act == CartAct.place) {
      return PlacePanelOrigin(builder: _button);
    }
    return _button(context, act == null ? null : () => onAct(act));
  }

  Widget _button(BuildContext context, VoidCallback? onPressed) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final counts = _counts(l10n);
    final total = sum.total ?? sum.value;
    final amount = total == null || counting
        ? null
        : fromLeft(l10n.formatMoney('$total', sum.currency));
    final off = onPressed == null;
    final ink = off ? colors.text2 : colors.onAction;
    final style = FoxType.name.copyWith(color: ink);
    return FoxPress(
      key: const Key('cart-continue'),
      label: !counts
          ? tells.word
          : amount == null
          ? [
              l10n.customerCartNextCount(tells.word, sum.pieces),
              if (counting) l10n.customerCartCounting,
            ].join(l10n.listSeparator)
          : l10n.customerCartNextSpoken(tells.word, sum.pieces, amount),
      onPressed: onPressed,
      child: Container(
        height: FoxSize.main,
        padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xl),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: off ? colors.sunken : colors.action,
          borderRadius: BorderRadius.circular(FoxRadius.full),
        ),
        child: counts
            ? _counted(colors, style, l10n, amount)
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(tells.word, maxLines: 1, style: style),
              ),
      ),
    );
  }

  static const _circle = 32.0;

  /// What a long amount leaves for the count and the word.
  static const _forWords = 132.0;

  Widget _counted(
    FoxColors colors,
    TextStyle style,
    AppLocalizations l10n,
    String? amount,
  ) => LayoutBuilder(
    builder: (context, box) => Row(
      spacing: FoxSpace.sm,
      children: [
        Container(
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
            child: Text(
              '${sum.pieces}',
              style: FoxType.strong.copyWith(
                color: tells.act == null ? colors.text2 : colors.text,
              ),
            ),
          ),
        ),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(tells.word, maxLines: 1, style: style),
          ),
        ),
        if (counting)
          FoxLoader(label: l10n.customerCartCounting, color: style.color)
        else if (amount != null)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.max(0, box.maxWidth - _forWords),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(amount, maxLines: 1, style: style),
            ),
          ),
      ],
    ),
  );
}

/// As large as [child], and nothing else of it: it is not seen, read, pressed
/// or found.
class _Room extends SingleChildRenderObjectWidget {
  const _Room({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRoom();

  @override
  SingleChildRenderObjectElement createElement() => _RoomElement(this);
}

class _RoomElement extends SingleChildRenderObjectElement {
  _RoomElement(super.widget);

  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {}
}

class _RenderRoom extends RenderProxyBox {
  @override
  void paint(PaintingContext context, Offset offset) {}

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {}
}
