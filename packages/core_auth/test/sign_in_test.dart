import 'dart:async';

import 'package:core_auth/core_auth.dart';
import 'package:core_storage/core_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:core_auth/testing.dart';

final _now = DateTime.utc(2026, 11, 7, 12);
const _code = '/v1/captain/auth/code';
const _signIn = '/v1/captain/auth/sign-in';

/// A secure store that can stop taking values.
class _Store extends MemorySecureStore {
  bool full = false;

  @override
  Future<void> write(String key, String value) =>
      full ? Future.error(StateError('full')) : super.write(key, value);
}

class _Harness {
  _Harness({bool operations = true, AppCheckToken? appCheck}) {
    scope = AuthScope(
      party: (ref) => CaptainAuth(server.client()),
      offersOperationsCode: operations,
      clock: () => _now,
    );
    container = appContainer(
      overrides: [
        scope.store.overrideWithValue(store),
        scope.device.overrideWithValue(MemoryDeviceStore()),
        if (appCheck != null) scope.appCheck.overrideWithValue(appCheck),
      ],
    );
    // Keeps the auto-disposed controller alive between reads.
    container.listen(scope.signIn, (previous, next) {});
  }

  final server = FakeServer();
  final store = _Store();
  late final AuthScope scope;
  late final ProviderContainer container;

  SignInController get controller => container.read(scope.signIn.notifier);

  SignInState get state => container.read(scope.signIn);

  /// Types [number] in the phone field, then asks for its code.
  Future<void> ask(String number, {bool join = false}) {
    controller.typePhone(number);
    return controller.requestCode(join: join);
  }
}

Map<String, Object?> _sent() => {
  'channel': 'whatsapp',
  'resendAfterSec': 60,
  'expiresAt': _now.add(const Duration(minutes: 5)).toIso8601String(),
};

