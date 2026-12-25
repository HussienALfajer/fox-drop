import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_party.dart';
import 'auth_scope.dart';
import 'phone.dart' show westernDigits;
import 'phone_rules.dart';

enum SignInStep {
  phone,
  code,

  /// The session started; the screen says so before the app moves on.
  verified,
}

/// Where the sign-in stands (CU §5.2, RA §5.2, CA §4.9). Presentation reads
/// it; [SignInController] changes it.
class SignInState {
  const SignInState({
    required this.reading,
    this.step = SignInStep.phone,
    this.problem,
    this.phone,
    this.busy = false,
    this.refusal,
    this.resendAt,
    this.codeClosed = false,
    this.operationsCode = false,
  });

  final SignInStep step;

  /// What the phone field holds, read as it is typed (D.11b): the digits, the
  /// country, and what the number still lacks. A half-typed number lacks
  /// digits all along; [problem] says when to show it.
  final FoxPhoneReading reading;

  /// Why no code was asked for the number in [reading], shown until the next
  /// action; its `missing` and `prefix` are the reading's.
  final FoxPhoneProblem? problem;

  /// The number a code was asked for, in E.164.
  final String? phone;

  /// A call is on its way.
  final bool busy;

  /// The last refusal, shown until the next action.
  final AuthRefusal? refusal;

  /// When «إعادة الإرسال» becomes available; null when no code was sent.
  final DateTime? resendAt;

  /// The code's attempts are used up (`attempts_used`): it takes no more
  /// digits until a new code is sent.
  final bool codeClosed;

  /// The code screen opened from «لديّ رمز من العمليات»: no code was sent,
  /// the user types the emergency code operations gave (architecture §8.3.5).
  final bool operationsCode;

  /// The phone field's country (ISO): the starting one until the user picks
  /// another or types a number of another.
  String get country => reading.country;

  /// No code can be sent now: the captain and restaurant apps offer
  /// «لديّ رمز من العمليات».
  bool get unavailable => refusal?.error == 'unavailable';
}

/// The sign-in steps: the number, the code request, the code and the
/// sign-in. On success the session starts and the step is `verified`; the app
/// moves on from there.
class SignInController extends Notifier<SignInState> {
  SignInController(this._scope);

  final AuthScope _scope;

  /// The captain app's «انضم ككابتن» (CA §5.1): the code goes to a number
  /// without an account too, and its sign-in makes the applicant's account.
  bool _join = false;

  /// The country the typed text is read under: the starting one, the one
  /// picked, or the last asked number's. Not the last reading's: a few digits
  /// can be a whole number of another country on the way to a longer one.
  late String _picked;

  /// The phone field's text, for a country picked after it.
  late String _typed;

  /// The digits a country was picked for, as the field then shows them: they
  /// stay in it, even when they are a whole number of another country.
  String? _settled;

  /// The user typed or picked: the country no longer moves by itself.
  late bool _touched;

  @override
  SignInState build() {
    _touched = false;
    _typed = '';
    _settled = null;
    // The stored country and the city's arrive after the screen opens.
    ref.listen(_scope.startingCountry, (_, country) {
      if (_touched) return;
      _picked = country;
      state = SignInState(reading: foxReadPhone('', country));
    });
    _picked = ref.read(_scope.startingCountry);
    return SignInState(reading: foxReadPhone('', _picked));
  }

  bool get _phoneOpen => state.step == SignInStep.phone && !state.busy;

  /// Reads the field's text the same way as it is typed and as a code is
  /// asked for, so a code only goes to the number the state shows.
  FoxPhoneReading _read(String input) =>
      foxReadPhone(input, _picked, moves: foxCleanPhone(input) != _settled);

  /// The phone field changed: [input] is its whole text. The field takes
  /// nothing while a code is asked for.
  void typePhone(String input) {
    if (!_phoneOpen) return;
    _touched = true;
    _typed = input;
    state = SignInState(reading: _read(input));
  }

  /// A country picked from the list, for the digits typed so far: the field's
  /// text becomes the state's `reading.national`. A calling code typed with
  /// `+` or `00` goes, since the picked country replaces it; bare digits all
  /// stay, whatever country they were read as.
  void selectCountry(String country) {
    if (!_phoneOpen) return;
    _touched = true;
    _picked = country;
    final clean = foxCleanPhone(_typed);
    if (clean.startsWith('+') || clean.startsWith('00')) {
      _typed = state.reading.national;
    }
    final reading = foxReadPhone(_typed, country, moves: false);
    _settled = reading.national;
    state = SignInState(reading: reading);
  }

