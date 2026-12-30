import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart_moves.dart';
import '../home/parts.dart';
import 'checkout_card.dart';
import 'problems.dart';
import 'quote.dart';

/// The code of the order (CU §10.4) on a coupon with a bite out of each edge:
/// it leads to the codes, or a guest to the sign-in, and a small button beside
/// it applies the one that is suggested, or takes the applied one off.
class Coupon extends StatelessWidget {
  const Coupon({
    super.key,
    required this.signedIn,
    required this.code,
    required this.quote,
    required this.problem,
    required this.onOpen,
    required this.onApply,
    required this.onRemove,
  });

  final bool signedIn;

  /// The cart's own.
  final String? code;

  /// The last answer about this cart with this code, or null.
  final Quote? quote;

  /// Why [code] is refused.
  final QuoteProblem? problem;
  final VoidCallback onOpen;
  final void Function(String code) onApply;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final quote = this.quote;
    String money(String minor) =>
        fromLeft(l10n.formatMoney(minor, quote!.currency));
    if (code case final code?) {
      final shown = fromLeft(quote?.promoCode?.code ?? code);
      final remove = (word: l10n.customerCodeRemove, act: onRemove);
      if (problem case final problem?) {
        final lacks = problem.refusal == CodeRefusal.belowMinimum;
        return _Shape(
          ground: lacks ? colors.warnGround : colors.badGround,
          ink: lacks ? colors.warn : colors.bad,
          title: shown,
          line: codeRefusalText(l10n, problem),
          act: remove,
          onOpen: onOpen,
        );
      }
      if (quote?.promoCode != null) {
        return _Shape(
          ground: colors.okGround,
          ink: colors.ok,
          glyph: FoxGlyph.check,
          title: l10n.customerCodeSaved(money(quote!.money.discount)),
          line: l10n.customerCodeWith(shown),
          act: remove,
          onOpen: onOpen,
        );
      }
      // Not checked yet, or it could not be.
      return _Shape(
        title: shown,
        line: l10n.customerCodeTitle,
        act: remove,
        onOpen: onOpen,
      );
    }
    if (!signedIn) {
      return _Shape(
        title: l10n.customerCodeTitle,
        line: l10n.customerCodesSignIn,
        onOpen: onOpen,
      );
    }
    if (quote?.suggestedCode case final suggested?) {
      return _Shape(
        ground: colors.tintButter,
        title: l10n.customerCodeCouldSave(money(suggested.discount)),
        line: fromLeft(suggested.code),
        act: (word: l10n.customerCodeApply, act: () => onApply(suggested.code)),
        onOpen: onOpen,
      );
    }
    final usable =
        quote?.availableCodes.where((each) => each.discount != null).length ??
        0;
    return _Shape(
      title: l10n.customerCodeTitle,
      line: usable > 0 ? l10n.customerCodesHave(usable) : l10n.customerCodeOwn,
      onOpen: onOpen,
    );
  }
}

class _Shape extends StatelessWidget {
  const _Shape({
    this.ground,
    this.ink,
    this.glyph = FoxGlyph.ticket,
    required this.title,
    required this.line,
    this.act,
    required this.onOpen,
  });

  /// Null for a plain one, which has an edge.
  final Color? ground;
  final Color? ink;
  final FoxGlyph glyph;
  final String title;
  final String line;
  final ({String word, VoidCallback act})? act;
  final VoidCallback onOpen;

  static const _height = 68.0;
  static const _strip = 58.0;
  static const _beside = 14.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final ink = this.ink ?? colors.text;
    final plain = ground == null;
    final act = this.act;
    return TweenAnimationBuilder(
      tween: ColorTween(end: ground ?? colors.surface),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : FoxMotion.swap,
      builder: (context, ground, child) => CustomPaint(
        painter: _Paint(
          ground: ground!,
          edge: plain ? colors.line : null,
          dashes: plain ? colors.line : ink.withValues(alpha: _Paint._faint),
          at: _strip,
          side: Directionality.of(context),
        ),
        child: child,
      ),
      child: Folds(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: FoxSpace.sm),
          child: Row(
            children: [
              Expanded(
                child: FoxPress(
                  key: const Key('coupon'),
                  label:
                      '$title${AppLocalizations.of(context).listSeparator}'
                      '$line',
                  radius: FoxRadius.md,
                  onPressed: onOpen,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: _height),
                    child: Row(
                      children: [
                        SizedBox(
                          width: _strip,
                          child: Center(
                            child: Hop(
                              on: glyph,
                              hops: (_) => glyph == FoxGlyph.check,
                              child: FoxIcon(glyph, color: ink, ember: plain),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: _beside,
                              vertical: FoxSpace.sm,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  title,
                                  style: FoxType.strong.copyWith(color: ink),
                                ),
                                Text(
                                  line,
                                  style: FoxType.label.copyWith(
                                    color: plain ? colors.text2 : ink,
                                    fontWeight: plain
                                        ? FoxType.book
                                        : FoxType.medium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (act == null)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              end: FoxSpace.sm,
                            ),
                            child: FoxIcon(
                              FoxGlyph.chevronLeft,
                              size: FoxSize.iconSm,
                              color: ink,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (act != null)
                SmallWord(
                  key: const Key('coupon-act'),
                  act.word,
                  color: ink,
                  onPressed: act.act,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Paint extends CustomPainter {
  const _Paint({
    required this.ground,
    required this.edge,
    required this.dashes,
    required this.at,
    required this.side,
  });

  final Color ground;
  final Color? edge;
  final Color dashes;

  /// How far from its start it is folded.
  final double at;
  final TextDirection side;

  static const _faint = 0.38;
  static const _bite = 9.0;
  static const _from = 14.0;
  static const _dash = 5.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final x = side == TextDirection.rtl ? size.width - at : at;
    final edge = this.edge;
    final half = edge == null ? 0.0 : FoxStroke.thin / 2;
    final shape = Path.combine(
      PathOperation.difference,
      Path()..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(half),
          const Radius.circular(FoxRadius.md),
        ),
      ),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(x, 0), radius: _bite))
        ..addOval(
          Rect.fromCircle(center: Offset(x, size.height), radius: _bite),
        ),
    );
    canvas.drawPath(shape, Paint()..color = ground);
    if (edge != null) {
      canvas.drawPath(
        shape,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = FoxStroke.thin,
      );
    }
    final line = Paint()
      ..color = dashes
      ..strokeWidth = FoxStroke.thick;
    for (var y = _from; y < size.height - _from; y += _dash + _gap) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, (y + _dash).clamp(0, size.height - _from)),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_Paint old) =>
      ground != old.ground ||
      edge != old.edge ||
      dashes != old.dashes ||
      side != old.side;
}
