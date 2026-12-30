import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../home/parts.dart';
import '../home/rolling_digits.dart';
import 'cart_moves.dart';
import 'cart_sum.dart';

/// What the receipt says of the delivery.
enum FeeShown {
  /// The amount, or its place while it is on its way.
  amount,

  /// It could not be counted.
  unknown,

  /// It waits for a place.
  noPlace,

  /// Nothing is delivered there.
  none,
}

/// What the cart costs (CU §10.1), as a paper receipt torn at its foot: the
/// items, the delivery and the total. The discount and the other currencies are
/// checkout's.
class CartReceipt extends StatelessWidget {
  const CartReceipt({
    super.key,
    required this.sum,
    required this.fee,
    required this.code,
  });

  final CartSum sum;
  final FeeShown fee;

  /// The order's code, whose discount shows in checkout.
  final String? code;

  static const _free = 6.0;
  static const _freeLeast = 0.7;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final body = FoxType.body.copyWith(color: colors.text);
    final small = FoxType.label.copyWith(
      color: colors.text2,
      fontWeight: FoxType.book,
    );
    Widget amount(String key, BigInt? minor, TextStyle style) => minor == null
        ? const ReceiptBone()
        : RollingAmount(
            key: Key(key),
            l10n.formatMoney('$minor', sum.currency),
            style: style,
          );
    final paid = switch ((fee, sum.fee)) {
      (FeeShown.amount, final amount?) => amount > BigInt.zero,
      _ => null,
    };
    const row = ReceiptRow.new;
    final rounding = sum.rounding;
    return ReceiptPaper(
      child: Padding(
        padding: const EdgeInsets.only(top: FoxSpace.md, bottom: FoxSpace.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final each in [
              row(
                Text.rich(
                  TextSpan(
                    text: '${l10n.customerItemsValue} ',
                    style: body,
                    children: [
                      TextSpan(text: fromLeft('(${sum.pieces})'), style: small),
                    ],
                  ),
                ),
                amount('cart-value', sum.value, body),
              ),
              if (fee != FeeShown.none)
                row(
                  Text(l10n.customerDeliveryFee, style: body),
                  Hop(
                    on: paid,
                    // Just reached, it answers once.
                    hops: (before) => (before ?? false) && paid == false,
                    least: _freeLeast,
                    child: switch (fee) {
                      FeeShown.unknown => Text(
                        l10n.customerCartFeeUnknown,
                        style: small,
                      ),
                      FeeShown.noPlace => Text(
                        l10n.customerCartFeeAfterPlace,
                        style: small,
                      ),
                      _ when sum.fee == BigInt.zero => Row(
                        key: const Key('cart-free'),
                        mainAxisSize: MainAxisSize.min,
                        spacing: _free,
                        children: [
                          if (sum.oldFee case final old?)
                            StruckAmount(
                              fromLeft(l10n.formatMoney('$old', sum.currency)),
                              style: small,
                            ),
                          Text(
                            l10n.customerFree,
                            style: FoxType.strong.copyWith(color: colors.ok),
                          ),
                        ],
                      ),
                      _ => amount('cart-fee', sum.fee, body),
                    },
                  ),
                ),
              if (fee == FeeShown.amount) ...[
                if (rounding != null && rounding != BigInt.zero)
                  row(
                    Text(l10n.customerRounding, style: body),
                    amount('cart-rounding', rounding, body),
                  ),
                const ReceiptTear(),
                ReceiptTotal(
                  code == null
                      ? l10n.customerTotal
                      : l10n.customerCartTotalBeforeCode,
                  amountKey: const Key('cart-total'),
                  amount: switch (sum.total) {
                    null => null,
                    final minor => l10n.formatMoney('$minor', sum.currency),
                  },
                ),
              ],
              if (sum.waiting)
                Text(l10n.customerCartWithoutWaiting, style: small),
              if (code case final code?)
                Text(l10n.customerCartCodeLater(fromLeft(code)), style: small),
            ])
              if (each is ReceiptTear)
                each
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ReceiptPaper.side,
                  ),
                  child: each,
                ),
          ],
        ),
      ),
    );
  }
}

/// The paper of a receipt under [child], torn at its foot.
class ReceiptPaper extends StatelessWidget {
  const ReceiptPaper({super.key, required this.child});

  final Widget child;

  /// What it leaves free on each side of a row.
  static const side = 15.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return CustomPaint(
      painter: _Paper(ground: colors.surface, line: colors.line),
      child: Padding(
        padding: const EdgeInsets.only(bottom: _Paper.foot),
        child: child,
      ),
    );
  }
}

/// A name and its amount, read as one.
class ReceiptRow extends StatelessWidget {
  const ReceiptRow(this.label, this.value, {super.key, this.least = _least});

  final Widget label;
  final Widget value;

  /// How high it is at least.
  final double least;

  static const _least = 28.0;

