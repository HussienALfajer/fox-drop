import 'dart:async';

import 'package:core_api/core_api.dart' show Date;
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import 'birthday_sheet.dart';
import 'profile.dart';

/// «بياناتي» in «حسابي» (CU §13): the saved details to edit, the phone
/// read-only. Unstyled until the design.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  Gender? _gender;
  Date? _birthday;
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    // The saved details, read before the screen opened.
    final saved = ref.read(profileProvider).value?.profile;
    if (saved == null) return;
    _firstName.text = saved.firstName;
    _lastName.text = saved.lastName ?? '';
    _gender = saved.gender.name == 'male' ? Gender.male : Gender.female;
    _birthday = saved.birthday;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  ProfileDraft get _draft => ProfileDraft(
    firstName: _firstName.text,
    lastName: _lastName.text,
    gender: _gender,
    birthday: _birthday,
    acceptTerms: false,
    editing: true,
  );

  void _change([VoidCallback? change]) {
    setState(change ?? () {});
    ref.read(profileSaveProvider.notifier).changed();
  }

  Future<void> _pickBirthday() async {
    final choice = await showBirthdaySheet(
      context,
      chosen: _birthday,
      today: syriaToday(ref.read(serverClockProvider).now()),
    );
    if (choice != null && mounted) _change(() => _birthday = choice.date);
  }

  void _save() {
    setState(() => _asked = true);
    unawaited(ref.read(profileSaveProvider.notifier).save(_draft));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(profileSaveProvider, (_, next) {
      if (next is ProfileSaved) context.go('/account');
    });
    final state = ref.watch(profileSaveProvider);
    final problems = _asked
        ? profileProblems(_draft)
        : const <ProfileProblem>{};
    final birthday = _birthday;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.customerAccountProfile)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(FoxSpace.lg),
        children: [
          TextField(
            key: const Key('profile-first-name'),
            controller: _firstName,
            onChanged: (_) => _change(),
            decoration: InputDecoration(
              labelText: l10n.customerProfileFirstName,
              errorText: problems.contains(ProfileProblem.firstName)
                  ? _firstName.text.trim().isEmpty
                        ? l10n.customerProfileNoName
                        : l10n.customerProfileInvalidFirstName
                  : null,
            ),
          ),
          TextField(
            key: const Key('profile-last-name'),
            controller: _lastName,
            onChanged: (_) => _change(),
            decoration: InputDecoration(
              labelText: l10n.customerProfileLastName,
              errorText: problems.contains(ProfileProblem.lastName)
                  ? l10n.customerProfileInvalidLastName
                  : null,
            ),
          ),
          const SizedBox(height: FoxSpace.lg),
          Text(l10n.customerProfileGender),
          RadioGroup<Gender>(
            groupValue: _gender,
            onChanged: (value) => _change(() => _gender = value),
            child: Column(
              children: [
                RadioListTile(
                  value: Gender.male,
                  title: Text(l10n.customerProfileMale),
                ),
                RadioListTile(
                  value: Gender.female,
                  title: Text(l10n.customerProfileFemale),
                ),
              ],
            ),
          ),
          if (problems.contains(ProfileProblem.gender))
            Text(l10n.customerProfileGenderRequired),
          ListTile(
            title: Text(l10n.customerProfileBirthday),
            subtitle: Text(
              birthday == null
                  ? l10n.customerProfileBirthdayHint
                  // Midnight there is the same day on the city's clock.
                  : l10n.formatDate(birthday.toDateTime(utc: true)),
            ),
            onTap: _pickBirthday,
          ),
          if (state case ProfileEditing(
            :final refusedBirthday?,
          ) when refusedBirthday == _birthday)
            Text(l10n.customerProfileInvalidBirthday),
          ListTile(
            key: const Key('profile-phone'),
            title: Text(l10n.customerAccountPhone),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // A number reads left to right (AP §4.7).
                Text(
                  ref.watch(profileProvider).value?.phone ?? '',
                  textDirection: TextDirection.ltr,
                ),
                Text(l10n.customerAccountPhoneHint),
              ],
            ),
          ),
          if (state case ProfileEditing(:final failure?))
            Text(switch (failure) {
              ProfileFailure.noAnswer => l10n.customerProfileNoAnswer,
              ProfileFailure.ours => l10n.customerProfileFailed,
            }),
          FilledButton(
            onPressed: state is ProfileEditing ? _save : null,
            child: Text(l10n.customerSave),
          ),
        ],
      ),
    );
  }
}