  /// Asks for a code for the number in the phone field, [input]; [join] is
  /// «انضم ككابتن» (CA §5.1), kept for «إعادة الإرسال».
  Future<void> requestCode(String input, {bool join = false}) async {
    if (state.busy || state.step == SignInStep.verified) return;
    _touched = true;
    _typed = input;
    _join = join;
    // Any country's mobile, read by the shared rules (D.11b): a number of
    // another country moves the field's country to it.
    final reading = _read(input);
    final phone = reading.e164;
    if (phone == null) {
      state = SignInState(reading: reading, problem: reading.problem);
      return;
    }
    if (reading.country != _picked) _settled = null;
    _picked = reading.country;
    state = SignInState(reading: reading);
    await _send(phone, step: SignInStep.phone);
  }

  /// «إعادة الإرسال» on the code step.
  Future<void> resend() async {
    final phone = state.phone;
    if (phone == null || state.step != SignInStep.code || state.busy) return;
    await _send(phone, step: SignInStep.code);
  }

  Future<void> _send(String phone, {required SignInStep step}) async {
    state = SignInState(
      step: step,
      reading: state.reading,
      phone: phone,
      busy: true,
      resendAt: state.resendAt,
      codeClosed: state.codeClosed,
    );
    final session = ref.read(_scope.session.notifier);
    try {
      final deviceId = await session.deviceId();
      final appCheckToken = await ref.read(_scope.appCheck)();
      final sent = await ref
          .read(_scope.party)
          .requestCode(
            phone: phone,
            deviceId: deviceId,
            appCheckToken: appCheckToken,
            join: _join,
          );
      if (!ref.mounted) return;
      state = SignInState(
        step: SignInStep.code,
        reading: state.reading,
        phone: phone,
        resendAt: _scope.clock().add(Duration(seconds: sent.resendAfterSec)),
      );
      unawaited(ref.read(_scope.lastCountry.notifier).use(state.country));
    } on Object catch (error) {
      if (!ref.mounted) return;
      // The secure store or the session may fail too; never stay busy.
      final refusal = error is AuthRefusal
          ? error
          : const AuthRefusal(AuthRefusal.failed);
      // A code is still open for this number, such as an emergency code from
      // operations, which a request never replaces: enter it.
      if (refusal.error == 'resend_wait') {
        state = SignInState(
          step: SignInStep.code,
          reading: state.reading,
          phone: phone,
          refusal: step == SignInStep.code ? refusal : null,
          resendAt: _scope.clock().add(
            Duration(seconds: refusal.retryAfterSec ?? 60),
          ),
          codeClosed: state.codeClosed,
        );
        return;
      }
      state = SignInState(
        step: step,
        reading: state.reading,
        phone: phone,
        refusal: refusal,
        resendAt: state.resendAt,
        codeClosed: state.codeClosed,
      );
    }
  }

  /// «لديّ رمز من العمليات»: the code step for the number entered, with no
  /// code sent (RA §5.2, CA §4.9).
  void useOperationsCode() {
    final phone = state.phone;
    if (phone == null || !_scope.offersOperationsCode) return;
    if (state.busy || state.step == SignInStep.verified) return;
    state = SignInState(
      step: SignInStep.code,
      reading: state.reading,
      phone: phone,
      operationsCode: true,
    );
  }

  /// Signs in with a 6-digit code; a closed code sends nothing.
  Future<void> submitCode(String input) async {
    final code = westernDigits(input);
    final phone = state.phone;
    if (state.step != SignInStep.code || state.busy || state.codeClosed) return;
    if (phone == null || code.length != 6) return;
    final operationsCode = state.operationsCode;
    state = SignInState(
      step: SignInStep.code,
      reading: state.reading,
      phone: phone,
      busy: true,
      resendAt: state.resendAt,
      operationsCode: operationsCode,
    );
    final session = ref.read(_scope.session.notifier);
    try {
      final (accountId, tokens) = await ref
          .read(_scope.party)
          .signIn(phone: phone, deviceId: await session.deviceId(), code: code);
      await session.start(accountId, tokens);
      if (!ref.mounted) return;
      state = SignInState(
        step: SignInStep.verified,
        reading: state.reading,
        phone: phone,
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      // The secure store or the session may fail too; never stay busy.
      final refusal = error is AuthRefusal
          ? error
          : const AuthRefusal(AuthRefusal.failed);
      state = SignInState(
        step: SignInStep.code,
        reading: state.reading,
        phone: phone,
        refusal: refusal,
        resendAt: state.resendAt,
        codeClosed: refusal.error == 'attempts_used',
        operationsCode: operationsCode,
      );
    }
  }

  /// «تعديل الرقم»: back to the number, kept as it was. Not while a call
  /// runs, whose answer would open the code step again.
  void editPhone() {
    if (state.busy || state.step == SignInStep.verified) return;
    state = SignInState(reading: state.reading);
  }
}
