import 'dart:async';
import 'dart:math' as math;

import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../account/addresses.dart';
import '../cart/cart_moves.dart';
import '../home/parts.dart';
import '../home/text_size.dart';
import 'checkout.dart';

/// The rest of a place that is not saved (CU §7.3, §7.4), under its card: two
/// fields, and a button for each of the others.
class AddressForm extends ConsumerStatefulWidget {
  const AddressForm({
    super.key,
    required this.wrong,
    required this.places,
    required this.shake,
    required this.onEdit,
  });

  /// What was refused and is not mended yet.
  final Set<FormProblem> wrong;

  /// Where each field is, so that the first wrong one can be shown.
  final Map<FormProblem, GlobalKey> places;

  /// Once the page came to the first wrong one, all of them shake.
  final Animation<double> shake;

  /// Once anything of it is changed.
  final VoidCallback onEdit;

  @override
  ConsumerState<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<AddressForm> {
  final _landmark = FocusNode();
  final _phone = FocusNode();

  @override
  void dispose() {
    _landmark.dispose();
    _phone.dispose();
    super.dispose();
  }

  CheckoutFormController get _controller =>
      ref.read(checkoutFormProvider.notifier);

  void _edit(CheckoutForm Function(CheckoutForm form) change) {
    widget.onEdit();
    _controller.update(change);
  }

  void _add(AddressPart part) {
    widget.onEdit();
    _controller.addPart(part);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final form = ref.watch(checkoutFormProvider);
    final gap = shortPhone(context) ? FoxSpace.md : FoxSpace.lg;
    String atLeast(String value, String asked) => switch (value.trim().length) {
      1 || 2 => l10n.customerLengthAtLeast3,
      > 100 => l10n.customerLengthUpTo(100),
      // Empty, or the server refuses it for a reason of its own.
      _ => asked,
    };
    final parts = form.parts;
    // Each opens and closes with the gap over it.
    Widget folds(bool open, Widget Function() field) => Folds(
      child: open
          ? Padding(
              padding: EdgeInsets.only(top: gap),
              child: field(),
            )
          : null,
    );
    return Container(
      padding: const EdgeInsets.all(FoxSpace.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(FoxRadius.lg),
        ),
        border: Border(
          left: _edge(colors),
          right: _edge(colors),
          bottom: _edge(colors),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field(
            FormProblem.street,
            'address-street',
            label: l10n.customerStreet,
            hint: l10n.customerStreetHint,
            value: form.street,
            error: atLeast(form.street, l10n.customerStreetRequired),
            onChanged: (v) => _edit((f) => f.copyWith(street: v)),
            next: _landmark,
          ),
          SizedBox(height: gap),
          _field(
            FormProblem.landmark,
            'address-landmark',
            label: l10n.customerLandmark,
            hint: l10n.customerLandmarkHint,
            value: form.landmark,
            error: atLeast(form.landmark, l10n.customerLandmarkRequired),
            onChanged: (v) => _edit((f) => f.copyWith(landmark: v)),
            focusNode: _landmark,
          ),
          folds(
            parts.contains(AddressPart.floor),
            () => _field(
              FormProblem.floor,
              'address-floor',
              label: l10n.customerFloor,
              optional: true,
              value: form.floor,
              error: l10n.customerLengthUpTo(100),
              onChanged: (v) => _edit((f) => f.copyWith(floor: v)),
            ),
          ),
          folds(
            parts.contains(AddressPart.recipient),
            () => _recipient(l10n, colors, form),
          ),
          folds(
            parts.contains(AddressPart.directions),
            () => _field(
              FormProblem.directions,
              'address-directions',
              label: l10n.customerDirections,
              hint: l10n.customerDirectionsHint,
              optional: true,
              value: form.directions,
              error: l10n.customerLengthUpTo(200),
              onChanged: (v) => _edit((f) => f.copyWith(directions: v)),
            ),
          ),
          folds(
            parts.length < AddressPart.values.length,
            () => Wrap(
              spacing: FoxSpace.sm,
              runSpacing: FoxSpace.sm,
              children: [
                for (final (part, key, label) in [
                  (AddressPart.floor, 'add-floor', l10n.customerFloor),
                  (
                    AddressPart.recipient,
                    'add-recipient',
                    l10n.customerOtherReceives,
                  ),
                  (
                    AddressPart.directions,
                    'add-directions',
                    l10n.customerDirections,
                  ),
                ])
                  if (!parts.contains(part))
                    FoxButton(
                      key: Key(key),
                      kind: FoxButtonKind.outline,
                      glyph: FoxGlyph.plus,
                      wide: false,
                      tight: true,
                      label: label,
                      onPressed: () => _add(part),
                    ),
              ],
            ),
          ),
          SizedBox(height: gap),
          FoxTick(
            key: const Key('address-save'),
            label: l10n.customerSaveAddress,
            ticked: form.save,
            onChanged: (save) => _edit((f) => f.copyWith(save: save)),
          ),
          folds(form.save, () => _names(l10n, form)),
          folds(
            form.save && form.label == AddressLabel.other,
            () => _field(
              FormProblem.customLabel,
              'address-custom-label',
              label: l10n.customerCustomLabelOwn,
              hint: l10n.customerCustomLabelHint,
              value: form.customLabel,
              error: form.customLabel.trim().isEmpty
                  ? l10n.customerCustomLabelRequired
                  : l10n.customerLengthUpTo(30),
              onChanged: (v) => _edit((f) => f.copyWith(customLabel: v)),
            ),
          ),
        ],
      ),
    );
  }

