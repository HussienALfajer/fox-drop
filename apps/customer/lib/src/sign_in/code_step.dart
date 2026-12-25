import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'messages.dart';
import 'parts.dart';

/// The second step: where the code went, its six digits, which are checked by
/// themselves, and what to do when it is refused or late (CU §5.2 item 2).
class CodeStep extends StatelessWidget {
  const CodeStep({
    super.key,
    required this.state,
    required this.refusal,
    required this.checking,
    required this.late,
    required this.controller,
    required this.focusNode,
    required this.left,
    required this.copied,
    required this.numberFrom,
    required this.refusals,
    required this.gap,
    required this.onChanged,
    required this.onPaste,
    required this.onRetry,
    required this.onResend,
    required this.onEdit,
  });

  final SignInState state;

  /// The refusal to show; null once the customer typed over it.
  final AuthRefusal? refusal;

  /// The last thing asked was whether the code is right, not a new code.
  final bool checking;

  /// Another code can be asked for, and nothing is typed yet.
  final bool late;
  final TextEditingController controller;
  final FocusNode focusNode;

  /// The seconds before another code can be asked for.
  final ValueListenable<int> left;

  /// The code found on the clipboard.
  final String? copied;

  /// Where the number stood in its field, on the screen.
  final Rect? numberFrom;
  final int refusals;
  final double gap;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onPaste;

  /// Checks the same digits again, when what failed was not the code.
  final VoidCallback? onRetry;
  final VoidCallback onResend;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final refusal = this.refusal;
    final closed = state.codeClosed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: gap,
      children: [
        _Sent(state.reading, from: numberFrom),
        SignInShake(
          times: refusals,
          child: FoxCodeField(
            controller: controller,
            focusNode: focusNode,
            label: l10n.signInCodeLabel,
            state: closed
                ? FoxCodeState.closed
                : state.busy
                ? FoxCodeState.busy
                : refusal != null && signInCodeIsDone(refusal)
                ? FoxCodeState.bad
                : FoxCodeState.open,
            onChanged: onChanged,
          ),
        ),
        if (closed)
          SignInNote(signInClosedText(l10n, refusal), tone: FoxNoteTone.bad)
        else if (state.busy && checking)
          SignInNote(l10n.signInStatusChecking, tone: FoxNoteTone.strong)
        else if (refusal != null)
          SignInNote(
            signInRefusalText(l10n, refusal, checking: checking),
            tone: FoxNoteTone.bad,
          )
        // The line keeps its place, unless «لصق الرمز» takes it.
        else if (late || copied == null)
          SignInNote(late ? l10n.signInStatusLate : ''),
        if (signInNeedsSupport(refusal)) const SignInSupport(),
        if (onRetry case final onRetry?)
          FoxButton(
            label: l10n.signInRetryCheck,
            kind: FoxButtonKind.second,
            glyph: FoxGlyph.refresh,
            onPressed: onRetry,
          )
        else if (copied case final code?)
          FoxButton(
            label: l10n.signInPasteCode(code),
            kind: FoxButtonKind.second,
            onPressed: () => onPaste(code),
          ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: FoxSpace.sm,
          children: [
            ValueListenableBuilder(
              valueListenable: left,
              builder: (context, left, _) => FoxButton(
                label: left > 0 ? l10n.signInResendIn(left) : l10n.signInResend,
                kind: FoxButtonKind.second,
                glyph: left > 0 ? null : FoxGlyph.refresh,
                busyLabel: state.busy && !checking ? l10n.signInSending : null,
                wide: false,
                onPressed: left > 0 || state.busy ? null : onResend,
              ),
            ),
            FoxButton(
              label: l10n.signInEditPhone,
              kind: FoxButtonKind.quiet,
              wide: false,
              onPressed: state.busy ? null : onEdit,
            ),
          ],
        ),
      ],
    );
  }
}

/// «أرسلنا الرمز إلى واتساب على الرقم …», the number in one piece and left to
/// right.
class _Sent extends StatelessWidget {
  const _Sent(this.reading, {required this.from});

  final FoxPhoneReading reading;
  final Rect? from;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final style = FoxType.heading.copyWith(color: colors.text);
    final number = '+${foxCallingCode(reading.country)} ${reading.grouped}';
    final sentence = l10n.signInCodeSent(number);
    final at = sentence.indexOf(number);
    return Semantics(
      header: true,
      label: sentence,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: sentence.substring(0, at)),
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: _Carried(
                from: from,
                child: Text(
                  number,
                  textDirection: TextDirection.ltr,
                  // The sentence around it has grown with the system's text.
                  textScaler: TextScaler.noScaling,
                  style: style,
                ),
              ),
            ),
            TextSpan(text: sentence.substring(at + number.length)),
          ],
        ),
        style: style,
      ),
    );
  }
}

/// The number leaves its field and takes its place in the sentence, once.
class _Carried extends StatefulWidget {
  const _Carried({required this.from, required this.child});

  final Rect? from;
  final Widget child;

  @override
  State<_Carried> createState() => _CarriedState();
}

class _CarriedState extends State<_Carried>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController.unbounded(vsync: this, value: 1);
  Offset _away = Offset.zero;

  @override
  void initState() {
    super.initState();
    final from = widget.from;
    if (from == null) return;
    // Where it stands is known once it is laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
      final box = context.findRenderObject()! as RenderBox;
      final here = box.localToGlobal(Offset.zero) & box.size;
      setState(() => _away = from.center - here.center);
      _clock.animateWith(SpringSimulation(FoxMotion.sheet, 0, 1, 0));
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    builder: (context, child) =>
        Transform.translate(offset: _away * (1 - _clock.value), child: child),
    child: widget.child,
  );
}
