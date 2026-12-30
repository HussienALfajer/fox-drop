import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart_foot.dart';
import '../cart/cart_moves.dart';
import '../cart/cart_tells.dart';
import '../cart/fox_card.dart';
import '../home/parts.dart';
import '../home/place_panel.dart';
import 'checkout_tells.dart';

/// Over the foot of checkout (CU §10.7): its one button, with the total while
/// it confirms the order, and over it how it is paid, where it goes once that
/// is scrolled away, or the fox's card in few words.
class CheckoutFoot extends StatelessWidget {
  const CheckoutFoot({
    super.key,
    required this.place,
    required this.tells,
    required this.total,
    required this.cart,
    required this.counting,
    required this.guest,
    required this.paid,
    required this.goesTo,
    required this.away,
    required this.onAct,
    required this.onPlaceChosen,
  });

  /// Where it floats.
  final GlobalKey place;
  final CheckoutTells tells;

  /// As `formatMoney` gives it; null while there is none.
  final String? total;

  /// What the cart's foot says, which this one takes the place of; null
  /// without a cart under the page.
  final CartFootSays? cart;

  /// Whether an answer is on its way: nothing is confirmed meanwhile.
  final bool counting;

  /// Whether the number comes next.
  final bool guest;

  /// Whether something is due at the door.
  final bool paid;

  /// The place and how long it takes, once both are known.
  final String? goesTo;

  /// Whether the page's own card, or its address, is out of sight.
  final ValueListenable<bool> away;
  final void Function(CheckoutAct act, CheckoutReason? reason) onAct;
  final VoidCallback onPlaceChosen;

