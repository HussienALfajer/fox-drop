import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/item_choice.dart';
import '../home/parts.dart';

/// The note for the restaurant (CU §9.4), refused with a phone number in it
/// (Q25).
class ItemNote extends StatelessWidget {
  const ItemNote({
    super.key,
    required this.controller,
    required this.refused,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool refused;
  final ValueChanged<String> onChanged;

  /// What is left is said from here on.
  static const _few = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final left = maxItemNote - controller.text.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: FoxSpace.sm,
      children: [
        FoxTextArea(
          key: const Key('item-note'),
          controller: controller,
          label: l10n.customerItemNote,
          note: '(${l10n.fieldOptional})',
          hint: l10n.customerItemNoteHint,
          maxLength: maxItemNote,
          error: refused ? l10n.customerNoPhoneInNote : null,
          count: refused || left > _few
              ? null
              : left <= 0
              ? l10n.customerNoteFull(maxItemNote)
              : l10n.customerNoteLeft(left),
          onChanged: onChanged,
        ),
        if (refused) BadNote(l10n.customerNoPhoneInNote),
      ],
    );
  }
}
