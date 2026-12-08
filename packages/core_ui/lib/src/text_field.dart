import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'field_core.dart';
import 'fox_box_shape.dart';

/// The registry's `Lines` of «Text field».
enum FoxTextFieldLines {
  /// A 52 high box: a name, a phone number.
  single,

  /// A taller box that grows with the text: a note, an address.
  multi,
}

/// The registry's «Text field»: any typed text, with its [label] always
/// shown above the box (docs/design/06-components.md, "Fields"). An optional
/// [helper] under the box is replaced by the [error] message, which says
/// what to do and turns the outline red. Disabled when [enabled] is false.
class FoxTextField extends StatelessWidget {
  const FoxTextField({
    super.key,
    required this.label,
    this.placeholder,
    this.helper,
    this.error,
    this.lines = FoxTextFieldLines.single,
    this.controller,
    this.focusNode,
    this.statesController,
    this.enabled = true,
    this.keyboardType,
    this.inputFormatters,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final String? placeholder;

  /// Shown under the box when not null and there is no [error].
  final String? helper;

  /// The error message; not null puts the field in error.
  final String? error;
  final FoxTextFieldLines lines;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Can force `focused` (the goldens do).
  final WidgetStatesController? statesController;
  final bool enabled;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  // A multi-line box shows four lines of `body/lg` before it grows: 96 high.
  static const _multiLines = 4;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    final multi = lines == FoxTextFieldLines.multi;
    return FoxFieldCore(
      controller: controller,
      focusNode: focusNode,
      statesController: statesController,
      enabled: enabled,
      placeholder: placeholder,
      style: FoxTextStyles.titleSm.copyWith(color: colors.textPrimary),
      placeholderStyle: FoxTextStyles.bodyLg.copyWith(
        color: colors.textSecondary,
      ),
      cursorWidth: FoxStroke.strokeThick,
      cursorHeight: FoxSize.size20,
      minLines: multi ? _multiLines : null,
      maxLines: multi ? null : 1,
      keyboardType: keyboardType ?? (multi ? TextInputType.multiline : null),
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      builder: (context, state, editable, _) {
        final message = error ?? helper;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: FoxSpace.space6,
          children: [
            Text(
              label,
              style: FoxTextStyles.labelLg.copyWith(
                color: enabled ? colors.textPrimary : colors.textSecondary,
              ),
            ),
            CustomPaint(
              painter: foxFieldPainter(context, state, error: error != null),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: FoxSize.size52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: FoxSpace.space16,
                    vertical: FoxSpace.space12,
                  ),
                  child: Align(
                    alignment: multi
                        ? AlignmentDirectional.topStart
                        : AlignmentDirectional.centerStart,
                    heightFactor: 1,
                    child: editable,
                  ),
                ),
              ),
            ),
            if (message != null)
              Text(
                message,
                style: FoxTextStyles.bodySm.copyWith(
                  color: error != null
                      ? colors.textDanger
                      : colors.textSecondary,
                ),
              ),
          ],
        );
      },
    );
  }
}
