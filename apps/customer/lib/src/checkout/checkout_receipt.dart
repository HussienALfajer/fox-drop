import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../browsing/restaurant_card.dart';
import '../cart/cart.dart';
import '../cart/cart_moves.dart';
import '../cart/cart_receipt.dart';
import '../cart/cart_sum.dart';
import '../home/parts.dart';
import 'quote.dart';

/// How much of the sum there is to show.
enum SumShown {
  whole,

  /// The answer is on its way.
  counting,

  /// It could not be counted: the items alone.
  items,

  /// Nothing is delivered there: the items, and no word of a delivery.
  nowhere,
}

/// The order and what it costs (CU §10.3): what it is made of behind its head,
/// each amount, the total under the tear, and [pay] at the end.
class CheckoutReceipt extends ConsumerStatefulWidget {
  const CheckoutReceipt({
    super.key,
    required this.cart,
    required this.sum,
    required this.quote,
    required this.troubles,
    required this.shown,
    required this.oldFee,
    required this.pay,
    required this.onEdit,
  });

  final Cart cart;
  final CartSum sum;

  /// The answer behind [SumShown.whole].
  final Quote? quote;
  final Map<String, LineTrouble> troubles;
  final SumShown shown;

  /// The fee that was confirmed, when it is another now.
  final BigInt? oldFee;

  /// How it is paid; null where nothing is known to pay.
  final Widget? pay;

  /// «تعديل السلة»; null while nothing may change.
  final VoidCallback? onEdit;

  @override
  ConsumerState<CheckoutReceipt> createState() => _CheckoutReceiptState();
}

class _CheckoutReceiptState extends ConsumerState<CheckoutReceipt> {
  bool _open = false;

