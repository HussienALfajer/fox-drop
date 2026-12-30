import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart.dart';
import '../home/parts.dart';
import 'checkout_card.dart';
import 'codes.dart';
import 'problems.dart';
import 'quote.dart';

/// «كود الخصم» (CU §10.4): a code to write, which is asked about while the
/// sheet stays, and the customer's own. The code that was chosen, or null.
Future<String?> askCode(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showFoxSheet<String>(
    context,
    title: l10n.customerCodeTitle,
    closeLabel: l10n.signInClose,
    fill: false,
    builder: (_) => const _Codes(),
  );
}

/// One code per order (CU §10.4): whether [code] takes the place of [current].
Future<bool> askCodeSwap(
  BuildContext context, {
  required String current,
  required String code,
}) async {
  final l10n = AppLocalizations.of(context);
  final swap = await showFoxSheet<bool>(
    context,
    title: l10n.customerCodeSwap,
    closeLabel: l10n.signInClose,
    fill: false,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.customerCodeReplaceAsk(fromLeft(current), fromLeft(code)),
          style: FoxType.body.copyWith(
            color: Theme.of(sheet).extension<FoxColors>()!.text2,
          ),
        ),
        const SizedBox(height: FoxSpace.lg),
        FoxButton(
          key: const Key('code-replace'),
          label: l10n.customerCodeReplace,
          onPressed: () => Navigator.of(sheet).pop(true),
        ),
        const SizedBox(height: FoxSpace.sm),
        FoxButton(
          key: const Key('code-keep'),
          kind: FoxButtonKind.outline,
          label: l10n.customerCancel,
          onPressed: () => Navigator.of(sheet).pop(false),
        ),
      ],
    ),
  );
  return swap ?? false;
}

class _Codes extends ConsumerStatefulWidget {
  const _Codes();

  @override
  ConsumerState<_Codes> createState() => _CodesState();
}

class _CodesState extends ConsumerState<_Codes> {
  final _text = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final code = withWesternDigits(_text.text).trim().toUpperCase();
    if (code.isEmpty) return setState(() => _error = l10n.customerCodeEmpty);
    if (code.length > maxCodeLength) {
      return setState(() => _error = l10n.customerCodeUnknown);
    }
    final applied = ref.read(cartProvider).value?.cart?.code;
    if (applied != null && !replacesCode(applied, code)) {
      return Navigator.of(context).pop(code);
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? accepted;
    String? error;
    try {
      final quote = await ref.read(codeCheckProvider)(code);
      final refused = quote.problems
          .where((each) => each.code == ProblemCode.promoCode)
          .firstOrNull;
      accepted = quote.promoCode?.code;
      error = refused == null
          ? l10n.customerCodeUnchecked
          : codeRefusalText(l10n, refused);
    } on Object {
      error = l10n.customerCodeUnchecked;
    }
    if (!mounted) return;
    if (accepted != null) return Navigator.of(context).pop(accepted);
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final quote = ref.watch(quoteProvider).value?.quote;
    final applied = ref.watch(
      cartProvider.select((carts) => carts.value?.cart?.code),
    );
    final codes = quote?.availableCodes ?? const <QuoteCode>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: FoxSpace.sm,
          children: [
            Expanded(
              child: FoxTextField(
                key: const Key('code-field'),
                controller: _text,
                label: l10n.customerCodeEnter,
                latin: true,
                error: _error,
                busy: _busy,
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmitted: (_) => _check(),
              ),
            ),
            FoxButton(
              key: const Key('code-apply'),
              kind: FoxButtonKind.second,
              wide: false,
              label: l10n.customerCodeApply,
              busyLabel: _busy ? l10n.customerCartCounting : null,
              onPressed: _check,
            ),
          ],
        ),
        if (_error case final error?)
          Padding(
            key: const Key('code-error'),
            padding: const EdgeInsets.only(top: FoxSpace.xs),
            child: FoxNote(error, tone: FoxNoteTone.bad),
          ),
        const SizedBox(height: FoxSpace.lg),
        if (codes.isEmpty)
          Text(
            l10n.customerCodesNone,
            style: FoxType.body.copyWith(color: colors.text2),
          )
        else ...[
          Text(
            l10n.customerCodesAvailable,
            style: FoxType.label.copyWith(color: colors.text2),
          ),
          for (final code in codes)
            Padding(
              padding: const EdgeInsets.only(top: FoxSpace.sm),
              child: _CodeCard(
                key: Key('code-available-${code.code}'),
                code: code,
                currency: quote!.currency,
                applied: applied != null && !replacesCode(applied, code.code),
                onApply: _busy
                    ? null
                    : () => Navigator.of(context).pop(code.code),
              ),
            ),
        ],
      ],
    );
  }
}

class _CodeCard extends StatelessWidget {
  const _CodeCard({
    super.key,
    required this.code,
    required this.currency,
    required this.applied,
    required this.onApply,
  });

  final QuoteCode code;
  final String currency;
  final bool applied;
  final VoidCallback? onApply;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    String money(String minor) => fromLeft(l10n.formatMoney(minor, currency));
    final name = codeValueText(
      l10n,
      kind: CodeKind.values.byName(code.kind.name),
      percentBp: code.percentBp,
      amount: code.amount,
      maxDiscount: code.maxDiscount,
      currency: currency,
    );
    final label = FoxType.label.copyWith(color: colors.text);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        FoxSpace.lg,
        FoxSpace.md,
        FoxSpace.sm,
        FoxSpace.md,
      ),
      decoration: BoxDecoration(
        color: code.discount == null ? colors.sunken : colors.tintButter,
        borderRadius: BorderRadius.circular(FoxRadius.md),
      ),
      child: Row(
        spacing: FoxSpace.sm,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // The amount at its end stays with its sign.
                  name.replaceFirst(RegExp(r' (?=\S+$)'), '\u00a0'),
                  style: FoxType.strong.copyWith(color: colors.text),
                ),
                Text(
                  [
                    fromLeft(code.code),
                    if (code.personal) l10n.customerCodePersonal,
                    if (code.minOrder case final minimum?)
                      l10n.customerCodeMinimum(money(minimum)),
                    if (code.hours case final hours?)
                      l10n.customerCodeHours(
                        l10n.formatMinuteOfDay(hours.startMinute),
                        l10n.formatMinuteOfDay(hours.endMinute),
                      ),
                    l10n.customerCodeExpires(l10n.formatDate(code.validTo)),
                  ].join(' · '),
                  style: FoxType.caption.copyWith(color: colors.text),
                ),
                const SizedBox(height: FoxSpace.xs),
                if (code.discount case final discount?)
                  Text(
                    l10n.customerCodeSaves(money(discount)),
                    style: label.copyWith(fontWeight: FoxType.bold),
                  )
                else if (code.missing case final missing?)
                  Text(
                    l10n.customerCodeBelowMinimum(money(missing)),
                    style: label,
                  ),
              ],
            ),
          ),
          if (applied)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: FoxSpace.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: FoxSpace.xs,
                children: [
                  FoxIcon(
                    FoxGlyph.check,
                    size: FoxSize.iconSm,
                    color: colors.text,
                  ),
                  Text(
                    l10n.customerCodeApplied,
                    style: label.copyWith(fontWeight: FoxType.bold),
                  ),
                ],
              ),
            )
          else if (code.discount != null)
            SmallWord(
              key: Key('code-apply-${code.code}'),
              l10n.customerCodeApply,
              spoken: '${l10n.customerCodeApply} $name',
              color: colors.text,
              onPressed: onApply,
            ),
        ],
      ),
    );
  }
}