void main() {
  test('refuses a number that is not a mobile, without a request', () async {
    final h = _Harness();
    addTearDown(h.container.dispose);
    await h.ask('12345');
    expect(h.state.problem, FoxPhoneProblem.missingDigits);
    expect(h.state.step, SignInStep.phone);
    expect(h.state.busy, isFalse);
    expect(h.server.requests, isEmpty);
  });

  // Slice D.16a: the number as it is typed, and what is wrong with it.
  group('the number', () {
    test('is read as it is typed, with no problem shown yet', () {
      final h = _Harness();
      addTearDown(h.container.dispose);
      expect(h.state.reading.national, isEmpty);
      expect(h.state.problem, isNull);
      h.controller.typePhone('0944 12');
      expect(h.state.reading.national, '94412');
      expect(h.state.reading.missing, 4);
      expect(h.state.reading.e164, isNull);
      expect(h.state.problem, isNull);
      h.controller.typePhone('٠٩٤٤١٢٣٤٥٦');
      expect(h.state.reading.e164, '+963944123456');
      expect(h.server.requests, isEmpty);
    });

    for (final (typed, problem) in [
      ('', FoxPhoneProblem.empty),
      ('944 123', FoxPhoneProblem.missingDigits),
      ('0944 123 4567', FoxPhoneProblem.tooLong),
      ('011 234 5678', FoxPhoneProblem.landline),
      ('0844 123 456', FoxPhoneProblem.notMobilePrefix),
      ('+999 123 456', FoxPhoneProblem.unknownCode),
    ]) {
      test('refused as ${problem.name}: shown until it changes', () async {
        final h = _Harness();
        addTearDown(h.container.dispose);
        await h.ask(typed);
        expect(h.state.problem, problem);
        expect(h.state.reading.problem, problem);
        expect(h.state.step, SignInStep.phone);
        expect(h.state.busy, isFalse);
        expect(h.server.requests, isEmpty);
        h.controller.typePhone('09');
        expect(h.state.problem, isNull);
      });
    }

    test('says what misses, and what a mobile starts with', () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      await h.ask('944123');
      expect(h.state.reading.missing, 3);
      await h.ask('0844123456');
      expect(h.state.reading.prefix, '9');
    });

    test('of another country moves the country, and back', () {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.controller.typePhone('+90 532');
      expect(h.state.country, 'TR');
      expect(h.state.reading.switchedFrom, 'SY');
      h.controller.typePhone('+90 532 1');
      expect(h.state.country, 'TR');
      expect(h.state.reading.switchedFrom, 'SY');
      h.controller.typePhone('');
      expect(h.state.country, 'SY');
    });

    test('that passes through a short foreign one keeps its country', () {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.controller.selectCountry('SA');
      // A Saudi mobile whose first eight digits are a whole Falklands number.
      const digits = '500512345';
      expect(foxReadPhone('50051234', 'SA').country, 'FK');
      for (var length = 1; length <= digits.length; length++) {
        h.controller.typePhone(digits.substring(0, length));
      }
      expect(h.state.country, 'SA');
      expect(h.state.reading.e164, '+966500512345');
    });

    test('keeps its digits under a country picked after them', () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [FakeAnswer(200, _sent())]);
      h.controller.typePhone('+963 532 123 4567');
      h.controller.selectCountry('TR');
      expect(h.state.country, 'TR');
      expect(h.state.reading.national, '5321234567');
      expect(h.state.reading.e164, '+905321234567');
      await h.controller.requestCode();
      expect(h.state.phone, '+905321234567');
    });

    // D.16a's review: bare digits read as another country's number had lost
    // that country's code when the right one was picked.
    for (final (typed, readAs, picked, national, e164) in [
      ('15123456789', 'US', 'DE', '15123456789', '+4915123456789'),
      ('1520 3456789', 'US', 'DE', '15203456789', '+4915203456789'),
      ('50051234', 'FK', 'SA', '50051234', null),
    ]) {
      test('$typed keeps every digit under $picked, picked after it', () {
        final h = _Harness();
        addTearDown(h.container.dispose);
        h.controller.typePhone(typed);
        expect(h.state.country, readAs);
        h.controller.selectCountry(picked);
        expect(h.state.country, picked);
        expect(h.state.reading.national, national);
        expect(h.state.reading.e164, e164);
        // And under another one picked by mistake in between.
        h.controller.selectCountry('LB');
        h.controller.selectCountry(picked);
        expect(h.state.reading.national, national);
      });
    }

    // D.16a's second review: the state showed the picked country while the
    // request read the same digits as another country's whole number.
    for (final (typed, picked, problem) in [
      ('50051234', 'SA', FoxPhoneProblem.missingDigits),
      ('79123456789', 'GB', FoxPhoneProblem.tooLong),
    ]) {
      test('$typed asks no other country once $picked is picked', () async {
        final h = _Harness();
        addTearDown(h.container.dispose);
        h.server.on(_code, [FakeAnswer(200, _sent())]);
        h.controller.typePhone(typed);
        h.controller.selectCountry(picked);
        final shown = h.state.reading.national;
        // The field reports the text the screen sets after a pick.
        h.controller.typePhone(shown);
        expect(h.state.country, picked);
        await h.controller.requestCode();
        expect(h.state.country, picked);
        expect(h.state.problem, problem);
        expect(h.state.step, SignInStep.phone);
        expect(h.server.requests, isEmpty);
      });
    }

    // D.16a's security review: a code goes to the number shown, never to
    // another reading of the text that was pasted.
    for (final picked in ['FR', 'GB', 'ES', 'SY']) {
      test('a malformed paste, then $picked: the number shown is the one asked '
          'for', () async {
        final h = _Harness();
        addTearDown(h.container.dispose);
        h.server.on(_code, [FakeAnswer(200, _sent())]);
        h.controller.typePhone('+34 0044 7402 234567');
        h.controller.selectCountry(picked);
        final shown = h.state.reading;
        await h.controller.requestCode();
        final asked = h.server.to(_code);
        expect(h.state.reading.national, shown.national);
        expect(h.state.reading.country, shown.country);
        expect(
          [for (final each in asked) (each.data as Map)['phone']],
          [?shown.e164],
        );
      });
    }

    test('typed anew after a pick may be another country\'s again', () {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.controller.typePhone('50051234');
      h.controller.selectCountry('SA');
      h.controller.typePhone('+50051234');
      expect(h.state.country, 'FK');
      h.controller.typePhone('905321234567');
      expect(h.state.country, 'TR');
    });

    test('changed after a refusal hides the refusal', () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [
        const FakeAnswer(400, {'error': 'not_on_whatsapp'}),
      ]);
      await h.ask('0944123456');
      expect(h.state.refusal, isNotNull);
      h.controller.typePhone('094412345');
      expect(h.state.refusal, isNull);
      expect(h.state.phone, isNull);
    });

    test('typed while the code is asked for never ends the wait', () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [FakeAnswer(200, _sent())]);
      h.server.gate = Completer<void>();
      final asking = h.ask('0944123456');
      h.controller.typePhone('094412345');
      h.controller.selectCountry('TR');
      expect(h.state.busy, isTrue);
      // A second tap asks for nothing more.
      await h.controller.requestCode();
      h.server.gate!.complete();
      await asking;
      expect(h.server.to(_code), hasLength(1));
      expect(h.state.step, SignInStep.code);
      expect(h.state.phone, '+963944123456');
      expect(h.state.busy, isFalse);
    });

    test('stays after «تعديل الرقم»', () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [FakeAnswer(200, _sent())]);
      await h.ask('+90 532 123 4567');
      h.controller.editPhone();
      expect(h.state.step, SignInStep.phone);
      expect(h.state.country, 'TR');
      expect(h.state.reading.national, '5321234567');
      expect(h.state.phone, isNull);
    });
  });

  group('the code’s last attempt (attempts_used)', () {
    const used = FakeAnswer(400, {'error': 'attempts_used', 'attemptsLeft': 0});

    Future<_Harness> closed() async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [FakeAnswer(200, _sent())]);
      h.server.on(_signIn, [
        const FakeAnswer(400, {'error': 'wrong_code', 'attemptsLeft': 1}),
        used,
      ]);
      await h.ask('0944123456');
      await h.controller.submitCode('000000');
      expect(h.state.codeClosed, isFalse);
      await h.controller.submitCode('000001');
      expect(h.state.refusal?.error, 'attempts_used');
      expect(h.state.codeClosed, isTrue);
      expect(h.state.step, SignInStep.code);
      return h;
    }

    test('closes the code: no other is sent to the server', () async {
      final h = await closed();
      await h.controller.submitCode('123456');
      expect(h.server.to(_signIn), hasLength(2));
      expect(h.state.codeClosed, isTrue);
      expect(h.state.busy, isFalse);
    });

    test('stays closed while a new code is refused, opens with one', () async {
      final h = await closed();
      h.server.on(_code, [
        const FakeAnswer(429, {'error': 'resend_wait', 'retryAfterSec': 20}),
        const FakeAnswer(429, {'error': 'hourly_limit', 'retryAfterSec': 900}),
        FakeAnswer(200, _sent()),
      ]);
      for (final error in ['resend_wait', 'hourly_limit']) {
        await h.controller.resend();
        expect(h.state.refusal?.error, error);
        expect(h.state.codeClosed, isTrue);
        expect(h.state.step, SignInStep.code);
      }
      await h.controller.resend();
      expect(h.state.codeClosed, isFalse);
      expect(h.state.refusal, isNull);
      await h.controller.submitCode('123456');
      expect(h.server.to(_signIn), hasLength(3));
    });

    test('opens for a code from operations', () async {
      final h = await closed();
      h.server.on(_code, [
        const FakeAnswer(503, {'error': 'unavailable'}),
      ]);
      await h.controller.resend();
      expect(h.state.codeClosed, isTrue);
      h.controller.useOperationsCode();
      expect(h.state.codeClosed, isFalse);
      expect(h.state.operationsCode, isTrue);
    });
  });

  group('no refusal leaves the state busy', () {
    for (final (status, error) in [
      (429, 'hourly_limit'),
      (429, 'daily_limit'),
      (429, 'ip_limit'),
      (429, 'abroad_limit'),
      (403, 'app_check_failed'),
      (400, 'not_on_whatsapp'),
      (503, 'unavailable'),
    ]) {
      test('$error, at the number and at the resend', () async {
        final h = _Harness();
        addTearDown(h.container.dispose);
        final refused = FakeAnswer(status, {
          'error': error,
          if (status == 429) 'retryAfterSec': 1800,
        });
        h.server.on(_code, [refused, FakeAnswer(200, _sent()), refused]);
        await h.ask('+49 151 23456789');
        expect(h.state.busy, isFalse);
        expect(h.state.step, SignInStep.phone);
        expect(h.state.refusal?.error, error);
        expect(h.state.refusal?.retryAfterSec, status == 429 ? 1800 : isNull);
        await h.ask('+49 151 23456789');
        expect(h.state.step, SignInStep.code);
        await h.controller.resend();
        expect(h.state.busy, isFalse);
        expect(h.state.step, SignInStep.code);
        expect(h.state.refusal?.error, error);
      });
    }

    test('no answer at all', () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [const FakeAnswer.none(), FakeAnswer(200, _sent())]);
      h.server.on(_signIn, [const FakeAnswer.none()]);
      await h.ask('0944123456');
      expect(h.state.busy, isFalse);
      expect(h.state.refusal?.error, AuthRefusal.network);
      await h.ask('0944123456');
      await h.controller.submitCode('123456');
      expect(h.state.busy, isFalse);
      expect(h.state.step, SignInStep.code);
      expect(h.state.refusal?.error, AuthRefusal.network);
    });
  });

  test(
    'takes a mobile of any country, read by the shared rules (D.11b)',
    () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [FakeAnswer(200, _sent())]);
      await h.ask('+49 151 23456789');
      expect(h.state.phone, '+4915123456789');
      expect(h.state.country, 'DE');
    },
  );

  test('refuses a landline without a request (D.11b)', () async {
    final h = _Harness();
    addTearDown(h.container.dispose);
    await h.ask('0112345678');
    expect(h.state.problem, FoxPhoneProblem.landline);
    expect(h.server.requests, isEmpty);
  });

  test('sends the code, then signs in and starts the session', () async {
    final h = _Harness();
    addTearDown(h.container.dispose);
    h.server.on(_code, [FakeAnswer(200, _sent())]);
    h.server.on(_signIn, [
      FakeAnswer(200, {
        'accountId': '00000000-0000-4000-8000-000000000001',
        'captainId': '00000000-0000-4000-8000-000000000002',
        ...tokens('1', _now.add(const Duration(minutes: 15))),
      }),
    ]);
    await h.ask('0944123456');
    expect(h.state.step, SignInStep.code);
    expect(h.state.phone, '+963944123456');
    expect(h.state.resendAt, _now.add(const Duration(seconds: 60)));
    final codeRequest = h.server.to(_code).single.data as Map;
    expect(codeRequest['phone'], '+963944123456');

    await h.controller.submitCode('123456');
    final signIn = h.server.to(_signIn).single.data as Map;
    expect(signIn['code'], '123456');
    expect(signIn['deviceId'], codeRequest['deviceId']);
    final session = await h.container.read(h.scope.session.future);
    expect(
      (session as SignedIn).accountId,
      '00000000-0000-4000-8000-000000000001',
    );
    expect(h.store.values['session'], contains('refresh-1'));

    // Slice D.16a: the verified step, after the session started; nothing
    // more is sent from it.
    expect(h.state.step, SignInStep.verified);
    expect(h.state.phone, '+963944123456');
    expect(h.state.busy, isFalse);
    expect(h.state.refusal, isNull);
    final sent = h.server.requests.length;
    await h.controller.submitCode('123456');
    await h.controller.resend();
    await h.ask('0944123456');
    h.controller.typePhone('09');
    expect(h.server.requests, hasLength(sent));
    expect(h.state.step, SignInStep.verified);
  });

  test('a session that cannot be stored is not verified', () async {
    final h = _Harness();
    addTearDown(h.container.dispose);
    h.server.on(_code, [FakeAnswer(200, _sent())]);
    h.server.on(_signIn, [
      FakeAnswer(200, {
        'accountId': '00000000-0000-4000-8000-000000000001',
        'captainId': '00000000-0000-4000-8000-000000000002',
        ...tokens('1', _now.add(const Duration(minutes: 15))),
      }),
    ]);
    await h.ask('0944123456');
    h.store.full = true;
    await h.controller.submitCode('123456');
    expect(h.state.step, SignInStep.code);
    expect(h.state.busy, isFalse);
    expect(h.state.refusal?.error, AuthRefusal.failed);
  });

  test(
    '«انضم ككابتن» asks with join, and so does its resend (CA §5.1)',
    () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [FakeAnswer(200, _sent())]);
      await h.ask('0944123456');
      expect(
        (h.server.to(_code).single.data as Map).containsKey('join'),
        isFalse,
      );
      await h.ask('0944123456', join: true);
      await h.controller.resend();
      expect(
        [
          for (final each in h.server.to(_code).skip(1))
            (each.data as Map)['join'],
        ],
        [true, true],
      );
    },
  );

  test('a wrong code shows the tries left and stays on the code', () async {
    final h = _Harness();
    addTearDown(h.container.dispose);
    h.server.on(_code, [FakeAnswer(200, _sent())]);
    h.server.on(_signIn, [
      const FakeAnswer(400, {'error': 'wrong_code', 'attemptsLeft': 3}),
    ]);
    await h.ask('944123456');
    await h.controller.submitCode('000000');
    expect(h.state.step, SignInStep.code);
    expect(h.state.refusal?.error, 'wrong_code');
    expect(h.state.refusal?.attemptsLeft, 3);
  });

  test(
    'an open code, such as an emergency one, goes to the code step',
    () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [
        const FakeAnswer(
          429,
          {'error': 'resend_wait', 'retryAfterSec': 300},
          {'retry-after': '300'},
        ),
      ]);
      await h.ask('0944123456');
      expect(h.state.step, SignInStep.code);
      expect(h.state.refusal, isNull);
      expect(h.state.resendAt, _now.add(const Duration(seconds: 300)));
    },
  );

  test(
    'no code can be sent: «لديّ رمز من العمليات» opens the code step',
    () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [
        const FakeAnswer(503, {'error': 'unavailable'}),
      ]);
      await h.ask('0944123456');
      expect(h.state.step, SignInStep.phone);
      expect(h.state.unavailable, isTrue);
      h.controller.useOperationsCode();
      expect(h.state.step, SignInStep.code);
      expect(h.state.operationsCode, isTrue);
      expect(h.state.phone, '+963944123456');
    },
  );

  test('the customer app does not offer an operations code', () async {
    final h = _Harness(operations: false);
    addTearDown(h.container.dispose);
    h.server.on(_code, [
      const FakeAnswer(503, {'error': 'unavailable'}),
    ]);
    await h.ask('0944123456');
    h.controller.useOperationsCode();
    expect(h.state.step, SignInStep.phone);
  });

  test(
    'a number without WhatsApp stays on the number with the refusal',
    () async {
      final h = _Harness();
      addTearDown(h.container.dispose);
      h.server.on(_code, [
        const FakeAnswer(400, {'error': 'not_on_whatsapp'}),
      ]);
      await h.ask('0944123456');
      expect(h.state.step, SignInStep.phone);
      expect(h.state.refusal?.error, 'not_on_whatsapp');
    },
  );

  test('the code request carries the App Check token', () async {
    var asked = 0;
    final h = _Harness(
      appCheck: () async {
        asked++;
        return 'app-check-token';
      },
    );
    addTearDown(h.container.dispose);
    h.server.on(_code, [FakeAnswer(200, _sent())]);
    await h.ask('0944123456');
    expect(asked, 1);
    expect(
      h.server.to(_code).single.headers['X-Firebase-AppCheck'],
      'app-check-token',
    );

    // Only the code request carries it.
    h.server.on(_signIn, [
      FakeAnswer(200, {
        'accountId': '00000000-0000-4000-8000-000000000001',
        'captainId': '00000000-0000-4000-8000-000000000002',
        ...tokens('1', _now.add(const Duration(minutes: 15))),
      }),
    ]);
    await h.controller.submitCode('123456');
    expect(
      h.server.to(_signIn).single.headers.containsKey('X-Firebase-AppCheck'),
      isFalse,
    );
    expect(asked, 1);
  });

  test('without a token the code request goes without the header', () async {
    final h = _Harness();
    addTearDown(h.container.dispose);
    h.server.on(_code, [FakeAnswer(200, _sent())]);
    await h.ask('0944123456');
    expect(
      h.server.to(_code).single.headers.containsKey('X-Firebase-AppCheck'),
      isFalse,
    );
  });

  test('a refused App Check token shows the refusal at the number', () async {
    final h = _Harness(appCheck: () async => 'replayed');
    addTearDown(h.container.dispose);
    h.server.on(_code, [
      const FakeAnswer(403, {'error': 'app_check_failed'}),
    ]);
    await h.ask('0944123456');
    expect(h.state.step, SignInStep.phone);
    expect(h.state.refusal?.error, 'app_check_failed');
  });
}
