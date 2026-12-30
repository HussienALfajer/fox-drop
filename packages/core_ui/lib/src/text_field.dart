import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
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
    this.hint,
    this.error,
    this.busy = false,
    this.autofocus = false,
    this.latin = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.done,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
  });

  /// Capital letters read from the left, such as a discount code.
  final bool latin;

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;

  /// Beside the label, lighter, such as «(اختياري)».
  final String? note;

  /// An example, while nothing is typed.
  final String? hint;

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
              textDirection: latin ? TextDirection.ltr : null,
              textCapitalization: latin
                  ? TextCapitalization.characters
                  : TextCapitalization.none,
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
                // A long one in a large text takes more lines, never cut.
                hint: hint == null
                    ? null
                    : IgnorePointer(
                        child: Text(
                          hint!,
                          style: FoxType.body.copyWith(color: colors.text2),
                        ),
                      ),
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

/// A text of a few lines, such as a note, under its label. It starts two lines
/// high and grows with what is typed.
///
/// As with [FoxTextField], the caller shows [error] under it.
class FoxTextArea extends StatelessWidget {
  const FoxTextArea({
    super.key,
    required this.controller,
    required this.label,
    required this.maxLength,
    this.labelled = true,
    this.focusNode,
    this.note,
    this.hint,
    this.error,
    this.count,
    this.roomBelow = FoxSpace.xl,
    this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;

  /// Whether [label] stands over it: a screen reader hears it all the same.
  final bool labelled;

  /// How much stays in sight under the line that is written, over the keyboard:
  /// the rest of the field, and what is said under it.
  final double roomBelow;

  /// Beside the label, lighter, such as «(اختياري)».
  final String? note;

  /// An example, while nothing is typed.
  final String? hint;

  /// Why the text was refused, for a screen reader.
  final String? error;

  /// It takes no more, counted as the server counts, in UTF-16 units.
  final int maxLength;

  /// How much is left, under the field; the caller says when it matters.
  final String? count;
  final ValueChanged<String>? onChanged;

  static const _least = 2;
  static const _most = 5;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    OutlineInputBorder edge(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(FoxRadius.lg),
      borderSide: BorderSide(color: color, width: width),
      gapPadding: 0,
    );
    final bad = error != null;
    final refused = edge(colors.bad, FoxStroke.thick);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: FoxSpace.xs,
      children: [
        if (labelled) FoxFieldLabel(label, note: note),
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
              scrollPadding: EdgeInsets.fromLTRB(
                FoxSpace.xl,
                FoxSpace.xl,
                FoxSpace.xl,
                roomBelow,
              ),
              minLines: _least,
              maxLines: _most,
              // With «تم» in place of a new line.
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.deny('\n', replacementString: ' '),
                _Length(maxLength),
              ],
              onChanged: onChanged,
              cursorColor: colors.pick,
              style: FoxType.body.copyWith(color: colors.text),
              decoration: InputDecoration(
                filled: true,
                fillColor: colors.surface,
                hoverColor: colors.surface,
                hintText: hint,
                hintStyle: FoxType.body.copyWith(color: colors.text2),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: FoxSpace.lg,
                  vertical: FoxSpace.md,
                ),
                enabledBorder: bad
                    ? refused
                    : edge(colors.outline, FoxStroke.thin),
                focusedBorder: bad
                    ? refused
                    : edge(colors.pick, FoxStroke.thick),
              ),
            ),
          ),
        ),
        if (count case final count?)
          Semantics(
            liveRegion: true,
            child: Text(
              count,
              textAlign: TextAlign.end,
              style: FoxType.caption.copyWith(color: colors.text2),
            ),
          ),
      ],
    );
  }
}

/// Keeps a text within [most] UTF-16 units, and no character in halves. What is
/// just written is cut, never what stood after it.
class _Length extends TextInputFormatter {
  const _Length(this.most);

  final int most;

  /// Whether [text] is [old] with more at its cursor.
  static bool _adds(TextEditingValue old, String text) =>
      old.selection.isValid &&
      old.selection.isCollapsed &&
      text.startsWith(old.selection.textBefore(old.text)) &&
      text.endsWith(old.selection.textAfter(old.text));

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.length <= most) return newValue;
    final all = newValue.text;
    final at = newValue.selection.end;
    final after = at < 0 || all.length - at > most ? '' : all.substring(at);
    final written = after.isEmpty ? all : all.substring(0, at);
    final kept = StringBuffer();
    for (final character in written.characters) {
      if (kept.length + character.length + after.length > most) break;
      kept.write(character);
    }
    final text = '$kept$after';
    // A mark that finds no room would take the letter it joins with it.
    if (text.length < oldValue.text.length && _adds(oldValue, all)) {
      return oldValue;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: kept.length),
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