  @override
  Widget build(BuildContext context) => FootFrame(
    name: const Key('checkout-foot'),
    place: place,
    child: OnItsWay(
      builder: (context, way) => ValueListenableBuilder(
        valueListenable: away,
        builder: (context, away, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The button stays where the finger is.
            Folds(
              from: Alignment.bottomCenter,
              child: tells.sending
                  ? const _Slow()
                  : _asCart(way)
                  ? (cart!.line.isEmpty ? null : _Lines(_Line(cart!.line)))
                  : way == PageWay.leaving
                  ? null
                  : switch (_over(context, away: away)) {
                      final _Line line => _Lines(line),
                      final over => over,
                    },
            ),
            _next(context, way, away: away),
          ],
        ),
      ),
    ),
  );

  /// What the page leaves free at its end.
  Widget room(BuildContext context) => FootRoom(
    builder: (context) => tells.sending
        ? _Line(AppLocalizations.of(context).customerSendingSlow)
        : _over(context, away: true),
  );

  Widget? _over(BuildContext context, {required bool away}) {
    final l10n = AppLocalizations.of(context);
    if (tells.reasons.isNotEmpty) {
      if (!away) return null;
      return Padding(
        padding: const EdgeInsets.only(bottom: FootFrame.pad),
        child: FoxCard(
          key: const Key('checkout-foot-card'),
          card: CartCard(
            face: tells.face,
            tone: tells.tone == CartTone.goal ? CartTone.calm : tells.tone,
            text: tells.text(l10n),
          ),
          foot: true,
          onAdd: () {},
        ),
      );
    }
    if (counting) return null;
    final goesTo = this.goesTo;
    if (away && goesTo != null) return _Line(goesTo, glyph: FoxGlyph.pin);
    if (guest) return _Line(l10n.customerGuestNext, glyph: FoxGlyph.phone);
    return paid ? _Line(l10n.customerPaysCash, glyph: FoxGlyph.cash) : null;
  }

  /// The cart's word, line and total stay until this page's can take their
  /// place.
  bool _asCart(PageWay way) =>
      cart != null &&
      switch (way) {
        PageWay.begun || PageWay.leaving => true,
        PageWay.coming => counting,
        PageWay.there => false,
      };

  Widget _next(BuildContext context, PageWay way, {required bool away}) {
    final button = tells.button(AppLocalizations.of(context), away: away);
    final act = counting ? null : button.act;
    // The place's panel grows out of what was pressed.
    if (act == CheckoutAct.place) {
      return PlacePanelOrigin(
        checkout: true,
        onChosen: onPlaceChosen,
        builder: (context, open) => _button(context, way, button, open),
      );
    }
    return _button(
      context,
      way,
      button,
      act == null ? null : () => onAct(act, button.reason),
    );
  }

  static const _gap = 12.0;

  /// What a long total leaves for the word.
  static const _forWord = 0.62;

  Widget _button(
    BuildContext context,
    PageWay way,
    CheckoutButton button,
    VoidCallback? onPressed,
  ) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final asCart = _asCart(way);
    // Waiting is not blocked: it keeps its colour.
    final off = button.act == null && !tells.sending && !asCart;
    final confirms =
        !tells.sending &&
        (button.act ?? CheckoutAct.confirm) == CheckoutAct.confirm &&
        button.word == l10n.customerConfirm;
    final amount = asCart
        ? cart!.total
        : confirms && !counting
        ? total
        : null;
    final waits = !asCart && (tells.sending || counting);
    final sums = asCart || confirms || counting;
    final style = FoxType.name.copyWith(
      color: off ? colors.text2 : colors.onAction,
    );
    Text text(String text) => Text(text, maxLines: 1, style: style);
    // Its words stand still as they go: they never move to where the next are.
    final word = asCart
        ? Row(
            key: const ValueKey('cart'),
            spacing: FoxSpace.sm,
            children: [
              CountCircle(
                child: Text(
                  '${cart!.pieces}',
                  style: FoxType.strong.copyWith(color: colors.text),
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: text(l10n.customerContinue),
                ),
              ),
            ],
          )
        : FittedBox(
            key: ValueKey(button.word),
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: text(button.word),
          );
    return FoxPress(
      key: const Key('confirm-order'),
      label: [
        button.word,
        if (confirms && !counting)
          if (total case final total?) fromLeft(total),
        if (counting) l10n.customerCartCounting,
      ].join(l10n.listSeparator),
      onPressed: onPressed,
      child: Container(
        height: FoxSize.main,
        padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xl),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: off ? colors.sunken : colors.action,
          borderRadius: BorderRadius.circular(FoxRadius.full),
        ),
        child: LayoutBuilder(
          builder: (context, box) => _InTurn(
            sums
                ? Row(
                    key: const ValueKey('sums'),
                    spacing: _gap,
                    children: [
                      Expanded(child: _InTurn(word)),
                      if (amount != null || waits)
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: box.maxWidth * _forWord,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: WaitedAmount(
                              amount,
                              style: style,
                              waits: FoxLoader(
                                label: l10n.customerCartCounting,
                                color: style.color,
                              ),
                            ),
                          ),
                        ),
                    ],
                  )
                : Row(
                    key: ValueKey(button.word),
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: _gap,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: text(button.word),
                        ),
                      ),
                      if (tells.sending)
                        FoxLoader(
                          label: l10n.customerSending,
                          color: style.color,
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// What the cart's foot says, as `formatMoney` and `CartFoot.includes` give it.
typedef CartFootSays = ({int pieces, String total, String line});

/// [now] comes once what was there has gone, so the two are never read as one;
/// each stands at the start of the place meanwhile.
class _InTurn extends StatelessWidget {
  const _InTurn(this.now);

  final Widget now;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : FoxMotion.swap,
    switchInCurve: const Interval(0.5, 1),
    switchOutCurve: const Interval(0.5, 1),
    layoutBuilder: (now, before) => Stack(
      alignment: AlignmentDirectional.centerStart,
      children: [...before, ?now],
    ),
    child: now,
  );
}

/// A [_Line] whose words change in their place.
class _Lines extends StatelessWidget {
  const _Lines(this.line);

  final _Line line;

  @override
  Widget build(BuildContext context) =>
      _InTurn(KeyedSubtree(key: ValueKey(line.text), child: line));
}

/// A line over the button.
class _Line extends StatelessWidget {
  const _Line(this.text, {this.glyph});

  final String text;
  final FoxGlyph? glyph;

  static const _gap = 6.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        FoxSpace.md,
        FoxSpace.xs,
        FoxSpace.md,
        FoxSpace.sm,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: glyph == null ? 0 : _gap,
        children: [
          // As high with a picture as without: the foot stays as one line
          // takes the place of the other.
          if (glyph case final glyph?)
            FoxIcon(glyph, size: FoxSize.iconSm, color: colors.text)
          else
            const SizedBox(height: FoxSize.iconSm),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: FoxType.label.copyWith(color: colors.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Once the answer takes long: leaving does not cancel the order.
class _Slow extends StatefulWidget {
  const _Slow();

  @override
  State<_Slow> createState() => _SlowState();
}

class _SlowState extends State<_Slow> {
  static const _after = Duration(seconds: 6);

  bool _slow = false;
  late final _timer = Timer(_after, () => setState(() => _slow = true));

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _slow
      ? Semantics(
          liveRegion: true,
          child: _Line(AppLocalizations.of(context).customerSendingSlow),
        )
      : const SizedBox.shrink();
}