  /// The names, two in a row, or one where the longest has no room beside
  /// another.
  Widget _names(AppLocalizations l10n, CheckoutForm form) {
    final options = [
      (AddressLabel.home, l10n.customerLabelHome),
      (AddressLabel.work, l10n.customerLabelWork),
      (AddressLabel.family, l10n.customerLabelFamily),
      (AddressLabel.other, l10n.customerLabelOther),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final longest = [
          for (final (_, name) in options)
            textSize(context, name, FoxType.strong).width,
        ].reduce(math.max);
        final half = (box.maxWidth - FoxSpace.sm) / 2;
        return FoxChoice<AddressLabel>(
          label: l10n.customerCustomLabel,
          options: options,
          perRow: longest + FoxChoice.besideWord > half ? 1 : 2,
          glyph: (label) => addressGlyph((label: label.name, custom: null)),
          chosen: form.label,
          onChosen: (label) => _edit((f) => f.copyWith(label: label)),
        );
      },
    );
  }

  static BorderSide _edge(FoxColors colors) =>
      BorderSide(color: colors.line, width: FoxStroke.thin);

  Widget _recipient(
    AppLocalizations l10n,
    FoxColors colors,
    CheckoutForm form,
  ) {
    final name = form.recipientName.trim();
    return Container(
      padding: const EdgeInsets.only(top: FoxSpace.xs),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.divider, width: FoxStroke.thin),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: FoxSpace.md,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.customerOtherReceives,
                  style: FoxType.strong.copyWith(color: colors.text),
                ),
              ),
              FoxButton(
                key: const Key('remove-recipient'),
                kind: FoxButtonKind.quiet,
                wide: false,
                label: l10n.customerOtherReceivesRemove,
                onPressed: () {
                  widget.onEdit();
                  _controller.removeRecipient();
                },
              ),
            ],
          ),
          _field(
            FormProblem.recipientName,
            'address-recipient',
            label: l10n.customerRecipientName,
            value: form.recipientName,
            error: name.isEmpty
                ? l10n.customerRecipientRequired
                : l10n.customerRecipientInvalid,
            onChanged: (v) => _edit((f) => f.copyWith(recipientName: v)),
            next: _phone,
          ),
          KeyedSubtree(
            key: widget.places[FormProblem.contactPhone],
            child: _shakes(
              FormProblem.contactPhone,
              _RecipientPhone(
                key: widget.key,
                form: form,
                focusNode: _phone,
                error: widget.wrong.contains(FormProblem.contactPhone)
                    ? form.contactPhone.trim().isEmpty
                          ? l10n.customerContactPhoneRequired
                          : l10n.signInInvalidPhone
                    : null,
                onEdit: _edit,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shakes(FormProblem problem, Widget child) => Shakes(
    way: widget.shake,
    far: widget.wrong.contains(problem) ? wrongFieldShakes : 0,
    child: child,
  );

  Widget _field(
    FormProblem problem,
    String key, {
    required String label,
    required String value,
    required String? error,
    required ValueChanged<String> onChanged,
    String? hint,
    bool optional = false,
    FocusNode? focusNode,
    FocusNode? next,
  }) => KeyedSubtree(
    key: widget.places[problem],
    // The place moves the field into a new form: the form's own key makes it
    // read again what is written.
    child: _shakes(
      problem,
      _Field(
        key: widget.key,
        name: key,
        label: label,
        hint: hint,
        optional: optional,
        value: value,
        error: widget.wrong.contains(problem) ? error : null,
        onChanged: onChanged,
        focusNode: focusNode,
        next: next,
      ),
    ),
  );
}

/// A field that opens with what the form holds, and why it was refused.
class _Field extends StatefulWidget {
  const _Field({
    super.key,
    required this.name,
    required this.label,
    required this.hint,
    required this.optional,
    required this.value,
    required this.error,
    required this.onChanged,
    required this.focusNode,
    required this.next,
  });

  /// The key of the field itself.
  final String name;
  final String label;
  final String? hint;
  final bool optional;
  final String value;
  final String? error;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  /// Where «التالي» goes.
  final FocusNode? next;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  late final _text = TextEditingController(text: widget.value);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FoxTextField(
        key: Key(widget.name),
        controller: _text,
        focusNode: widget.focusNode,
        label: widget.label,
        note: widget.optional
            ? AppLocalizations.of(context).customerProfileOptional
            : null,
        hint: widget.hint,
        error: widget.error,
        textInputAction: widget.next == null
            ? TextInputAction.done
            : TextInputAction.next,
        onChanged: widget.onChanged,
        onSubmitted: (_) => switch (widget.next) {
          final next? => next.requestFocus(),
          null => FocusManager.instance.primaryFocus?.unfocus(),
        },
      ),
      _Why(widget.error),
    ],
  );
}

