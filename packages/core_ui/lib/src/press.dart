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
  });

  /// What a screen reader says in place of [child].
  final String label;

  /// Null when it cannot be pressed.
  final VoidCallback? onPressed;
  final double radius;

  /// Whether it is the one chosen, for one of several; null for a plain button.
  final bool? selected;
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
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.label,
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
            scale: _down && enabled ? 0.96 : 1,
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
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
