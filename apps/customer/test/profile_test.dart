import 'dart:async';
import 'dart:convert';

import 'package:core_api/core_api.dart' show Date;
import 'package:core_auth/core_auth.dart';
import 'package:core_auth/testing.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/auth.dart';
import 'package:customer/src/profile/profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _path = '/v1/customer/profile';

const _incomplete = FakeAnswer(200, {
  'completed': false,
  'profile': null,
  'phone': '+963944123456',
});

const _saved = FakeAnswer(200, {
  'completed': true,
  'phone': '+963944123456',
  'profile': {
    'firstName': 'ليان',
    'lastName': 'الحلبي',
    'gender': 'female',
    'birthday': '1998-03-15',
  },
});

final _draft = ProfileDraft(
  firstName: ' ليان ',
  lastName: 'الحلبي',
  gender: Gender.female,
  birthday: Date(1998, 3, 15),
  acceptTerms: true,
);

/// A signed-in account whose details are read, with [saves] as the answers
/// that follow.
Future<(ProviderContainer, FakeServer)> _signedIn(
  List<FakeAnswer> saves,
) async {
  final app = TestApp(signedIn: true);
  app.server.on(_path, [_incomplete, ...saves]);
  final container = appContainer(
    overrides: [
      authApiProvider.overrideWithValue(app.server.client()),
      coreApiProvider.overrideWithValue(app.server.client()),
      customerAuth.store.overrideWithValue(app.secure),
      customerAuth.device.overrideWithValue(app.device),
    ],
  );
  addTearDown(container.dispose);
  container
    ..listen(profileSaveProvider, (_, _) {})
    ..listen(profileProvider, (_, _) {});
  final read = await container.read(profileProvider.future);
  expect(read!.completed, isFalse);
  return (container, app.server);
}

