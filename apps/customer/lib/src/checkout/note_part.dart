import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../cart/cart_moves.dart';
import '../content.dart';
import '../home/parts.dart';
import 'checkout.dart';

/// The note to the restaurant and the captain (CU §10.3 item 2): the ready ones
/// of Content, none while it is not read, and one that is written.
class NotePart extends ConsumerStatefulWidget {
  const NotePart({
    super.key,
    required this.wrong,
    required this.shake,
    required this.onLeft,
  });

  /// What was refused and is not mended yet.
  final Set<FormProblem> wrong;

  /// Once the page came here for it, what is wrong shakes.
  final Animation<double> shake;

  /// Once the written note is left.
  final VoidCallback onLeft;

  @override
  ConsumerState<NotePart> createState() => _NotePartState();
}

class _NotePartState extends ConsumerState<NotePart> {
  late final _text = TextEditingController(
    text: ref.read(checkoutFormProvider).note,
  );
  final _focus = FocusNode();
  late bool _writes = _text.text.isNotEmpty;

  /// Over this the ready ones stand in rows, all in sight.
  static const _large = 1.2;

  /// From here on it says how much is left.
  static const _few = 40;

  /// As between the pencil and its word on a line of the cart.
  static const _pencilGap = 5.0;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) widget.onLeft();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _write() {
    setState(() => _writes = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final ready = ref.watch(contentProvider).value?.orderNotes ?? const [];
    final form = ref.watch(checkoutFormProvider);
    final controller = ref.read(checkoutFormProvider.notifier);
    final room = noteRoom(ready, form);
    final typed = form.note.length;
    final left = room - typed;
    final tooLong = orderNote(ready, form).length > maxOrderNote;
    final error = tooLong
        ? l10n.customerNoteTooLong(maxOrderNote)
        : widget.wrong.contains(FormProblem.notePhone)
        ? l10n.customerNoPhoneInNote
        : null;
    final chips = [
      for (final note in ready)
        FoxChip(
          key: Key('note-${note.code}'),
          label: note.label,
          chosen: form.readyNotes.contains(note.code),
          onPressed: () => controller.toggleNote(note.code),
        ),
    ];
    const side = EdgeInsets.symmetric(horizontal: FoxSpace.lg);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: side,
          child: Folds(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: FoxSize.touch),
              // The button goes under a label that leaves it no room.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                // The label stays where it is when the button goes.
                runAlignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FoxFieldLabel(
                    l10n.customerOrderNote,
                    note: l10n.customerProfileOptional,
                  ),
                  if (!_writes)
                    FoxPress(
                      key: const Key('write-note'),
                      label: l10n.customerNoteWrite,
                      radius: FoxRadius.sm,
                      onPressed: _write,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: FoxSize.touch,
                          minHeight: FoxSize.touch,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: _pencilGap,
                          children: [
                            FoxIcon(
                              FoxGlyph.edit,
                              size: FoxSize.iconSm,
                              color: colors.text,
                            ),
                            Text(
                              l10n.customerNoteWrite,
                              style: FoxType.label.copyWith(color: colors.text),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (chips.isNotEmpty)
          if (MediaQuery.textScalerOf(context).scale(1) > _large)
            Padding(
              padding: side,
              child: Wrap(spacing: FoxSpace.sm, children: chips),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: side,
              child: Row(spacing: FoxSpace.sm, children: chips),
            ),
        Folds(
          child: !_writes
              ? null
              : Padding(
                  padding: side.copyWith(top: FoxSpace.xs),
                  child: Shakes(
                    way: widget.shake,
                    far: error == null ? 0 : wrongFieldShakes,
                    child: FoxTextArea(
                      key: const Key('order-note'),
                      controller: _text,
                      focusNode: _focus,
                      label: l10n.customerOrderNote,
                      labelled: false,
                      hint: l10n.customerOrderNoteHint,
                      // What stands there is never cut when a ready one takes its room.
                      maxLength: math.max(1, math.max(room, typed)),
                      error: error,
                      count: tooLong || left > _few
                          ? null
                          : left <= 0
                          ? l10n.customerNoteFull(maxOrderNote)
                          : l10n.customerNoteLeft(left),
                      onChanged: (note) =>
                          controller.update((f) => f.copyWith(note: note)),
                    ),
                  ),
                ),
        ),
        Folds(
          child: error == null
              ? null
              : Padding(
                  padding: side.copyWith(top: FoxSpace.sm),
                  child: BadNote(error),
                ),
        ),
      ],
    );
  }
}
