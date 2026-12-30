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
    required this.cartTotal,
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

  /// What the cart's button says, which this one takes the place of; null
  /// without a cart under the page.
  final String? cartTotal;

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
              child: way == PageWay.leaving
                  ? null
                  : tells.sending
                  ? const _Slow()
                  : _over(context, away: away),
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
    // The cart's word and total stay until this page's can take their place.
    final asCart =
        cartTotal != null &&
        switch (way) {
          PageWay.begun || PageWay.leaving => true,
          PageWay.coming => counting,
          PageWay.there => false,
        };
    // Waiting is not blocked: it keeps its colour.
    final off = button.act == null && !tells.sending && !asCart;
    final confirms =
        !tells.sending &&
        (button.act ?? CheckoutAct.confirm) == CheckoutAct.confirm &&
        button.word == l10n.customerConfirm;
    final amount = asCart
        ? cartTotal
        : confirms && !counting
        ? total
        : null;
    final waits = !asCart && (tells.sending || counting);
    final sums = asCart || confirms || counting;
    final style = FoxType.name.copyWith(
      color: off ? colors.text2 : colors.onAction,
    );
    final word = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: sums ? AlignmentDirectional.centerStart : Alignment.center,
      child: ChangingText(
        asCart ? l10n.customerContinue : button.word,
        style: style,
      ),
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
          builder: (context, box) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: _gap,
            children: [
              if (sums) Expanded(child: word) else Flexible(child: word),
              if (sums && (amount != null || waits))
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
                )
              else if (tells.sending)
                FoxLoader(label: l10n.customerSending, color: style.color),
            ],
          ),
        ),
      ),
    );
  }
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
        spacing: _gap,
        children: [
          if (glyph case final glyph?)
            FoxIcon(glyph, size: FoxSize.iconSm, color: colors.text),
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
