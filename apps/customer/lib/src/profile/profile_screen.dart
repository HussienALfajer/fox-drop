import 'package:core_l10n/core_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../router.dart';
import 'profile.dart';

/// «أكمل بياناتك» (CU §5.3), after a new account's first sign-in; then the
/// customer returns to [from]. With [editing], «بياناتي» in «حسابي» (CU §13):
/// the saved details to edit, the phone read-only, no terms tick. Unstyled
/// until the design.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, required this.from, this.editing = false});

  final String from;
  final bool editing;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  Gender? _gender;
  DateTime? _birthday;
  bool _acceptTerms = false;

  @override
  void initState() {
    super.initState();
    if (!widget.editing) return;
    // The saved details, read before the screen opened.
    final saved = ref.read(profileProvider).value?.profile;
    if (saved == null) return;
    _firstName.text = saved.firstName;
    _lastName.text = saved.lastName ?? '';
    _gender = saved.gender.name == 'male' ? Gender.male : Gender.female;
    final birthday = saved.birthday;
    if (birthday != null) {
      _birthday = DateTime(birthday.year, birthday.month, birthday.day);
    }
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  Future<void> _pickBirthday() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(today.year - 110),
      lastDate: today.subtract(const Duration(days: 1)),
      initialDate: _birthday ?? DateTime(today.year - 20),
    );
    if (picked != null) setState(() => _birthday = picked);
  }

  void _save() => ref
      .read(profileSaveProvider.notifier)
      .save(
        ProfileDraft(
          firstName: _firstName.text,
          lastName: _lastName.text,
          gender: _gender,
          birthday: _birthday,
          acceptTerms: _acceptTerms,
          editing: widget.editing,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(profileSaveProvider, (previous, next) {
      if (next is! ProfileSaved) return;
      widget.editing
          ? context.go(widget.from)
          : returnTo(GoRouter.of(context), widget.from);
    });
    final state = ref.watch(profileSaveProvider);
    final problems = state is ProfileEditing
        ? state.problems
        : const <ProfileProblem>{};
    final birthday = _birthday;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.editing
              ? l10n.customerAccountProfile
              : l10n.customerProfileTitle,
        ),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          TextField(
            key: const Key('profile-first-name'),
            controller: _firstName,
            decoration: InputDecoration(
              labelText: l10n.customerProfileFirstName,
              errorText: problems.contains(ProfileProblem.firstName)
                  ? l10n.customerProfileInvalidName
                  : null,
            ),
          ),
          TextField(
            key: const Key('profile-last-name'),
            controller: _lastName,
            decoration: InputDecoration(
              labelText: l10n.customerProfileLastName,
              errorText: problems.contains(ProfileProblem.lastName)
                  ? l10n.customerProfileInvalidName
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.customerProfileGender),
          RadioGroup<Gender>(
            groupValue: _gender,
            onChanged: (value) => setState(() => _gender = value),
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
            subtitle: birthday == null ? null : Text(l10n.formatDate(birthday)),
            onTap: _pickBirthday,
          ),
          if (widget.editing)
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
          if (!widget.editing) ...[
            CheckboxListTile(
              key: const Key('profile-terms'),
              value: _acceptTerms,
              onChanged: (value) =>
                  setState(() => _acceptTerms = value ?? false),
              title: Text(l10n.customerProfileTerms),
              subtitle: problems.contains(ProfileProblem.terms)
                  ? Text(l10n.customerProfileTermsRequired)
                  : null,
            ),
            // CU §5.3: the tick links to the terms and privacy.
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const Key('profile-open-terms'),
                onPressed: () => context.push('/terms'),
                child: Text(l10n.termsTitle),
              ),
            ),
          ],
          if (state is ProfileEditing && state.failed)
            Text(l10n.customerSaveFailed),
          FilledButton(
            onPressed: state is ProfileSaving ? null : _save,
            child: Text(l10n.customerSave),
          ),
        ],
      ),
    );
  }
}
