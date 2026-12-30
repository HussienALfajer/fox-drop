import 'package:core_api/core_api.dart';
import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../auth.dart';
import '../terms.dart';

/// The signed-in customer's details (CU §5.3) and own number (read-only in
/// «حسابي», CU §13); null for a guest. The server answers `completed: false`
/// until the first save, so an app that stopped before «أكمل بياناتك» shows
/// it again. The router waits for it to ask for the details, so a failed read
/// is read again.
final profileProvider =
    AsyncNotifierProvider<ProfileNotifier, CustomerProfileDtoOutput?>(
      ProfileNotifier.new,
    );

class ProfileNotifier extends AsyncNotifier<CustomerProfileDtoOutput?> {
  @override
  Future<CustomerProfileDtoOutput?> build() => ref.readAgainOnFailure(() async {
    final session = await ref.watch(customerAuth.session.future);
    if (session is! SignedIn) return null;
    final response = await ref
        .watch(coreApiProvider)
        .getCustomerApi()
        .customerProfileProfile();
    return response.data;
  });

  /// A save's own answer is what the app knows from then on, with nothing
  /// read again; an account signed out meanwhile has no profile here.
  void saved(CustomerProfileDtoOutput profile) {
    if (ref.read(customerAuth.session).value is! SignedIn) return;
    state = AsyncData(profile);
  }
}

// The server's rule, letter for letter (`personName` of its customers
// module): any Arabic or Latin letter with its marks, also those typed apart.
final _nameCharacters = RegExp(
  r'^(?:[\u0300-\u036f -]|(?=[\p{Script=Latin}\p{Script_Extensions=Arabic}])[\p{L}\p{M}])+$',
  unicode: true,
);
final _letter = RegExp(
  r'(?=[\p{Script=Latin}\p{Script=Arabic}])\p{L}',
  unicode: true,
);

/// A first or last name of CU §5.3: 2 to 30 Arabic or Latin letters, with
/// spaces and «-», two letters at least; a recipient's whole name (CU §7.3) has
/// room for more. The server checks it again.
bool validName(String name, {int most = 30}) {
  final value = name.trim();
  return value.length >= 2 &&
      value.length <= most &&
      _nameCharacters.hasMatch(value) &&
      _letter.allMatches(value).length >= 2;
}

/// The day it is in Syria at [now], by which the server judges a birthday.
Date syriaToday(DateTime now) => now.toUtc().add(cityUtcOffset).toDate();

/// The day the three make, or null for one its month does not have.
Date? realDate(int day, int month, int year) {
  final date = DateTime.utc(year, month, day).toDate();
  return date.day == day && date.month == month ? date : null;
}

enum Gender { male, female }

/// What «أكمل بياناتك», or an edit in «حسابي» (CU §13), sends.
class ProfileDraft {
  const ProfileDraft({
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.birthday,
    required this.acceptTerms,
    this.editing = false,
  });

  final String firstName;
  final String lastName;
  final Gender? gender;

  /// A day, not a moment: the same whatever the phone's time zone is.
  final Date? birthday;
  final bool acceptTerms;

  /// An edit of saved details: the terms were accepted with the first save,
  /// and a later version is accepted on its own screen (AP §9.13), so an
  /// edit never accepts them.
  final bool editing;
}

/// Why a draft cannot be sent yet.
enum ProfileProblem { firstName, lastName, gender, terms }

Set<ProfileProblem> profileProblems(ProfileDraft draft) => {
  if (!validName(draft.firstName)) ProfileProblem.firstName,
  if (draft.lastName.trim().isNotEmpty && !validName(draft.lastName))
    ProfileProblem.lastName,
  if (draft.gender == null) ProfileProblem.gender,
  if (!draft.editing && !draft.acceptTerms) ProfileProblem.terms,
};

/// Why a save failed: no answer came, or the server's own fault.
enum ProfileFailure { noAnswer, ours }

sealed class ProfileSaveState {
  const ProfileSaveState();
}

class ProfileEditing extends ProfileSaveState {
  const ProfileEditing({this.failure, this.refusedBirthday});

  final ProfileFailure? failure;

  /// The birthday the last save sent and the server refused.
  final Date? refusedBirthday;
}

class ProfileSaving extends ProfileSaveState {
  const ProfileSaving();
}

class ProfileSaved extends ProfileSaveState {
  const ProfileSaved();
}

/// Saves «أكمل بياناتك» or an edit (`PUT /v1/customer/profile`).
class ProfileSaveController extends Notifier<ProfileSaveState> {
  @override
  ProfileSaveState build() => const ProfileEditing();

  /// Something was typed or chosen: a failed save is over. A refused birthday
  /// stays refused; the screen says so while it is the one chosen.
  void changed() {
    if (state case ProfileEditing(failure: _?)) {
      state = const ProfileEditing();
    }
  }

  /// Sends a [draft] that misses nothing (`profileProblems`).
  Future<void> save(ProfileDraft draft) async {
    if (state is ProfileSaving || profileProblems(draft).isNotEmpty) return;
    state = const ProfileSaving();
    // Read now: the screen can be left while the answer is on its way.
    final terms = ref.read(termsCheckProvider);
    final profile = ref.read(profileProvider.notifier);
    ProfileSaveState next;
    try {
      final answer = await _send(draft);
      // The tick accepted the terms in force: read them before the router
      // sees the completed profile, so it does not ask for them again. A read
      // that fails changes nothing: the details are saved.
      await terms.check();
      profile.saved(answer);
      next = const ProfileSaved();
    } on DioException catch (exception) {
      final refusal = AuthRefusal.of(exception);
      next = switch (refusal.error) {
        'invalid_birthday' => ProfileEditing(refusedBirthday: draft.birthday),
        AuthRefusal.network => const ProfileEditing(
          failure: ProfileFailure.noAnswer,
        ),
        _ => const ProfileEditing(failure: ProfileFailure.ours),
      };
    } on Object {
      next = const ProfileEditing(failure: ProfileFailure.ours);
    }
    if (ref.mounted) state = next;
  }

  Future<CustomerProfileDtoOutput> _send(ProfileDraft draft) async {
    final lastName = draft.lastName.trim();
    final response = await ref
        .read(coreApiProvider)
        .getCustomerApi()
        .customerProfileSaveProfile(
          customerSaveProfileDto: CustomerSaveProfileDto(
            (b) => b
              ..firstName = draft.firstName.trim()
              ..lastName = lastName.isEmpty ? null : lastName
              ..gender = draft.gender == Gender.male
                  ? CustomerSaveProfileDtoGenderEnum.male
                  : CustomerSaveProfileDtoGenderEnum.female
              ..birthday = draft.birthday
              ..acceptTerms = !draft.editing,
          ),
        );
    return response.data!;
  }
}

final profileSaveProvider =
    NotifierProvider.autoDispose<ProfileSaveController, ProfileSaveState>(
      ProfileSaveController.new,
    );
