import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/item_choice.dart';
import '../home/parts.dart';

/// A group of an item's options (CU §9.4): its name and rule, how many are
/// chosen, and each option as a row.
class OptionGroupCard extends StatefulWidget {
  const OptionGroupCard({
    super.key,
    required this.group,
    required this.choice,
    required this.missed,
    required this.fullPresses,
    required this.shake,
    required this.onPressed,
  });

  final OptionGroup group;
  final ItemChoice choice;

  /// «أضف» was pressed without this choice, and it is still missing.
  final bool missed;

  /// How many times in a row an option over the maximum was pressed; 0 once
  /// something else was.
  final int fullPresses;

  /// Shakes the card while it is [missed].
  final Animation<double> shake;

  /// Null when the item cannot be ordered: its options are for reading.
  final ValueChanged<String>? onPressed;

  @override
  State<OptionGroupCard> createState() => _OptionGroupCardState();
}

/// How far to the side something is at [t] of a shake of [times] swings of
/// [width], each less than the last.
double swing(double t, {required int times, required double width}) =>
    math.sin(t * math.pi * 2 * times) * width * (1 - t);

class _OptionGroupCardState extends State<OptionGroupCard>
    with SingleTickerProviderStateMixin {
  static const _shaken = 7.0;
  static const _nudged = 4.0;

  late final _nudge = AnimationController(
    vsync: this,
    duration: FoxMotion.swap,
  );

  @override
  void didUpdateWidget(OptionGroupCard old) {
    super.didUpdateWidget(old);
    if (widget.fullPresses > old.fullPresses &&
        !MediaQuery.disableAnimationsOf(context)) {
      _nudge.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _nudge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final group = widget.group;
    final picked = widget.choice.chosen[group.id]!;
    final onPressed = widget.onPressed;
    return AnimatedBuilder(
      animation: widget.shake,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          widget.missed
              ? swing(widget.shake.value, times: 3, width: _shaken)
              : 0,
          0,
        ),
        child: child,
      ),
      child: Container(
        key: Key('group-${group.id}'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(FoxRadius.lg),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(FoxRadius.lg),
          border: Border.all(
            color: widget.missed ? colors.bad : colors.line,
            width: widget.missed ? FoxStroke.thick : FoxStroke.thin,
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: FoxSpace.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _head(context, colors, picked.length),
            for (final option in group.options)
              FoxOption(
                key: Key('option-${option.id}'),
                label: option.name,
                chosen: picked.contains(option.id),
                several: group.maxChoices > 1,
                price: _extra(context, option),
                reason: option.available
                    ? null
                    : AppLocalizations.of(context).customerUnavailable,
                onPressed: onPressed == null || !option.available
                    ? null
                    : () => onPressed(option.id),
              ),
          ],
        ),
      ),
    );
  }

  String? _extra(BuildContext context, ItemOption option) {
    final extra = widget.choice.extraOf(widget.group, option);
    if (extra == null) return null;
    final l10n = AppLocalizations.of(context);
    return fromLeft(
      l10n.customerOptionExtra(
        l10n.formatMoney(extra, option.priceDelta!.currency),
      ),
    );
  }

  Widget _head(BuildContext context, FoxColors colors, int chosen) {
    final l10n = AppLocalizations.of(context);
    final group = widget.group;
    final full = widget.fullPresses > 0;
    final (words, ink) = widget.missed
        ? (
            chosen == 0
                ? l10n.customerChooseAtLeast(group.minChoices)
                : l10n.customerChooseAtLeastLeft(
                    group.minChoices,
                    group.minChoices - chosen,
                  ),
            colors.bad,
          )
        : full
        ? (l10n.customerChosenMost(group.maxChoices), colors.warn)
        : (_rule(l10n, chosen), colors.text2);
    final style = FoxType.label.copyWith(color: ink);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        FoxSpace.lg,
        FoxSpace.sm,
        FoxSpace.lg,
        FoxSpace.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: FoxSpace.md,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    group.name,
                    style: FoxType.strong.copyWith(color: colors.text),
                  ),
                ),
                AnimatedBuilder(
                  animation: _nudge,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(
                      swing(_nudge.value, times: 2, width: _nudged),
                      0,
                    ),
                    child: child,
                  ),
                  child: Semantics(
                    liveRegion: widget.missed || full,
                    child: widget.missed
                        ? FoxNote(words, tone: FoxNoteTone.bad)
                        : Text(
                            words,
                            style: full
                                ? style
                                : style.copyWith(fontWeight: FoxType.book),
                          ),
                  ),
                ),
              ],
            ),
          ),
          if (group.minChoices > 0)
            _Required(done: chosen >= group.minChoices, missed: widget.missed),
        ],
      ),
    );
  }

  /// «اختر {العدد}», «اختر حتى {العدد}» or «اختر من {أ} إلى {ب}», with how
  /// many are chosen where more than one can be.
  String _rule(AppLocalizations l10n, int chosen) {
    final group = widget.group;
    final rule = group.minChoices == group.maxChoices
        ? l10n.customerChoose(group.maxChoices)
        : group.minChoices == 0
        ? l10n.customerChooseUpTo(group.maxChoices)
        : l10n.customerChooseBetween(group.minChoices, group.maxChoices);
    return chosen > 0 && group.maxChoices > 1
        ? l10n.customerChosenOf(rule, chosen)
        : rule;
  }
}

/// «إجباري», which becomes «تم» once the choice is made.
class _Required extends StatelessWidget {
  const _Required({required this.done, required this.missed});

  final bool done;
  final bool missed;

  static const _padding = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final (ground, ink) = done
        ? (colors.okGround, colors.ok)
        : missed
        ? (colors.badGround, colors.bad)
        : (colors.sunken, colors.text);
    return Container(
      constraints: const BoxConstraints(minHeight: FoxSize.tag),
      padding: const EdgeInsets.symmetric(horizontal: _padding),
      decoration: BoxDecoration(
        color: ground,
        borderRadius: BorderRadius.circular(FoxRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: FoxSpace.xs,
        children: [
          if (done) FoxIcon(FoxGlyph.check, size: _icon, color: ink),
          Text(
            done ? l10n.customerGroupDone : l10n.customerRequired,
            style: FoxType.caption.copyWith(color: ink),
          ),
        ],
      ),
    );
  }

  static const _icon = 14.0;
}
