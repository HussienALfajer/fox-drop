import 'dart:async';
import 'dart:math' as math;

import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth.dart';
import '../fox/fox.dart';
import '../fox/fox_scene.dart';
import '../profile/profile.dart';
import 'clipboard_code.dart';
import 'code_step.dart';
import 'hold.dart';
import 'messages.dart';
import 'order_pill.dart';
import 'phone_step.dart';
import 'reason.dart';
import 'scenery.dart';
import 'verified_step.dart';

/// The sign-in (CU §5.1, §5.2), as the owner approved it on 2026-12-25: the
/// fox over a card that holds the number, then the code, then the end, after
/// which the customer is back [from] where they came.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, required this.from, this.restaurant});

  /// A path of this app (the router lets no other through).
  final String from;

  /// The restaurant whose heart led here, for the title.
  final String? restaurant;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen>
    with WidgetsBindingObserver {
  /// How long the end stays: long enough to read two lines.
  static const _endStays = Duration(milliseconds: 2400);

  /// A number typed to its end rests this long before its 0 or its calling
  /// code goes: another digit may be on its way.
  static const _numberRests = Duration(milliseconds: 600);

  /// Below this height a phone is short.
  static const _short = 700.0;

  late final SignInHold _hold = ref.read(signInHoldProvider);
  late final SignInController _signIn = ref.read(customerAuth.signIn.notifier);

  final _number = TextEditingController();
  final _numberFocus = FocusNode();
  final _numberField = GlobalKey();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();

  Timer? _tidying;
  Timer? _clearing;
  Timer? _counting;
  Timer? _leaving;

  /// The number field's text before its last change: more than one digit at
  /// once was pasted.
  String _before = '';
  String? _movedTo;
  Rect? _numberFrom;

  /// Counts what was refused, for the shake and the fox's.
  int _refusals = 0;
  bool _typedOver = false;
  bool _checking = false;

  /// The last code sent to be checked: it is not offered from the clipboard.
  String? _tried;
  String? _copied;
  final _left = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _hold.take(this);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _hold.leave(this);
    WidgetsBinding.instance.removeObserver(this);
    for (final timer in [_tidying, _clearing, _counting, _leaving]) {
      timer?.cancel();
    }
    _number.dispose();
    _numberFocus.dispose();
    _code.dispose();
    _codeFocus.dispose();
    _left.dispose();
    super.dispose();
  }

  SignInState get _state => ref.read(customerAuth.signIn);

  // The number.

  void _typeNumber(String text) {
    _tidying?.cancel();
    _movedTo = null;
    final pasted = text.length - _before.length > 1;
    _before = text;
    _signIn.typePhone(text);
    final reading = _state.reading;
    // Digits with no `+` or `00` that are not longer than a number of the
    // picked country are on their way to one, even when they are already a
    // whole number of another: `50051234` before a Saudi's last digit.
    if (reading.switchedFrom case final picked?) {
      final clean = foxCleanPhone(text);
      final abroad = clean.startsWith('+') || clean.startsWith('00');
      if (!abroad && clean.length <= foxPhoneLength(picked)!) {
        _signIn.selectCountry(picked);
        return;
      }
    }
    if (reading.e164 == null || text == reading.national) return;
    pasted ? _tidyNumber() : _tidying = Timer(_numberRests, _tidyNumber);
  }

  /// The number is whole: the 0 or the calling code before it has done its
  /// work and leaves the field, which then shows what the state holds.
  void _tidyNumber() {
    _tidying?.cancel();
    final reading = _state.reading;
    if (_state.busy || reading.e164 == null) return;
    if (_number.text == reading.national) return;
    setState(() {
      _movedTo = reading.switchedFrom == null ? null : reading.country;
      _signIn.selectCountry(reading.country);
      _showNumber();
    });
  }

  /// Puts the state's number in the field.
  void _showNumber() {
    final national = _state.reading.national;
    _number.text = _before = national;
    _signIn.typePhone(national);
  }

  Future<void> _pickCountry() async {
    final l10n = AppLocalizations.of(context);
    _tidying?.cancel();
    final picked = await showFoxSheet<String>(
      context,
      title: l10n.countrySheetTitle,
      closeLabel: l10n.countrySheetClose,
      builder: (context) => FoxCountryPicker(
        countries: foxCountryNames,
        pinned: const ['SY', 'TR'],
        last: ref.read(customerAuth.lastCountry).value,
        selected: _state.country,
        searchHint: l10n.countrySearch,
        pinnedTitle: l10n.countryPinned,
        allTitle: l10n.countryAll,
        emptyText: l10n.countryNone,
        onPicked: (country) => Navigator.of(context).pop(country.iso),
      ),
    );
    if (!mounted) return;
    if (picked != null) {
      setState(() {
        _movedTo = null;
        _signIn.selectCountry(picked);
        _showNumber();
      });
    }
    _numberFocus.requestFocus();
  }

  void _send() {
    _tidyNumber();
    _checking = false;
    unawaited(_signIn.requestCode());
  }

  // The code.

  void _typeCode(String text) {
    _clearing?.cancel();
    setState(() => _typedOver = true);
    if (text.length == FoxCodeField.length) _check();
  }

  void _paste(String code) {
    _code.text = code;
    _typeCode(code);
  }

  void _check() {
    _checking = true;
    _tried = _code.text;
    _copied = null;
    unawaited(_signIn.submitCode(_code.text));
  }

  void _resend() {
    _checking = false;
    unawaited(_signIn.resend());
  }

  void _clearCode() {
    _clearing?.cancel();
    if (mounted) setState(_code.clear);
  }

  /// WhatsApp is another app: the code is looked for when the customer is back.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_lookForCode());
  }

  Future<void> _lookForCode() async {
    bool open() => _state.step == SignInStep.code && !_state.codeClosed;
    if (!open()) return;
    final code = await copiedSignInCode();
    if (!mounted || !open() || code == _tried) return;
    setState(() => _copied = code);
  }

  /// Counts down to the next «إعادة الإرسال».
  void _count() {
    final at = _state.resendAt;
    final wait = at?.difference(customerAuth.clock()).inMilliseconds ?? 0;
    final left = math.max(0, (wait / 1000).ceil());
    // The line and the fox change when the wait ends, not at each second.
    if ((left == 0) != (_left.value == 0)) setState(() {});
    _left.value = left;
    if (left == 0) {
      _counting?.cancel();
      _counting = null;
    } else {
      _counting ??= Timer.periodic(const Duration(seconds: 1), (_) => _count());
    }
  }

  // What the state brings.

  void _changed(SignInState? before, SignInState now) {
    final step = before?.step ?? SignInStep.phone;
    if (now.step == SignInStep.verified) {
      if (step != now.step) _end();
      return;
    }
    _count();
    final opened = step != now.step;
    final sent = now.resendAt != before?.resendAt && now.refusal == null;
    if (opened && now.step == SignInStep.phone) {
      _numberFocus.requestFocus();
    } else if (now.step == SignInStep.code && (opened || sent)) {
      _openCode(first: opened);
    }
    final refusal = now.refusal;
    if (now.problem == null && refusal == null) return;
    _typedOver = false;
    if (now.problem != null || _shown(now) != null) _refusals++;
    if (refusal == null) return;
    // Nothing to type: the keyboard gives its place to what can be done.
    if (signInNeedsSupport(refusal) ||
        _checking && !signInCodeIsDone(refusal)) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    if (!signInCodeIsDone(refusal)) return;
    // The digits stay a moment, so what was refused is seen.
    _clearing?.cancel();
    _clearing = Timer(FoxMotion.close, _clearCode);
  }

  /// A code is on its way to the number.
  void _openCode({required bool first}) {
    _clearing?.cancel();
    _tidying?.cancel();
    _code.clear();
    _copied = null;
    _typedOver = false;
    if (first) {
      final box = _numberField.currentContext?.findRenderObject();
      _numberFrom = box is RenderBox && box.attached
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
    }
    _codeFocus.requestFocus();
    // A closed field takes no focus until it is built open again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _codeFocus.requestFocus();
    });
    if (_left.value > 0) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          AppLocalizations.of(context).signInResendInSpoken(_left.value),
          Directionality.of(context),
        ),
      );
    }
  }

  /// The refusal to show. A wait before another code is no refusal to a
  /// customer: the button counts it.
  AuthRefusal? _shown(SignInState state) =>
      state.refusal?.error == 'resend_wait' ||
          (_typedOver && !state.codeClosed && state.step == SignInStep.code)
      ? null
      : state.refusal;

  // The end, and the ways out.

  void _end() {
    for (final timer in [_tidying, _clearing, _counting]) {
      timer?.cancel();
    }
    FocusManager.instance.primaryFocus?.unfocus();
    _leaving = Timer(_endStays, _leave);
  }

  /// Back to where the customer was, or on to «أكمل بياناتك» for a new
  /// account, which the router puts before any other place (CU §5.3). A
  /// profile that is not read yet goes back too: the router asks for the
  /// details once it is.
  void _leave() {
    _leaving?.cancel();
    // Something opened over the screen, such as a push: it goes first.
    if (ModalRoute.of(context)?.isCurrent != true) {
      _leaving = Timer(_endStays, _leave);
      return;
    }
    _hold.leave(this);
    final router = GoRouter.of(context);
    final completed = ref.read(profileProvider).value?.completed ?? true;
    final places = router.routerDelegate.currentConfiguration.matches;
    if (!completed || places.length < 2) {
      router.go(widget.from);
    } else if (places[places.length - 2].matchedLocation ==
        Uri.parse(widget.from).path) {
      router.pop();
    } else {
      unawaited(router.pushReplacement<void>(widget.from));
    }
  }

  void _close() {
    // A check on its way may still sign the customer in: the router then
    // finds no screen to wait for.
    _hold.leave(this);
    context.canPop() ? context.pop() : context.go('/');
  }

  /// The phone's own way back: from the code to its number, from the end on.
  void _back() {
    if (_state.step == SignInStep.verified) {
      _leave();
    } else {
      _signIn.editPhone();
    }
  }

  // The screen.

  FoxScene _scene(SignInState state, AuthRefusal? refusal) {
    if (state.step == SignInStep.verified) return FoxScene.numberVerified;
    if (refusal != null) return signInRefusalScene(refusal);
    if (state.step == SignInStep.phone) {
      return state.problem == null ? FoxScene.numberAsk : FoxScene.numberShort;
    }
    if (state.codeClosed) return FoxScene.codeAttemptsSpent;
    return _late(state) ? FoxScene.codeNotArrived : FoxScene.codeSent;
  }

  bool _late(SignInState state) =>
      !state.busy && _left.value == 0 && _code.text.isEmpty;

  Widget _step(SignInState state, AuthRefusal? refusal, {required double gap}) {
    switch (state.step) {
      case SignInStep.phone:
        return PhoneStep(
          key: const ValueKey(SignInStep.phone),
          reason: signInReason(
            AppLocalizations.of(context),
            widget.from,
            restaurant: widget.restaurant,
          ),
          state: state,
          controller: _number,
          focusNode: _numberFocus,
          fieldKey: _numberField,
          movedTo: _movedTo,
          refusals: _refusals,
          gap: gap,
          onChanged: _typeNumber,
          onCountry: () => unawaited(_pickCountry()),
          onSend: _send,
        );
      case SignInStep.code:
        final whole = _code.text.length == FoxCodeField.length;
        return CodeStep(
          key: const ValueKey(SignInStep.code),
          state: state,
          refusal: refusal,
          checking: _checking,
          late: _late(state),
          controller: _code,
          focusNode: _codeFocus,
          left: _left,
          copied: state.busy || state.codeClosed ? null : _copied,
          numberFrom: _numberFrom,
          refusals: _refusals,
          gap: gap,
          onChanged: _typeCode,
          onPaste: _paste,
          onRetry:
              _checking &&
                  whole &&
                  refusal != null &&
                  !signInCodeIsDone(refusal)
              ? _check
              : null,
          onResend: _resend,
          onEdit: _signIn.editPhone,
        );
      case SignInStep.verified:
        final l10n = AppLocalizations.of(context);
        final order = signInForOrder(widget.from);
        final completed = ref.watch(profileProvider).value?.completed;
        return VerifiedStep(
          key: const ValueKey(SignInStep.verified),
          next: switch (completed) {
            null => null,
            true when order => l10n.customerSignInReturnCheckout,
            true => l10n.customerSignInReturnBack,
            false when order => l10n.customerSignInNextDetails,
            false => l10n.customerSignInNextDetailsBack,
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(customerAuth.signIn, _changed);
    final state = ref.watch(customerAuth.signIn);
    final refusal = _shown(state);
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final media = MediaQuery.of(context);
    final small = media.size.height < _short;
    final end = state.step == SignInStep.verified;
    final pill = !small && !end && signInForOrder(widget.from);
    final numbers = state.step == SignInStep.phone;
    final gap = small ? FoxSpace.sm : FoxSpace.md;
    final bar = media.padding.top + FoxSpace.sm + FoxSize.touch + FoxSpace.sm;
    // The icons of the system's bars over the sky and the card.
    final icons = theme.brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return PopScope(
      canPop: numbers,
      onPopInvokedWithResult: (popped, _) => popped ? null : _back(),
      child: AnnotatedRegion(
        value: SystemUiOverlayStyle(
          statusBarColor: colors.tintSky.withValues(alpha: 0),
          statusBarIconBrightness: icons,
          statusBarBrightness: theme.brightness,
          systemNavigationBarColor: colors.surface,
          systemNavigationBarIconBrightness: icons,
        ),
        child: Scaffold(
          backgroundColor: colors.tintSky,
          body: LayoutBuilder(
            builder: (context, box) => Stack(
              children: [
                Column(
                  children: [
                    Expanded(
                      child: SignInScenery(
                        room: end
                            ? SceneryRoom.end
                            : media.viewInsets.bottom > 0
                            ? SceneryRoom.keyboard
                            : SceneryRoom.open,
                        small: small,
                        bar: end ? media.padding.top : bar,
                        wideBar: pill,
                        fox: Fox(
                          scene: _scene(state, refusal),
                          typed: numbers ? state.reading.national : _code.text,
                          of: numbers
                              ? foxPhoneLength(state.country)!
                              : FoxCodeField.length,
                          refusals: _refusals,
                        ),
                      ),
                    ),
                    _Card(
                      most: math.max(box.maxHeight - bar, box.maxHeight / 2),
                      small: small,
                      child: _step(state, refusal, gap: gap),
                    ),
                  ],
                ),
                if (!end)
                  PositionedDirectional(
                    top: media.padding.top + FoxSpace.sm,
                    start: FoxSpace.lg,
                    end: FoxSpace.lg,
                    child: Row(
                      spacing: FoxSpace.sm,
                      children: [
                        FoxRoundButton(
                          glyph: FoxGlyph.close,
                          label: AppLocalizations.of(context).signInClose,
                          onPressed: _close,
                        ),
                        if (pill) const Flexible(child: OrderPill()),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The surface that holds each step. It takes the step's height, up to [most],
/// and then scrolls; one step leaves as the next arrives in its place.
class _Card extends StatelessWidget {
  const _Card({required this.most, required this.small, required this.child});

  final double most;
  final bool small;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final still = MediaQuery.disableAnimationsOf(context);
    final above = small ? FoxSpace.lg : FoxSpace.xl;
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: double.infinity, maxHeight: most),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(FoxRadius.xl),
        ),
        child: AnimatedSize(
          duration: still ? Duration.zero : FoxMotion.close,
          curve: FoxMotion.out,
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              FoxSpace.lg,
              above,
              FoxSpace.lg,
              FoxSpace.lg + MediaQuery.paddingOf(context).bottom,
            ),
            child: AnimatedSwitcher(
              duration: still ? Duration.zero : FoxMotion.close,
              reverseDuration: still ? Duration.zero : FoxMotion.fade,
              switchInCurve: FoxMotion.out,
              layoutBuilder: (now, before) => Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final each in before)
                    PositionedDirectional(
                      top: 0,
                      start: 0,
                      end: 0,
                      child: IgnorePointer(
                        child: ExcludeSemantics(child: each),
                      ),
                    ),
                  SizedBox(width: double.infinity, child: now),
                ],
              ),
              transitionBuilder: (child, shown) => FadeTransition(
                opacity: shown,
                child: AnimatedBuilder(
                  animation: shown,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, FoxSpace.lg * (1 - shown.value)),
                    child: child,
                  ),
                  child: child,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