  static const _top = 6.0;
  static const _head = 60.0;
  static const _logo = 44.0;
  static const _art = 33.0;
  static const _most = 0.27;
  static const _gap = 10.0;
  static const _linePad = 5.0;
  static const _box = 24.0;
  static const _corner = 8.0;
  static const _side = 7.0;
  static const _bottom = 14.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final body = FoxType.body.copyWith(color: colors.text);
    final small = FoxType.label.copyWith(
      color: colors.text2,
      fontWeight: FoxType.book,
    );
    final green = FoxType.strong.copyWith(color: colors.ok);
    final CheckoutReceipt(:cart, :sum, :quote, :shown) = widget;
    final whole = shown == SumShown.whole && quote != null;
    final counting = shown == SumShown.counting;
    final currency = quote?.currency ?? sum.currency;
    String money(BigInt minor) => l10n.formatMoney('$minor', currency);
    // Signed as it changes the total.
    String signed(BigInt minor) =>
        '${minor.isNegative ? '−' : '+'}${money(minor.abs())}';
    Widget amount(String? text, TextStyle style) =>
        WaitedAmount(text, style: style, waits: const ReceiptBone());
    Widget inset(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: ReceiptPaper.side),
      child: child,
    );
    final amounts = quote?.money;
    final value = whole ? BigInt.parse(amounts!.itemsValue) : sum.value;
    final discount = whole ? BigInt.parse(amounts!.discount) : BigInt.zero;
    final rounding = whole ? BigInt.parse(amounts!.rounding) : BigInt.zero;
    return KeyedSubtree(
      key: const Key('checkout-receipt'),
      child: ReceiptPaper(
        child: Padding(
          padding: const EdgeInsets.only(top: _top, bottom: _bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(l10n, colors),
              Folds(
                child: _open ? inset(_items(l10n, colors, currency)) : null,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  ReceiptPaper.side,
                  0,
                  ReceiptPaper.side,
                  _top,
                ),
                child: ColoredBox(
                  color: colors.divider,
                  child: const SizedBox(height: FoxStroke.thin),
                ),
              ),
              inset(
                ReceiptRow(
                  Text(l10n.customerItemsValue, style: body),
                  amount(value == null ? null : money(value), body),
                ),
              ),
              Folds(
                child: shown == SumShown.nowhere
                    ? null
                    : _fee(
                        l10n,
                        colors,
                        body: body,
                        small: small,
                        money: money,
                      ),
              ),
              Folds(
                child: (counting ? cart.code != null : discount > BigInt.zero)
                    ? inset(
                        ReceiptRow(
                          _discount(
                            l10n,
                            whole ? quote.promoCode?.code : cart.code,
                            body,
                            small,
                          ),
                          amount(counting ? null : signed(-discount), green),
                        ),
                      )
                    : null,
              ),
              Folds(
                child: rounding == BigInt.zero
                    ? null
                    : inset(
                        ReceiptRow(
                          Text(l10n.customerRounding, style: body),
                          amount(signed(rounding), body),
                        ),
                      ),
              ),
              Folds(
                child:
                    whole && (quote.promoCode?.fixedAmountAboveItems ?? false)
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(
                          ReceiptPaper.side,
                          _top,
                          ReceiptPaper.side,
                          FoxSpace.xs,
                        ),
                        child: _Warns(l10n.customerCodeAboveItems),
                      )
                    : null,
              ),
              Folds(
                child: whole || counting
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const ReceiptTear(),
                          inset(
                            ReceiptTotal(
                              l10n.customerTotal,
                              amountKey: const Key('checkout-total'),
                              amount: whole
                                  ? money(BigInt.parse(amounts!.total))
                                  : null,
                            ),
                          ),
                        ],
                      )
                    : null,
              ),
              if (sum.waiting)
                inset(Text(l10n.customerCartWithoutWaiting, style: small)),
              Folds(child: widget.pay),
            ],
          ),
        ),
      ),
    );
  }

  Widget _discount(
    AppLocalizations l10n,
    String? code,
    TextStyle body,
    TextStyle small,
  ) => Text.rich(
    TextSpan(
      text: l10n.customerDiscount,
      style: body,
      children: [
        if (code != null) TextSpan(text: ' ${fromLeft(code)}', style: small),
      ],
    ),
  );

  Widget _fee(
    AppLocalizations l10n,
    FoxColors colors, {
    required TextStyle body,
    required TextStyle small,
    required String Function(BigInt minor) money,
  }) {
    final CheckoutReceipt(:quote, :shown, :oldFee) = widget;
    final known = shown == SumShown.whole && quote != null;
    final changed = known && oldFee != null;
    final ink = changed
        ? body.copyWith(color: colors.warn, fontWeight: FoxType.bold)
        : body;
    final Widget value;
    if (shown != SumShown.counting && !known) {
      value = Text(l10n.customerCartFeeUnknown, style: small);
    } else {
      // Not known while it is counted: the last one rolls to the next.
      final fee = known ? BigInt.parse(quote.money.deliveryFee) : null;
      final full = known ? BigInt.parse(quote.money.fullDeliveryFee) : null;
      final free = fee == BigInt.zero;
      final was = oldFee ?? (free && full! > fee! ? full : null);
      value = Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: FoxSpace.sm,
        children: [
          if (was != null)
            StruckAmount(
              fromLeft(money(was)),
              style: changed ? small.copyWith(color: colors.warn) : small,
            ),
          if (free)
            Text(
              l10n.customerFree,
              style: changed ? ink : FoxType.strong.copyWith(color: colors.ok),
            )
          else
            WaitedAmount(
              key: const ValueKey('fee'),
              fee == null ? null : money(fee),
              style: ink,
              waits: const ReceiptBone(),
            ),
        ],
      );
    }
    final row = ReceiptRow(Text(l10n.customerDeliveryFee, style: ink), value);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: ReceiptPaper.side - (changed ? _side : 0),
      ),
      child: changed
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: colors.warnGround,
                borderRadius: BorderRadius.circular(_corner),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _side),
                child: row,
              ),
            )
          : row,
    );
  }

  Widget _header(AppLocalizations l10n, FoxColors colors) {
    final cart = widget.cart;
    final page = ref
        .watch(restaurantPageProvider(cart.restaurantId))
        .value
        ?.body;
    final name = l10n.customerOrderFrom(cart.restaurantName);
    final pieces = l10n.customerPieces(
      cart.lines.fold(0, (sum, line) => sum + line.quantity),
    );
    return MergeSemantics(
      key: const Key('receipt-items'),
      child: Semantics(
        expanded: _open,
        child: FoxPress(
          label: '$name${l10n.listSeparator}$pieces',
          radius: FoxRadius.md,
          held: colors.sunken,
          onPressed: () => setState(() => _open = !_open),
          child: Container(
            constraints: const BoxConstraints(minHeight: _head),
            padding: const EdgeInsets.symmetric(
              horizontal: ReceiptPaper.side,
              vertical: FoxSpace.xs,
            ),
            child: Row(
              spacing: FoxSpace.md,
              children: [
                RestaurantLogo(
                  id: cart.restaurantId,
                  categoryIds:
                      page?.categories.nonNulls.map((each) => each.id) ??
                      const [],
                  logoKey: page?.logoKey,
                  name: cart.restaurantName,
                  side: _logo,
                  radius: FoxRadius.full,
                  art: _art,
                  groundStays: true,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: FoxType.strong.copyWith(color: colors.text),
                      ),
                      Text(
                        pieces,
                        style: FoxType.caption.copyWith(color: colors.text2),
                      ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : FoxMotion.swap,
                  curve: FoxMotion.out,
                  child: FoxIcon(
                    FoxGlyph.chevronDown,
                    size: FoxSize.iconSm,
                    color: colors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _items(AppLocalizations l10n, FoxColors colors, String currency) {
    final caption = FoxType.caption.copyWith(color: colors.text2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in widget.cart.lines)
          _line(
            l10n,
            colors,
            line,
            waits: widget.troubles[line.key]?.waits ?? false,
            caption: caption,
          ),
        if (widget.onEdit case final edit?)
          FoxPress(
            key: const Key('receipt-edit'),
            label: l10n.customerEditCart,
            radius: FoxRadius.sm,
            onPressed: edit,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: FoxSize.touch),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  l10n.customerEditCart,
                  style: FoxType.label.copyWith(
                    color: colors.text,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          )
        else
          const SizedBox(height: FoxSpace.sm),
      ],
    );
  }

  Widget _line(
    AppLocalizations l10n,
    FoxColors colors,
    CartLine line, {
    required bool waits,
    required TextStyle caption,
  }) {
    final style = FoxType.body.copyWith(
      color: waits ? colors.text2 : colors.text,
      decoration: waits ? TextDecoration.lineThrough : null,
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _linePad),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: _gap,
          children: [
            Container(
              constraints: const BoxConstraints(
                minWidth: _box,
                minHeight: _box,
              ),
              padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
              decoration: BoxDecoration(
                color: colors.sunken,
                borderRadius: BorderRadius.circular(_corner),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  '${line.quantity}',
                  style: FoxType.label.copyWith(
                    color: colors.text,
                    fontWeight: FoxType.bold,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(line.name, style: style),
                  if (line.optionNames.isNotEmpty)
                    Text(
                      line.optionNames.join(l10n.listSeparator),
                      style: caption,
                    ),
                  if (line.note case final note? when note.isNotEmpty)
                    Text(l10n.customerCartNote(note), style: caption),
                ],
              ),
            ),
            if (!waits)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * _most,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    fromLeft(
                      l10n.formatMoney(
                        '${BigInt.parse(line.unitPrice) * BigInt.from(line.quantity)}',
                        line.currency,
                      ),
                    ),
                    style: style,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Warns extends StatelessWidget {
  const _Warns(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: FoxSpace.md,
        vertical: FoxSpace.sm,
      ),
      decoration: BoxDecoration(
        color: colors.warnGround,
        borderRadius: BorderRadius.circular(FoxRadius.sm),
      ),
      child: Row(
        spacing: FoxSpace.sm,
        children: [
          FoxIcon(FoxGlyph.alert, size: FoxSize.iconSm, color: colors.warn),
          Expanded(
            child: Text(
              text,
              style: FoxType.label.copyWith(color: colors.warn),
            ),
          ),
        ],
      ),
    );
  }
}
