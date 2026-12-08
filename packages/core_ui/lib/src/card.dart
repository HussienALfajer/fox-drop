import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'link.dart';
import 'step_badge.dart';

/// The paddings and title sizes of [FoxCard] and [FoxNumberCard].
enum FoxCardSize { md, lg }

/// The tones of [FoxCard] (docs/design/06-components.md, "Cards").
enum FoxCardTone {
  /// The default container of a group of content.
  surface,

  /// The chosen one of several cards: a 2 px `border/selected` outline and a
  /// check, the fill kept.
  selected,

  /// The one card that matters most now: the running order, the amount due.
  dark,

  /// A fault that needs action: a late order.
  danger,
}

/// The registry's «Card»: any [child] under an optional header, in the
/// family's shape with the ember in its square corner. The header shows when
/// [title] is not null: the title at the start, an optional current [step]
/// badge beside it, an optional [action] at the end (a standalone link with
/// no chevron). A selectable card has no action in its header.
class FoxCard extends StatelessWidget {
  const FoxCard({
    super.key,
    required this.child,
    this.title,
    this.step,
    this.action,
    this.onAction,
    this.size = FoxCardSize.md,
    this.tone = FoxCardTone.surface,
  }) : assert(
         action == null || onAction != null,
         'an action needs its callback',
       ),
       assert(
         action == null || tone != FoxCardTone.selected,
         'a selectable card has no action in its header',
       );

  /// The registry's «Content».
  final Widget child;

  /// The registry's «Title»; null hides the header («Show header»).
  final String? title;

  /// The number of the step badge beside the title («Show step»).
  final String? step;

  /// The header action's label («Show action»).
  final String? action;
  final VoidCallback? onAction;
  final FoxCardSize size;
  final FoxCardTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final padding = switch (size) {
      FoxCardSize.md => FoxSpace.space16,
      FoxCardSize.lg => FoxSpace.space20,
    };
    final titleStyle = switch (size) {
      FoxCardSize.md => FoxTextStyles.headingSm,
      FoxCardSize.lg => FoxTextStyles.headingMd,
    };
    final dark = tone == FoxCardTone.dark;
    final ink = dark ? colors.textOnSelected : colors.textPrimary;
    final header = switch (title) {
      final title? => Row(
        spacing: FoxSpace.space8,
        children: [
          // The title and its step take the room the action leaves.
          Expanded(
            child: Row(
              spacing: FoxSpace.space8,
              children: [
                Flexible(
                  child: Text(title, style: titleStyle.copyWith(color: ink)),
                ),
                if (step case final step?)
                  FoxStepBadge(number: step, state: FoxStepBadgeState.current),
              ],
            ),
          ),
          if (action case final action?)
            dark
                // On the dark card the link reads in the card's ink; the
                // theme's other extensions are kept.
                ? Theme(
                    data: Theme.of(context).copyWith(
                      extensions: [
                        ...Theme.of(context).extensions.values.where(
                          (extension) => extension is! FoxColors,
                        ),
                        colors.copyWith(textAccent: ink),
                      ],
                    ),
                    child: FoxLink(
                      label: action,
                      onPressed: onAction,
                      chevron: null,
                    ),
                  )
                : FoxLink(label: action, onPressed: onAction, chevron: null),
        ],
      ),
      null => null,
    };
    final (fill, outline, width) = switch (tone) {
      FoxCardTone.surface => (
        colors.bgSurface,
        colors.borderDefault,
        FoxStroke.strokeThin,
      ),
      FoxCardTone.selected => (
        colors.bgSurface,
        colors.borderSelected,
        FoxStroke.strokeThick,
      ),
      FoxCardTone.dark => (colors.bgSelected, null, FoxStroke.strokeThin),
      FoxCardTone.danger => (
        colors.bgDangerSubtle,
        colors.borderDanger,
        FoxStroke.strokeThin,
      ),
    };
    return FoxCardFrame(
      fill: fill,
      outline: outline,
      outlineWidth: width,
      selected: tone == FoxCardTone.selected,
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: FoxSpace.space12,
        children: [?header, child],
      ),
    );
  }
}
