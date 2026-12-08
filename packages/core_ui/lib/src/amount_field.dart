import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'field_core.dart';
import 'fox_box_shape.dart';

/// The registry's «Amount field»: money typed by hand, one per screen (the
/// cash a captain takes from a customer), as a card in the buttons' shape
/// with a [caption], a large numeral, the [currency] and an optional
/// [helper] that the [error] message replaces (docs/design/06-components.md,
/// "Fields"). It takes Western digits only and gives the caller the text:
/// the caller turns it into integer minor units, never a float.
class FoxAmountField extends StatelessWidget {
  const FoxAmountField({
    super.key,
    required this.caption,
    required this.currency,
    this.placeholder,
    this.helper,
    this.error,
    this.controller,
    this.focusNode,
    this.statesController,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
  });

  final String caption;

  /// The currency's sign or code, after the amount.
  final String currency;

  /// Shown while empty, such as «0».
  final String? placeholder;
  final String? helper;

  /// The error message; not null puts the field in error.
  final String? error;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  /// Can force `focused` (the goldens do).
  final WidgetStatesController? statesController;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = foxColorsOf(context);
    return FoxFieldCore(
      controller: controller,
      focusNode: focusNode,
      statesController: statesController,
      enabled: enabled,
      placeholder: placeholder,
      style: FoxTextStyles.numeralLg.copyWith(color: colors.textPrimary),
      placeholderStyle: FoxTextStyles.numeralLg.copyWith(
        color: colors.textSecondary,
      ),
      // The large numeral's caret: 3 × 40 (06-components.md).
      cursorWidth: FoxStroke.strokeThick + FoxStroke.strokeThin,
      cursorHeight: FoxSize.size40,
      forceLine: false,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textInputAction: TextInputAction.done,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      builder: (context, state, editable, _) {
        final message = error ?? helper;
        return CustomPaint(
          painter: foxFieldPainter(context, state, error: error != null),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: FoxSpace.space20,
              vertical: FoxSpace.space16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: FoxSpace.space4,
              children: [
                Text(
                  caption,
                  style: FoxTextStyles.labelLg.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: FoxSize.size52),
                  child: Row(
                    spacing: FoxSpace.space8,
                    children: [
                      Flexible(child: editable),
                      Text(
                        currency,
                        style: FoxTextStyles.headingLg.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (message != null)
                  Text(
                    message,
                    style: FoxTextStyles.bodyMd.copyWith(
                      color: error != null
                          ? colors.textDanger
                          : colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
