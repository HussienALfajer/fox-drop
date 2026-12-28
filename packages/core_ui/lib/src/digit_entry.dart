import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';

/// One real, transparent text input over drawn digits, so the system keyboard,
/// pasting, filling a code and a screen reader work as in any field. What is
/// typed always goes to the end, where the drawn caret stands.
class DigitEntry extends StatefulWidget {
  const DigitEntry({
    super.key,
    required this.controller,
    required this.label,
    required this.maxLength,
    required this.wholeLength,
    required this.builder,
    this.focusNode,
    this.plus = false,
    this.autofocus = false,
    this.busy = false,
    this.closed = false,
    this.bad = false,
    this.keyboardType = TextInputType.number,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;

  /// What a screen reader calls the field.
  final String label;
  final int maxLength;

  /// How many digits a whole entry has: pasted at once after a few typed ones,
  /// they take their place.
  final int wholeLength;

  /// Whether a `+` may lead.
  final bool plus;
  final bool autofocus;

  /// Nothing changes, and the keyboard stays.
  final bool busy;

  /// Nothing can be typed, and the keyboard leaves.
  final bool closed;
  final bool bad;
  final TextInputType keyboardType;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Draws [text]; `focused` when a caret belongs after it.
  final Widget Function(
    BuildContext context,
    String text, {
    required bool focused,
  })
  builder;

  @override
  State<DigitEntry> createState() => _DigitEntryState();
}

class _DigitEntryState extends State<DigitEntry> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_caretToEnd);
  }

  @override
  void didUpdateWidget(DigitEntry old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_caretToEnd);
      widget.controller.addListener(_caretToEnd);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_caretToEnd);
    _own?.dispose();
    super.dispose();
  }

  void _caretToEnd() {
    final value = widget.controller.value;
    final end = TextSelection.collapsed(offset: value.text.length);
    if (value.selection.isValid && value.selection != end) {
      widget.controller.selection = end;
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: AlignmentDirectional.centerStart,
    children: [
      ConstrainedBox(
        // The input is as large as what is drawn, and never too small to tap.
        constraints: const BoxConstraints(minHeight: FoxSize.touch),
        child: ExcludeSemantics(
          child: ListenableBuilder(
            listenable: Listenable.merge([widget.controller, _focus]),
            builder: (context, _) => widget.builder(
              context,
              widget.controller.text,
              focused: _focus.hasFocus && !widget.busy && !widget.closed,
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: MergeSemantics(
          child: Semantics(
            label: widget.label,
            validationResult: widget.bad
                ? SemanticsValidationResult.invalid
                : SemanticsValidationResult.none,
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              autofocus: widget.autofocus,
              enabled: !widget.closed,
              keyboardType: widget.keyboardType,
              autofillHints: widget.autofillHints,
              autocorrect: false,
              enableSuggestions: false,
              showCursor: false,
              expands: true,
              maxLines: null,
              textInputAction: TextInputAction.done,
              // Only what is drawn under it is seen. An `Opacity` around it
              // would lose the paste menu, which follows what is painted.
              style: FoxType.body.copyWith(
                color: Theme.of(context)
                    .extension<FoxColors>()!
                    .text
                    .withValues(alpha: 0),
              ),
              decoration: null,
              selectionControls: _NoHandles(),
              contextMenuBuilder: _pasteOnly,
              magnifierConfiguration: TextMagnifierConfiguration.disabled,
              inputFormatters: [
                _Digits(
                  max: widget.maxLength,
                  whole: widget.wholeLength,
                  plus: widget.plus,
                  frozen: widget.busy,
                ),
              ],
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
            ),
          ),
        ),
      ),
    ],
  );
}

Widget _pasteOnly(BuildContext context, EditableTextState field) =>
    AdaptiveTextSelectionToolbar.buttonItems(
      anchors: field.contextMenuAnchors,
      buttonItems: [
        for (final item in field.contextMenuButtonItems)
          if (item.type == ContextMenuButtonType.paste) item,
      ],
    );

/// The selection is always the end of the text, so it has nothing to hold.
class _NoHandles extends MaterialTextSelectionControls {
  @override
  Size getHandleSize(double textLineHeight) => Size.zero;

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textLineHeight, [
    VoidCallback? onTap,
  ]) => const SizedBox.shrink();
}

class _Digits extends TextInputFormatter {
  _Digits({
    required this.max,
    required this.whole,
    required this.plus,
    required this.frozen,
  });

  final int max;
  final int whole;
  final bool plus;
  final bool frozen;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue to) {
    if (frozen) return old;
    var typed = to.text;
    if (old.text.isNotEmpty && typed.startsWith(old.text)) {
      final added = _clean(typed.substring(old.text.length));
      // The system fills a number by replacing the text, which looks the same
      // when it starts with what was typed: only what can stand by itself as a
      // whole number was pasted after it. One 0 begins a number written as at
      // home, never much longer than a whole one; before a longer one it is the
      // second half of the 00 of a number from abroad.
      final alone =
          added.length == whole ||
          added.length > whole &&
              (added.startsWith('+') ||
                  added.startsWith('00') ||
                  added.startsWith('0') && added.length <= whole + 2);
      if (alone && !old.text.startsWith('+')) typed = added;
    }
    final clean = _clean(typed);
    final text = clean.length > max ? clean.substring(0, max) : clean;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// Western digits alone, whatever digits were typed; a leading `+` stays
  /// where one is allowed.
  String _clean(String text) {
    final out = StringBuffer();
    for (final rune in text.runes) {
      final digit = switch (rune) {
        >= 0x30 && <= 0x39 => rune - 0x30,
        >= 0x0660 && <= 0x0669 => rune - 0x0660,
        >= 0x06F0 && <= 0x06F9 => rune - 0x06F0,
        _ => null,
      };
      if (digit != null) {
        out.write(digit);
      } else if (plus && rune == 0x2B && out.isEmpty) {
        out.write('+');
      }
    }
    return out.toString();
  }
}

/// A typed digit, which springs into its place.
class DigitGlyph extends StatefulWidget {
  const DigitGlyph(this.digit, {super.key, required this.style});

  final String digit;
  final TextStyle style;

  @override
  State<DigitGlyph> createState() => _DigitGlyphState();
}

class _DigitGlyphState extends State<DigitGlyph>
    with SingleTickerProviderStateMixin {
  late final _in = AnimationController.unbounded(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _in.value = 1;
    } else {
      _in.animateWith(SpringSimulation(FoxMotion.lead, 0, 1, 0));
    }
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _in,
    // smooth: one digit.
    builder: (context, child) => Opacity(
      opacity: _in.value.clamp(0, 1),
      child: Transform.translate(
        offset: Offset(0, FoxSpace.sm * (1 - _in.value)),
        child: Transform.scale(scale: 0.7 + 0.3 * _in.value, child: child),
      ),
    ),
    child: Text(widget.digit, style: widget.style),
  );
}

/// The drawn caret. It blinks by a timer, so at rest it asks for two frames a
/// second and not for sixty.
class DigitCaret extends StatefulWidget {
  const DigitCaret({super.key});

  @override
  State<DigitCaret> createState() => _DigitCaretState();
}

class _DigitCaretState extends State<DigitCaret> {
  static const _beat = Duration(milliseconds: 500);
  Timer? _timer;
  bool _on = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _timer = null;
    _on = true;
    if (!MediaQuery.disableAnimationsOf(context) &&
        !EditableText.debugDeterministicCursor) {
      _timer = Timer.periodic(_beat, (_) => setState(() => _on = !_on));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    width: FoxStroke.thick,
    height: MediaQuery.textScalerOf(context).scale(FoxSize.icon),
    decoration: BoxDecoration(
      color: _on ? Theme.of(context).extension<FoxColors>()!.pick : null,
      borderRadius: BorderRadius.circular(FoxRadius.full),
    ),
  );
}
