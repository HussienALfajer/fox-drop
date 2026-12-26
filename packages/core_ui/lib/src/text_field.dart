import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

/// The name of a field over it, with a lighter [note] beside it, such as
/// «(اختياري)». A screen reader hears it from the field itself.
class FoxFieldLabel extends StatelessWidget {
  const FoxFieldLabel(this.text, {super.key, this.note});

  final String text;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return ExcludeSemantics(
      child: Text.rich(
        TextSpan(
          text: text,
          children: [
            if (note case final note?)
              TextSpan(
                text: ' $note',
                style: FoxType.label.copyWith(
                  color: colors.text2,
                  fontWeight: FoxType.book,
                ),
              ),
          ],
        ),
        style: FoxType.label.copyWith(color: colors.text),
      ),
    );
  }
}

String _spoken(String label, String? note) =>
    note == null ? label : '$label $note';

/// A line of text to type, such as a name, under its label.
///
/// It only colours its edge when it is refused: the caller shows [error] in a
/// bad `FoxNote`, whose icon tells it without the colour.
class FoxTextField extends StatelessWidget {
  const FoxTextField({
    super.key,
    required this.controller,
    required this.label,
    this.focusNode,
    this.note,
    this.error,
    this.busy = false,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.done,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;

  /// Beside the label, lighter, such as «(اختياري)».
  final String? note;

  /// Why the text was refused, for a screen reader.
  final String? error;

  /// While what was typed is on its way: nothing changes.
  final bool busy;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;

  /// The keyboard's own button, «التالي» or «تم». The caller moves the focus.
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    OutlineInputBorder edge(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(FoxRadius.full),
      borderSide: BorderSide(color: color, width: width),
      // Else the text stands 4 further in than FoxPickField's.
      gapPadding: 0,
    );
    final bad = error != null;
    final refused = edge(colors.bad, FoxStroke.thick);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: FoxSpace.xs,
      children: [
        FoxFieldLabel(label, note: note),
        MergeSemantics(
          child: Semantics(
            label: _spoken(label, note),
            hint: error,
            validationResult: bad
                ? SemanticsValidationResult.invalid
                : SemanticsValidationResult.none,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: autofocus,
              readOnly: busy,
              canRequestFocus: !busy,
              autocorrect: false,
              keyboardType: keyboardType,
              textInputAction: textInputAction,
              autofillHints: autofillHints,
              onChanged: onChanged,
              // Given even when nobody listens, so the keyboard's button does
              // not move the focus by itself.
              onEditingComplete: () {},
              onSubmitted: onSubmitted,
              cursorColor: colors.pick,
              style: FoxType.strong.copyWith(color: colors.text),
              decoration: InputDecoration(
                filled: true,
                fillColor: colors.sunken,
                hoverColor: colors.sunken,
                constraints: const BoxConstraints(minHeight: FoxSize.touch),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: FoxSpace.xl,
                  vertical: FoxSpace.md,
                ),
                enabledBorder: bad
                    ? refused
                    : edge(colors.outline, FoxStroke.thin),
                // Material's own edge would be the orange.
                focusedBorder: bad
                    ? refused
                    : edge(colors.pick, FoxStroke.thick),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A field whose value is chosen elsewhere, such as a date in a sheet: it looks
/// like a [FoxTextField] and is a button.
class FoxPickField extends StatelessWidget {
  const FoxPickField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.glyph,
    required this.onPressed,
    this.note,
    this.value,
    this.error,
  });

  final String label;
  final String? note;

  /// What was chosen, or null: [placeholder] then says what to do.
  final String? value;
  final String placeholder;
  final FoxGlyph glyph;

  /// Why the value was refused, for a screen reader.
  final String? error;

  /// Null while it cannot be changed.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final bad = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: FoxSpace.xs,
      children: [
        FoxFieldLabel(label, note: note),
        FoxPress(
          label: _spoken(label, note),
          value: value ?? placeholder,
          error: error,
          onPressed: onPressed,
          child: Container(
            constraints: const BoxConstraints(minHeight: FoxSize.touch),
            padding: const EdgeInsets.symmetric(
              horizontal: FoxSpace.xl,
              vertical: FoxSpace.sm,
            ),
            decoration: BoxDecoration(
              color: colors.sunken,
              // A pill at its least height; a long value stays inside it.
              borderRadius: BorderRadius.circular(FoxRadius.lg),
              border: Border.all(
                color: bad ? colors.bad : colors.outline,
                width: bad ? FoxStroke.thick : FoxStroke.thin,
              ),
            ),
            child: Row(
              spacing: FoxSpace.sm,
              children: [
                Expanded(
                  child: Text(
                    value ?? placeholder,
                    style: value == null
                        ? FoxType.body.copyWith(color: colors.text2)
                        : FoxType.strong.copyWith(color: colors.text),
                  ),
                ),
                FoxIcon(glyph, color: colors.text),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
