import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'option.dart';
import 'press.dart';

/// A box to tick beside its text. The whole row is pressed.
///
/// As with `FoxTextField`, the caller shows [error] under it.
class FoxTick extends StatelessWidget {
  const FoxTick({
    super.key,
    required this.label,
    required this.ticked,
    required this.onChanged,
    this.error,
    this.busy = false,
  });

  final String label;
  final bool ticked;
  final ValueChanged<bool> onChanged;

  /// Why it must be ticked, for a screen reader.
  final String? error;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return FoxPress(
      label: label,
      checked: ticked,
      error: error,
      radius: FoxRadius.sm,
      onPressed: busy ? null : () => onChanged(!ticked),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: FoxSize.touch),
        child: Row(
          spacing: FoxSpace.sm,
          children: [
            OptionMark(chosen: ticked, several: true, bad: error != null),
            Expanded(
              child: Text(
                label,
                style: FoxType.label.copyWith(color: colors.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
