import 'package:material_ui/material_ui.dart';

import 'digit_entry.dart';
import 'generated/tokens.dart';

enum FoxCodeState {
  open,

  /// The code is being checked: nothing changes, and the keyboard stays.
  busy,

  /// The last code was wrong; another can be typed.
  bad,

  /// No code can be typed until a new one is sent.
  closed,
}

/// The six cells of a sign-in code, three and three, left to right in an
/// Arabic page.
class FoxCodeField extends StatelessWidget {
  const FoxCodeField({
    super.key,
    required this.controller,
    required this.label,
    this.focusNode,
    this.autofocus = false,
    this.state = FoxCodeState.open,
    this.onChanged,
  });

  static const length = 6;

  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;

  /// What a screen reader calls the field.
  final String label;
  final FoxCodeState state;

  /// Called with the digits; the code is whole at [length].
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: DigitEntry(
      controller: controller,
      focusNode: focusNode,
      label: label,
      maxLength: length,
      wholeLength: length,
      autofocus: autofocus,
      busy: state == FoxCodeState.busy,
      closed: state == FoxCodeState.closed,
      bad: state == FoxCodeState.bad,
      autofillHints: const [AutofillHints.oneTimeCode],
      onChanged: onChanged,
      builder: (context, text, {required focused}) => Row(
        children: [
          for (var i = 0; i < length; i++) ...[
            if (i > 0)
              SizedBox(width: i == length ~/ 2 ? FoxSpace.lg : FoxSpace.sm),
            Expanded(
              child: _Cell(
                digit: i < text.length ? text[i] : null,
                caret: focused && i == text.length,
                state: state,
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _Cell extends StatelessWidget {
  const _Cell({required this.digit, required this.caret, required this.state});

  final String? digit;
  final bool caret;
  final FoxCodeState state;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final digit = this.digit;
    final style = FoxType.title.copyWith(color: colors.text);
    return AnimatedContainer(
      duration: FoxMotion.fade,
      constraints: BoxConstraints(
        minHeight:
            FoxSize.main +
            MediaQuery.textScalerOf(context).scale(style.fontSize!) -
            style.fontSize!,
      ),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        // A closed cell is an empty edge: seen, and unlike one that takes a digit.
        color: state == FoxCodeState.closed ? null : colors.sunken,
        borderRadius: BorderRadius.circular(FoxRadius.md),
        border: switch (state) {
          FoxCodeState.bad => Border.all(
            color: colors.bad,
            width: FoxStroke.thick,
          ),
          _ => Border.all(
            color: caret ? colors.pick : colors.outline,
            width: caret ? FoxStroke.thick : FoxStroke.thin,
          ),
        },
      ),
      child: digit != null
          ? DigitGlyph(digit, style: style)
          : caret
          ? const DigitCaret()
          : null,
    );
  }
}
