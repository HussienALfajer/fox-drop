import 'package:material_ui/material_ui.dart';

import 'digit_entry.dart';
import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

/// The phone number's field: the country's calling code, the digits as they
/// are typed, a dot for each one still missing, and a tick when it is whole.
/// It reads left to right in an Arabic page.
///
/// It shows [controller]'s text as it is. The caller reads the number, moves to
/// another country or drops a leading 0 by changing the text and the values.
class FoxPhoneField extends StatefulWidget {
  const FoxPhoneField({
    super.key,
    required this.controller,
    required this.label,
    required this.callingCode,
    required this.countryLabel,
    required this.onCountry,
    required this.length,
    this.focusNode,
    this.autofocus = false,
    this.thin = false,
    this.bad = false,
    this.complete = false,
    this.busy = false,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;

  /// What a screen reader calls the field.
  final String label;

  /// Without its plus, such as `963`.
  final String callingCode;

  /// What a screen reader says of the country's button.
  final String countryLabel;
  final VoidCallback onCountry;

  /// How many digits a whole number of this country has, without a leading 0.
  final int length;

  /// Whether its edge is thin until it is typed in, as the fields beside it. On
  /// a page of its own it is what the page is about, and always strong.
  final bool thin;

  /// Whether the number was refused. It only colours the edge, so the caller
  /// says why in a bad [FoxNote], whose icon tells it without the colour.
  final bool bad;

  /// Whether the number is whole and right.
  final bool complete;

  /// While the number is on its way: nothing changes, and the keyboard stays.
  final bool busy;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// The place of a digit still missing.
  @visibleForTesting
  static const missingKey = ValueKey('missing');

  // The longest number (15), with 00 before it and room to say it is too long.
  static const _most = 18;

  @override
  State<FoxPhoneField> createState() => _FoxPhoneFieldState();
}

class _FoxPhoneFieldState extends State<FoxPhoneField> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final FoxPhoneField(
      :controller,
      :focusNode,
      :label,
      :callingCode,
      :countryLabel,
      :onCountry,
      :length,
      :autofocus,
      :bad,
      :complete,
      :busy,
      :onChanged,
      :onSubmitted,
    ) = widget;
    final colors = Theme.of(context).extension<FoxColors>()!;
    final thin = widget.thin && !_focused && !bad;
    final edge = thin ? FoxStroke.thin : FoxStroke.thick;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedContainer(
        duration: FoxMotion.fade,
        constraints: const BoxConstraints(minHeight: FoxSize.main),
        // With its edge it is always the same, so nothing moves.
        padding: EdgeInsets.all(FoxSpace.xs + 2 * FoxStroke.thick - edge),
        decoration: BoxDecoration(
          color: colors.sunken,
          borderRadius: BorderRadius.circular(FoxRadius.full),
          border: Border.all(
            color: bad
                ? colors.bad
                : thin
                ? colors.outline
                : colors.pick,
            width: edge,
          ),
        ),
        child: Row(
          children: [
            _Country(
              callingCode,
              label: countryLabel,
              onPressed: busy ? null : onCountry,
            ),
            const SizedBox(width: FoxSpace.md),
            Expanded(
              child: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                onFocusChange: (focused) => setState(() => _focused = focused),
                child: DigitEntry(
                  controller: controller,
                  focusNode: focusNode,
                  label: label,
                  maxLength: FoxPhoneField._most,
                  wholeLength: length,
                  plus: true,
                  autofocus: autofocus,
                  busy: busy,
                  bad: bad,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  builder: (context, text, {required focused}) => Row(
                    children: [
                      Expanded(
                        child: _Number(text, length: length, focused: focused),
                      ),
                      _Tick(shown: complete),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Country extends StatelessWidget {
  const _Country(this.code, {required this.label, required this.onPressed});

  final String code;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return FoxPress(
      label: label,
      onPressed: onPressed,
      child: Container(
        constraints: const BoxConstraints(minHeight: FoxSize.touch),
        padding: const EdgeInsets.symmetric(horizontal: FoxSpace.md),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(FoxRadius.full),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: FoxSpace.xs,
          children: [
            // It keeps its size when the system's text grows: the line is full,
            // and the digits, which must be checked, would pay for it.
            Text(
              '+$code',
              textScaler: TextScaler.noScaling,
              style: FoxType.name.copyWith(color: colors.text),
            ),
            FoxIcon(
              FoxGlyph.chevronDown,
              size: FoxSize.iconSm,
              color: colors.text,
            ),
          ],
        ),
      ),
    );
  }
}

/// The digits and the places after them, made smaller together when the line
/// has no room: a long number, a small phone, a large system font.
class _Number extends StatelessWidget {
  const _Number(this.text, {required this.length, required this.focused});

  final String text;
  final int length;
  final bool focused;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final style = FoxType.title.copyWith(color: colors.text);
    // `+` and `00` open a number of any country: how long it is, is not known.
    final abroad = text.startsWith('+') || text.startsWith('00');
    final lead = !abroad && text.startsWith('0') ? 1 : 0;
    final typed = text.length - lead;
    final places = abroad || typed > length ? typed : length;
    final starts = abroad ? const <int>{} : _groupStarts(places);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        children: [
          for (var i = 0; i < places + lead; i++) ...[
            if (i > lead && starts.contains(i - lead))
              const SizedBox(width: FoxSpace.sm),
            _Place(
              key: ValueKey(i),
              digit: i < text.length ? text[i] : null,
              caret: focused && i == text.length,
              style: style,
            ),
          ],
          // It keeps its place when the number is whole, so nothing moves.
          SizedBox(
            width: FoxStroke.thick,
            child: focused && text.length >= places + lead
                ? const DigitCaret()
                : null,
          ),
        ],
      ),
    );
  }

  /// Threes, and the rest as one group once four or fewer remain.
  static Set<int> _groupStarts(int places) => {
    for (var at = 3; places - at + 3 > 4; at += 3) at,
  };
}

class _Place extends StatelessWidget {
  const _Place({
    super.key,
    required this.digit,
    required this.caret,
    required this.style,
  });

  final String? digit;
  final bool caret;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final digit = this.digit;
    final scaler = MediaQuery.textScalerOf(context);
    return Container(
      // As wide as the widest digit, so a dot gives its place to a digit.
      width: scaler.scale(style.fontSize! * 0.7),
      height: scaler.scale(style.fontSize! * style.height!),
      alignment: Alignment.center,
      child: digit != null
          // Never broken, whatever the font.
          ? OverflowBox(
              maxWidth: double.infinity,
              child: DigitGlyph(digit, style: style),
            )
          : Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  key: FoxPhoneField.missingKey,
                  width: FoxSpace.xs,
                  height: FoxSpace.xs,
                  decoration: BoxDecoration(
                    color: colors.outline,
                    shape: BoxShape.circle,
                  ),
                ),
                if (caret)
                  const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DigitCaret(),
                  ),
              ],
            ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.shown});

  final bool shown;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : FoxMotion.swap;
    // smooth: one small tick.
    return AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: duration,
      child: AnimatedScale(
        scale: shown ? 1 : 0.4,
        duration: duration,
        curve: Curves.easeOutBack,
        child: Container(
          width: FoxSpace.xxl,
          height: FoxSpace.xxl,
          margin: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: colors.ok, shape: BoxShape.circle),
          child: FoxIcon(
            FoxGlyph.check,
            size: FoxSize.iconSm,
            color: colors.surface,
          ),
        ),
      ),
    );
  }
}
