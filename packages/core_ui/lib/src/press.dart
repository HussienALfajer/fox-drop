import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';

/// What every button shares: the tap, the keyboard with its focus edge, the
/// words for a screen reader, and the small give while a finger is on it.
class FoxPress extends StatefulWidget {
  const FoxPress({
    super.key,
    required this.label,
    required this.onPressed,
    required this.child,
    this.radius = FoxRadius.full,
    this.selected,
    this.checked,
    this.oneOf = false,
    this.value,
    this.error,
    this.role = SemanticsRole.none,
    this.held,
  });

  /// What a screen reader says in place of [child].
  final String label;

  /// Null when it cannot be pressed.
  final VoidCallback? onPressed;
  final double radius;

  /// Whether it is the one chosen, for one of several; null for a plain button.
  final bool? selected;

  /// Whether it is ticked: a screen reader then meets a tick box, or a radio
  /// button when it is [oneOf] a group. Null for a button.
  final bool? checked;
  final bool oneOf;

  /// What it holds now, for a button that opens a choice.
  final String? value;

  /// What a screen reader says is wrong with it; the caller shows it.
  final String? error;

  /// What it is when it is no button, such as a tab.
  final SemanticsRole role;

  /// The ground under a finger, for a row as wide as its card: it takes this
  /// colour in place of the give.
  final Color? held;
  final Widget child;

  @override
  State<FoxPress> createState() => _FoxPressState();
}

class _FoxPressState extends State<FoxPress> {
  bool _down = false;
  bool _focused = false;

  void _press(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final onPressed = widget.onPressed;
    final enabled = onPressed != null;
    return Semantics(
      container: true,
      role: widget.role,
      button: widget.checked == null && widget.role == SemanticsRole.none,
      checked: widget.checked,
      inMutuallyExclusiveGroup: widget.checked == null ? null : widget.oneOf,
      enabled: enabled,
      selected: widget.selected,
      label: widget.label,
      value: widget.value,
      hint: widget.error,
      validationResult: widget.error == null
          ? SemanticsValidationResult.none
          : SemanticsValidationResult.invalid,
      onTap: onPressed,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowFocusHighlight: (focused) => setState(() => _focused = focused),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _press(true) : null,
          onTapUp: enabled ? (_) => _press(false) : null,
          onTapCancel: enabled ? () => _press(false) : null,
          onTap: onPressed,
          child: AnimatedScale(
            scale: _down && enabled && widget.held == null ? 0.96 : 1,
            duration: FoxMotion.press,
            curve: FoxMotion.out,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.radius),
                border: _focused && enabled
                    ? Border.all(
                        color: colors.pick,
                        width: FoxStroke.thick,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      )
                    : null,
              ),
              child: switch (widget.held) {
                final held? => ColoredBox(
                  color: _down && enabled ? held : held.withValues(alpha: 0),
                  child: widget.child,
                ),
                null => widget.child,
              },
            ),
          ),
        ),
      ),
    );
  }
}