void main() {
  // The terms' check listens to the app coming back.
  TestWidgetsFlutterBinding.ensureInitialized();

  // The same names in the server's `customers.test.ts`: one rule, letter for
  // letter.
  test('a name is any Latin or Arabic letters, with its marks', () {
    for (final name in [
      'Ahmad',
      'Ahmad-Ali',
      'Çiğdem',
      'İpek',
      'Işıl',
      'José',
      'Jose\u0301',
      'C\u0327ig\u0306dem',
      'Łukasz',
      'محمّد',
      'مُحمّد',
      'عبد الرحمن',
      'آل-حسن',
      'أ' * 30,
    ]) {
      expect(validName(name), isTrue, reason: name);
    }
  });

  test('a name is nothing else, and never one letter', () {
    for (final name in [
      'Ahmad1',
      'أحمد2',
      'أحمد٣',
      'أحمد۳',
      'Иван',
      'Γιώργος',
      'Ahmad.',
      'أحمد،',
      'أ',
      'Ç',
      'e\u0301',
      '\u0301\u0301',
      '- -',
      '--',
      '   ',
      'a' * 31,
    ]) {
      expect(validName(name), isFalse, reason: name);
    }
  });

  test('today is the day in Syria, whatever the phone says', () {
    expect(syriaToday(DateTime.utc(2026, 12, 26, 20, 59)), Date(2026, 12, 26));
    expect(syriaToday(DateTime.utc(2026, 12, 26, 21)), Date(2026, 12, 27));
  });

  test('a day is a day of its month', () {
    expect(realDate(31, 2, 1998), isNull);
    expect(realDate(29, 2, 1998), isNull);
    expect(realDate(29, 2, 2000), Date(2000, 2, 29));
    expect(realDate(31, 4, 2000), isNull);
    expect(realDate(15, 3, 1998), Date(1998, 3, 15));
  });

  group('saving', () {
    test('sends the details, and its answer is what the app knows', () async {
      final (container, server) = await _signedIn([_saved]);
      await container.read(profileSaveProvider.notifier).save(_draft);

      expect(container.read(profileSaveProvider), isA<ProfileSaved>());
      final sent = server.to(_path).last;
      expect(sent.method, 'PUT');
      expect(
        sent.data is String ? jsonDecode(sent.data as String) : sent.data,
        {
          'firstName': 'ليان',
          'lastName': 'الحلبي',
          'gender': 'female',
          'birthday': '1998-03-15',
          'acceptTerms': true,
        },
      );
      final known = container.read(profileProvider).value!;
      expect(known.completed, isTrue);
      expect(known.profile!.firstName, 'ليان');
      // The read before the save, and the save: nothing is read again.
      expect(server.to(_path), hasLength(2));
    });

    test('is a success when the terms cannot be read after it', () async {
      final (container, server) = await _signedIn([_saved]);
      server.on('/v1/customer/terms', [const FakeAnswer(500)]);
      await container.read(profileSaveProvider.notifier).save(_draft);
      expect(container.read(profileSaveProvider), isA<ProfileSaved>());
      expect(container.read(profileProvider).value!.completed, isTrue);
    });

    test('is a success when the profile cannot be read after it', () async {
      final (container, _) = await _signedIn([_saved, const FakeAnswer(500)]);
      await container.read(profileSaveProvider.notifier).save(_draft);
      expect(container.read(profileSaveProvider), isA<ProfileSaved>());
      expect(container.read(profileProvider).value!.completed, isTrue);
    });

    for (final (name, answer, failure) in [
      ('no answer', const FakeAnswer.none(), ProfileFailure.noAnswer),
      ('a 500', const FakeAnswer(500), ProfileFailure.ours),
      ('a proxy that stands alone', const FakeAnswer(502), ProfileFailure.ours),
    ]) {
      test('$name is told apart, and a second try goes on', () async {
        final (container, server) = await _signedIn([answer, _saved]);
        final save = container.read(profileSaveProvider.notifier);
        await save.save(_draft);
        final state = container.read(profileSaveProvider) as ProfileEditing;
        expect(state.failure, failure);
        expect(state.refusedBirthday, isNull);
        expect(container.read(profileProvider).value!.completed, isFalse);

        await save.save(_draft);
        expect(container.read(profileSaveProvider), isA<ProfileSaved>());
        expect(server.to(_path), hasLength(3));
      });
    }

    test('a refused birthday is the birthday\'s, not a failure', () async {
      final (container, _) = await _signedIn([
        const FakeAnswer(400, {'error': 'invalid_birthday'}),
      ]);
      await container.read(profileSaveProvider.notifier).save(_draft);
      final state = container.read(profileSaveProvider) as ProfileEditing;
      expect(state.failure, isNull);
      expect(state.refusedBirthday, Date(1998, 3, 15));
    });

    test('a failure goes once something changes', () async {
      final (container, _) = await _signedIn([const FakeAnswer(500)]);
      final save = container.read(profileSaveProvider.notifier);
      await save.save(_draft);
      save.changed();
      final state = container.read(profileSaveProvider) as ProfileEditing;
      expect(state.failure, isNull);
    });

    test('a second tap while it saves sends nothing', () async {
      final (container, server) = await _signedIn([_saved]);
      final gate = server.gate = Completer<void>();
      final save = container.read(profileSaveProvider.notifier);
      final first = save.save(_draft);
      expect(container.read(profileSaveProvider), isA<ProfileSaving>());
      await save.save(_draft);
      gate.complete();
      server.gate = null;
      await first;
      expect(server.to(_path).where((r) => r.method == 'PUT'), hasLength(1));
    });

    test('nothing is sent while something is missing', () async {
      final (container, server) = await _signedIn([_saved]);
      await container
          .read(profileSaveProvider.notifier)
          .save(
            const ProfileDraft(
              firstName: '',
              lastName: 'الحلبي2',
              gender: null,
              birthday: null,
              acceptTerms: false,
            ),
          );
      expect(container.read(profileSaveProvider), isA<ProfileEditing>());
      expect(server.to(_path), hasLength(1));
    });
  });

  test('what is missing, and an edit accepts no terms', () {
    ProfileDraft draft({bool editing = false}) => ProfileDraft(
      firstName: 'أ',
      lastName: 'الحلبي2',
      gender: null,
      birthday: null,
      acceptTerms: false,
      editing: editing,
    );
    expect(profileProblems(draft()), ProfileProblem.values.toSet());
    expect(
      profileProblems(draft(editing: true)),
      isNot(contains(ProfileProblem.terms)),
    );
    expect(profileProblems(_draft), isEmpty);
  });
}
