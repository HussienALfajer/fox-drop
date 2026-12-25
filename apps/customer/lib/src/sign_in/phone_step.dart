import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'messages.dart';
import 'parts.dart';

/// The first step: why, the number, what is wrong with it, «إرسال الرمز»
/// (CU §5.2 item 1).
class PhoneStep extends StatelessWidget {
  const PhoneStep({
    super.key,
    required this.reason,
    required this.state,
    required this.controller,
    required this.focusNode,
    required this.fieldKey,
    required this.movedTo,
    required this.refusals,
    required this.gap,
    required this.onChanged,
    required this.onCountry,
    required this.onSend,
  });

  final String reason;
  final SignInState state;
  final TextEditingController controller;
  final FocusNode focusNode;

  /// Where the number leaves from when the code's step opens.
  final Key fieldKey;

  /// The country (ISO) the field moved to by itself, from the number's own
  /// calling code.
  final String? movedTo;

  /// Counts what was refused, for the shake.
  final int refusals;
  final double gap;
  final ValueChanged<String> onChanged;
  final VoidCallback onCountry;
  final VoidCallback onSend;

  static String _name(String iso) =>
      foxCountryNames.firstWhere((country) => country.iso == iso).ar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final reading = state.reading;
    final country = reading.country;
    final code = foxCallingCode(country)!;
    final refusal = state.refusal;
    final bad = state.problem != null || refusal != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        Semantics(
          header: true,
          child: Text(
            reason,
            style: FoxType.heading.copyWith(color: colors.text),
          ),
        ),
        SignInShake(
          times: refusals,
          child: FoxPhoneField(
            key: fieldKey,
            controller: controller,
            focusNode: focusNode,
            autofocus: true,
            label: l10n.signInPhoneLabel,
            callingCode: code,
            countryLabel: l10n.phoneCountryChip(_name(country), '+$code'),
            onCountry: onCountry,
            length: foxPhoneLength(country)!,
            bad: bad,
            complete: reading.e164 != null && !bad,
            busy: state.busy,
            onChanged: onChanged,
            onSubmitted: (_) => onSend(),
          ),
        ),
        if (state.problem != null)
          SignInNote(signInProblemText(l10n, state), tone: FoxNoteTone.bad)
        else if (refusal != null)
          SignInNote(
            signInRefusalText(l10n, refusal, checking: false),
            tone: FoxNoteTone.bad,
          )
        else if (movedTo case final iso?)
          SignInNote(
            l10n.phoneSwitchedCountry(_name(iso)),
            tone: FoxNoteTone.strong,
          )
        else
          SignInNote(
            l10n.signInPhoneHint,
            tone: state.busy ? FoxNoteTone.strong : FoxNoteTone.quiet,
          ),
        if (signInNeedsSupport(refusal)) const SignInSupport(),
        FoxButton(
          label: l10n.signInSendCode,
          busyLabel: state.busy ? l10n.signInSending : null,
          onPressed: onSend,
        ),
      ],
    );
  }
}