  /// Of the total.
  static const total = 40.0;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: least),
      // An amount that leaves its name no room goes under it.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runAlignment: WrapAlignment.center,
        spacing: FoxSpace.md,
        children: [label, value],
      ),
    ),
  );
}

/// What it all comes to, under the tear.
class ReceiptTotal extends StatelessWidget {
  const ReceiptTotal(
    this.label, {
    super.key,
    required this.amount,
    this.amountKey,
  });

  final String label;

  /// As `formatMoney` gives it; null while it is on its way.
  final String? amount;
  final Key? amountKey;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final style = FoxType.heading.copyWith(
        color: Theme.of(context).extension<FoxColors>()!.text,
      );
      final amount = this.amount;
      final value = WaitedAmount(
        key: amountKey,
        amount,
        style: style,
        waits: const ReceiptBone(),
      );
      final beside = amount == null
          ? ReceiptBone.width
          : RollingDigits.widthOf(context, amount, style);
      final under =
          textWidth(context, label, style) + FoxSpace.md + beside >
          box.maxWidth;
      return ReceiptRow(
        Text(label, style: style),
        // Under its name, it still closes the column of amounts.
        under
            ? Align(alignment: AlignmentDirectional.centerEnd, child: value)
            : value,
        least: ReceiptRow.total,
      );
    },
  );
}

/// The place of an amount on its way.
class ReceiptBone extends StatelessWidget {
  const ReceiptBone({super.key});

  static const width = 64.0;
  static const _height = 18.0;

  @override
  Widget build(BuildContext context) => const FoxSkeleton(
    child: FoxBone(width: width, height: _height),
  );
}

/// An amount that no longer holds.
class StruckAmount extends StatelessWidget {
  const StruckAmount(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).customerCartFeeWas(text),
    excludeSemantics: true,
    child: Text(
      text,
      style: style.copyWith(
        decoration: TextDecoration.lineThrough,
        decorationColor: style.color,
      ),
    ),
  );
}

/// Where the paper is torn off: a dashed line between two bites.
class ReceiptTear extends StatelessWidget {
  const ReceiptTear({super.key});

  static const _high = 24.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return CustomPaint(
      size: const Size.fromHeight(_high),
      painter: _TearLine(line: colors.line, under: colors.canvas),
    );
  }
}

class _TearLine extends CustomPainter {
  const _TearLine({required this.line, required this.under});

  final Color line;

  /// What is seen through the bites.
  final Color under;

  static const _bite = 9.0;
  static const _from = 18.0;
  static const _dash = 5.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final edge = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = FoxStroke.thin;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    for (final x in [0.0, size.width]) {
      canvas
        ..drawCircle(Offset(x, middle), _bite, Paint()..color = under)
        ..drawCircle(Offset(x, middle), _bite, edge);
    }
    canvas.restore();
    // The paper's own edge does not cross them.
    for (final x in [0.0, size.width]) {
      canvas.drawLine(
        Offset(x, middle - _bite + FoxStroke.thin / 2),
        Offset(x, middle + _bite - FoxStroke.thin / 2),
        Paint()
          ..color = under
          ..strokeWidth = FoxStroke.thick,
      );
    }
    final dashes = Paint()
      ..color = line
      ..strokeWidth = FoxStroke.thick;
    for (var x = _from; x < size.width - _from; x += _dash + _gap) {
      canvas.drawLine(
        Offset(x, middle),
        Offset(math.min(x + _dash, size.width - _from), middle),
        dashes,
      );
    }
  }

  @override
  bool shouldRepaint(_TearLine old) => line != old.line || under != old.under;
}

/// The paper: round at its top, and torn in small waves at its foot.
class _Paper extends CustomPainter {
  const _Paper({required this.ground, required this.line});

  final Color ground;
  final Color line;

  /// How far the waves reach.
  static const foot = 9.0;
  static const _wave = 14.0;
  static const _deep = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    const half = FoxStroke.thin / 2;
    final (left, right) = (half, size.width - half);
    final bottom = size.height - foot;
    const corner = Radius.circular(FoxRadius.lg);
    final waves = (size.width / _wave).round();
    final wide = (right - left) / waves;
    final paper = Path()
      ..moveTo(left, bottom)
      ..lineTo(left, FoxRadius.lg)
      ..arcToPoint(const Offset(half + FoxRadius.lg, half), radius: corner)
      ..lineTo(right - FoxRadius.lg, half)
      ..arcToPoint(Offset(right, FoxRadius.lg), radius: corner)
      ..lineTo(right, bottom);
    for (var at = 1; at <= waves; at++) {
      paper.arcToPoint(
        Offset(right - at * wide, bottom),
        radius: Radius.elliptical(wide / 2, _deep),
      );
    }
    canvas
      ..drawPath(paper, Paint()..color = ground)
      ..drawPath(
        paper,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = FoxStroke.thin,
      );
  }

  @override
  bool shouldRepaint(_Paper old) => ground != old.ground || line != old.line;
}