/// Why the field over it was refused.
class _Why extends StatelessWidget {
  const _Why(this.error);

  final String? error;

  @override
  Widget build(BuildContext context) => Folds(
    child: switch (error) {
      null => null,
      final error => Padding(
        padding: const EdgeInsets.only(top: FoxSpace.sm),
        child: FoxNote(error, tone: FoxNoteTone.bad),
      ),
    },
  );
}

/// The number of who receives the order: a Syrian or a Turkish mobile.
class _RecipientPhone extends StatefulWidget {
  const _RecipientPhone({
    super.key,
    required this.form,
    required this.focusNode,
    required this.error,
    required this.onEdit,
  });

  final CheckoutForm form;
  final FocusNode focusNode;
  final String? error;
  final void Function(CheckoutForm Function(CheckoutForm form) change) onEdit;

  @override
  State<_RecipientPhone> createState() => _RecipientPhoneState();
}

class _RecipientPhoneState extends State<_RecipientPhone> {
  late final _text = TextEditingController(text: widget.form.contactPhone);

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_left);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_left);
    _text.dispose();
    super.dispose();
  }

  /// A pasted number is whole at once; a typed one is tidied when it is left.
  void _type(String text) {
    final pasted = text.length - widget.form.contactPhone.length > 1;
    widget.onEdit((f) => f.copyWith(contactPhone: text));
    if (!pasted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tidy();
    });
  }

  void _left() {
    if (!widget.focusNode.hasFocus) _tidy();
  }

  /// A whole number leaves its 0 or its country's code behind, and the field
  /// shows its country.
  void _tidy() {
    final CheckoutForm(:contactPhone, :contactCountry, :contactE164) =
        widget.form;
    if (contactE164 == null) return;
    final reading = foxReadPhone(contactPhone, contactCountry);
    if (reading.national == contactPhone) return;
    _text.text = reading.national;
    widget.onEdit(
      (f) => f.copyWith(
        contactPhone: reading.national,
        contactCountry: reading.country,
      ),
    );
  }

  Future<void> _pickCountry() async {
    final l10n = AppLocalizations.of(context);
    final picked = await showFoxSheet<String>(
      context,
      title: l10n.countrySheetTitle,
      closeLabel: l10n.countrySheetClose,
      fill: false,
      builder: (context) => Column(
        children: [
          for (final country in contactCountries)
            FoxOption(
              label: foxCountryNames
                  .firstWhere((each) => each.iso == country)
                  .ar,
              chosen: country == widget.form.contactCountry,
              price: fromLeft('+${foxCallingCode(country)}'),
              onPressed: () => Navigator.of(context).pop(country),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    widget.onEdit((f) => f.copyWith(contactCountry: picked));
    widget.focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final CheckoutForm(:contactCountry, :contactE164) = widget.form;
    final code = foxCallingCode(contactCountry)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FoxFieldLabel(l10n.customerContactPhone),
        const SizedBox(height: FoxSpace.xs),
        FoxPhoneField(
          key: const Key('address-phone'),
          controller: _text,
          focusNode: widget.focusNode,
          label: l10n.customerContactPhone,
          callingCode: code,
          countryLabel: l10n.phoneCountryChip(
            foxCountryNames.firstWhere((c) => c.iso == contactCountry).ar,
            code,
          ),
          onCountry: () => unawaited(_pickCountry()),
          length: foxPhoneLength(contactCountry)!,
          thin: true,
          bad: widget.error != null,
          complete: contactE164 != null,
          onChanged: _type,
          onSubmitted: (_) => widget.focusNode.unfocus(),
        ),
        _Why(widget.error),
      ],
    );
  }
}
