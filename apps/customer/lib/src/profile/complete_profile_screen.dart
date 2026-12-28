import 'dart:async';
import 'dart:math' as math;

import 'package:core_api/core_api.dart' show Date;
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../fox/fox.dart';
import '../fox/fox_board.dart';
import '../fox/fox_scene.dart';
import '../router.dart';
import '../scenery/order_pill.dart';
import '../scenery/scenery.dart';
import '../sign_in/parts.dart';
import '../sign_in/reason.dart';
import 'birthday_sheet.dart';
import 'profile.dart';

/// «أكمل بياناتك» (CU §5.3), as the owner approved it on 2026-12-26: a new
/// account's last step. The fox holds a board with the name that is typed, over
/// a card that scrolls and the button that stays under it. Then the customer
/// returns [from] where they came.
class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key, required this.from});

  /// A path of this app (the router lets no other through).
  final String from;

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  /// Below this height a phone is short.
  static const _short = 700.0;

  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _lastNameFocus = FocusNode();
  Gender? _gender;
  Date? _birthday;
  bool _acceptTerms = false;

  /// After the first «حفظ» what is wrong follows what is typed.
  bool _asked = false;

  /// Counts what was refused, for the fox's shake.
  int _refusals = 0;

  final _namesPlace = GlobalKey();
  final _genderPlace = GlobalKey();
  final _birthdayPlace = GlobalKey();
  final _termsPlace = GlobalKey();

  @override
  void initState() {
    super.initState();
    // What the place before said, such as checkout's lost connection, would
    // stand over the button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.of(context).clearSnackBars();
    });
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _lastNameFocus.dispose();
    super.dispose();
  }

  ProfileDraft get _draft => ProfileDraft(
    firstName: _firstName.text,
    lastName: _lastName.text,
    gender: _gender,
    birthday: _birthday,
    acceptTerms: _acceptTerms,
  );

  void _change([VoidCallback? change]) {
    setState(change ?? () {});
    ref.read(profileSaveProvider.notifier).changed();
  }

  void _closeKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _pickBirthday() async {
    _closeKeyboard();
    final choice = await showBirthdaySheet(
      context,
      chosen: _birthday,
      today: syriaToday(ref.read(serverClockProvider).now()),
    );
    if (choice != null && mounted) _change(() => _birthday = choice.date);
  }

  void _save() {
    _closeKeyboard();
    final problems = profileProblems(_draft);
    setState(() => _asked = true);
    if (problems.isEmpty) {
      unawaited(ref.read(profileSaveProvider.notifier).save(_draft));
      return;
    }
    _refuse(switch (problems.first) {
      ProfileProblem.firstName || ProfileProblem.lastName => _namesPlace,
      ProfileProblem.gender => _genderPlace,
      ProfileProblem.terms => _termsPlace,
    });
  }

  /// The fox shakes his head, and what is wrong first comes into sight.
  void _refuse(GlobalKey place) {
    setState(() => _refusals++);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final shown = place.currentContext;
      if (shown == null) return;
      // Up or down to it, and nowhere when it is in sight already.
      for (final way in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        unawaited(
          Scrollable.ensureVisible(
            shown,
            duration: MediaQuery.disableAnimationsOf(shown)
                ? Duration.zero
                : FoxMotion.swap,
            curve: FoxMotion.out,
            alignmentPolicy: way,
          ),
        );
      }
    });
  }

  void _changed(ProfileSaveState? before, ProfileSaveState now) {
    switch (now) {
      case ProfileSaved():
        returnTo(GoRouter.of(context), widget.from);
      case ProfileEditing(refusedBirthday: _?):
        _refuse(_birthdayPlace);
      case ProfileEditing(failure: _?):
        setState(() => _refusals++);
      case ProfileEditing() || ProfileSaving():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(profileSaveProvider, _changed);
    final state = ref.watch(profileSaveProvider);
    final (:failure, :refusedBirthday) = switch (state) {
      ProfileEditing(:final failure, :final refusedBirthday) => (
        failure: failure,
        refusedBirthday: refusedBirthday,
      ),
      _ => (failure: null, refusedBirthday: null),
    };
    final busy = state is! ProfileEditing;
    final problems = _asked
        ? profileProblems(_draft)
        : const <ProfileProblem>{};
    final birthdayRefused =
        refusedBirthday != null && refusedBirthday == _birthday;
    final wrong = problems.isNotEmpty || birthdayRefused;

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final above = MediaQuery.paddingOf(context).top;
    final small = MediaQuery.sizeOf(context).height < _short;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final order = signInForOrder(widget.from);
    final pill = order && !small && !wrong;
    final bar = above + FoxSpace.sm + (pill ? FoxSize.touch : 0);
    return AnnotatedRegion(
      value: sceneryBars(theme),
      child: Scaffold(
        backgroundColor: colors.tintSky,
        body: LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              Column(
                children: [
                  Expanded(
                    child: SignInScenery(
                      room: typing ? SceneryRoom.keyboard : SceneryRoom.open,
                      small: small,
                      bar: bar,
                      // Nothing stands in a corner, so none is beside him.
                      wideBar: true,
                      fox: Fox(
                        scene: switch (failure) {
                          ProfileFailure.noAnswer => FoxScene.offline,
                          ProfileFailure.ours => FoxScene.detailsMissing,
                          null when wrong => FoxScene.detailsMissing,
                          null => FoxScene.detailsAsk,
                        },
                        refusals: _refusals,
                        board: FoxBoard(
                          ask: l10n.customerProfileBoardAsk,
                          first: _firstName.text,
                          last: _lastName.text,
                          failed: failure == ProfileFailure.ours,
                        ),
                      ),
                    ),
                  ),
                  _Card(
                    most: math.max(
                      box.maxHeight - bar - _Least.of(small, typing),
                      box.maxHeight / 2,
                    ),
                    small: small,
                    foot: typing
                        ? null
                        : [
                            if (failure != null)
                              SignInNote(
                                failure == ProfileFailure.noAnswer
                                    ? l10n.customerProfileNoAnswer
                                    : l10n.customerProfileFailed,
                                tone: FoxNoteTone.bad,
                              ),
                            FoxButton(
                              label: order
                                  ? l10n.customerProfileSaveReturn
                                  : l10n.customerSave,
                              busyLabel: busy
                                  ? l10n.customerProfileSaving
                                  : null,
                              onPressed: _save,
                            ),
                          ],
                    children: _fields(
                      l10n,
                      colors,
                      problems: problems,
                      birthdayRefused: birthdayRefused,
                      order: order,
                      busy: busy,
                    ),
                  ),
                ],
              ),
              if (pill)
                PositionedDirectional(
                  top: above + FoxSpace.sm,
                  start: FoxSpace.lg,
                  end: FoxSpace.lg,
                  child: const Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OrderPill(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _fields(
    AppLocalizations l10n,
    FoxColors colors, {
    required Set<ProfileProblem> problems,
    required bool birthdayRefused,
    required bool order,
    required bool busy,
  }) {
    String? told(ProfileProblem problem, String text) =>
        problems.contains(problem) ? text : null;
    final first = told(
      ProfileProblem.firstName,
      _firstName.text.trim().isEmpty
          ? l10n.customerProfileNoName
          : l10n.customerProfileInvalidFirstName,
    );
    final last = told(
      ProfileProblem.lastName,
      l10n.customerProfileInvalidLastName,
    );
    final gender = told(
      ProfileProblem.gender,
      l10n.customerProfileGenderRequired,
    );
    final terms = told(ProfileProblem.terms, l10n.customerProfileTermsRequired);
    final birthday = birthdayRefused
        ? l10n.customerProfileInvalidBirthday
        : null;
    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.customerProfileTitle,
              style: FoxType.heading.copyWith(color: colors.text),
            ),
          ),
          Text(
            order
                ? l10n.customerProfileIntro
                : l10n.customerProfileIntroAccount,
            style: FoxType.body.copyWith(color: colors.text2),
          ),
        ],
      ),
      _Group(
        key: _namesPlace,
        problems: [first, last],
        child: Row(
          // The two fields stay level when one label takes two lines.
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: FoxSpace.sm,
          children: [
            Expanded(
              child: FoxTextField(
                key: const Key('profile-first-name'),
                controller: _firstName,
                label: l10n.customerProfileFirstName,
                error: first,
                busy: busy,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
                onChanged: (_) => _change(),
                onSubmitted: (_) => _lastNameFocus.requestFocus(),
              ),
            ),
            Expanded(
              child: FoxTextField(
                key: const Key('profile-last-name'),
                controller: _lastName,
                focusNode: _lastNameFocus,
                label: l10n.customerProfileLastName,
                note: l10n.customerProfileOptional,
                error: last,
                busy: busy,
                keyboardType: TextInputType.name,
                autofillHints: const [AutofillHints.familyName],
                onChanged: (_) => _change(),
                onSubmitted: (_) => _closeKeyboard(),
              ),
            ),
          ],
        ),
      ),
      _Group(
        key: _genderPlace,
        problems: [gender],
        child: FoxChoice(
          label: l10n.customerProfileGender,
          options: [
            (Gender.male, l10n.customerProfileMale),
            (Gender.female, l10n.customerProfileFemale),
          ],
          chosen: _gender,
          error: gender,
          busy: busy,
          onChosen: (gender) {
            _closeKeyboard();
            _change(() => _gender = gender);
          },
        ),
      ),
      _Group(
        key: _birthdayPlace,
        problems: [birthday],
        hint: l10n.customerProfileHint,
        child: FoxPickField(
          label: l10n.customerProfileBirthday,
          note: l10n.customerProfileOptional,
          value: switch (_birthday) {
            null => null,
            // Midnight there is the same day on the city's clock.
            final day => l10n.formatDate(day.toDateTime(utc: true)),
          },
          placeholder: l10n.customerProfileBirthdayHint,
          glyph: FoxGlyph.calendar,
          error: birthday,
          onPressed: busy ? null : () => unawaited(_pickBirthday()),
        ),
      ),
      _Group(
        key: _termsPlace,
        problems: [terms],
        // The row is higher than its box, but not than a label of two lines.
        spacing: FoxSpace.xs,
        child: Row(
          children: [
            Expanded(
              child: FoxTick(
                key: const Key('profile-terms'),
                label: l10n.customerProfileTerms,
                ticked: _acceptTerms,
                error: terms,
                busy: busy,
                onChanged: (ticked) => _change(() => _acceptTerms = ticked),
              ),
            ),
            Semantics(
              container: true,
              button: true,
              enabled: !busy,
              label: l10n.customerProfileReadTermsSpoken,
              onTap: busy ? null : _readTerms,
              excludeSemantics: true,
              child: FoxButton(
                label: l10n.customerProfileReadTerms,
                kind: FoxButtonKind.quiet,
                wide: false,
                onPressed: busy ? null : _readTerms,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  void _readTerms() {
    _closeKeyboard();
    unawaited(context.push<void>('/terms'));
  }
}

/// The height the fox keeps whatever the card holds.
abstract final class _Least {
  static double of(bool small, bool typing) => switch ((small, typing)) {
    (false, false) => 92,
    (false, true) => 150,
    (true, false) => 78,
    (true, true) => 104,
  };
}

/// A part of the form with what is wrong with it, and a [hint], under it.
class _Group extends StatelessWidget {
  const _Group({
    super.key,
    required this.problems,
    required this.child,
    this.hint,
    this.spacing = FoxSpace.sm,
  });

  final List<String?> problems;
  final String? hint;
  final double spacing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    // A little further from what follows, which is not one more error.
    padding: EdgeInsets.only(
      bottom: problems.nonNulls.isEmpty ? 0 : FoxSpace.xs,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: spacing,
      children: [
        child,
        for (final problem in problems.nonNulls) _Problem(problem),
        if (hint case final hint?)
          Text(
            hint,
            style: FoxType.caption.copyWith(
              color: Theme.of(context).extension<FoxColors>()!.text2,
            ),
          ),
      ],
    ),
  );
}

/// Takes its child's new height bit by bit, or at once with less motion. The
/// button at its end stays where it is meanwhile.
class _Rising extends StatelessWidget {
  const _Rising({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      // No AnimatedSize: one of no duration changes in its own layout.
      ? child
      : AnimatedSize(
          duration: FoxMotion.close,
          curve: FoxMotion.out,
          alignment: Alignment.bottomCenter,
          child: child,
        );
}

class _Problem extends StatelessWidget {
  const _Problem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: const Key('profile-problem'),
    child: SignInNote(text, tone: FoxNoteTone.bad),
  );
}

/// The surface that holds the form. It takes the form's height, up to [most],
/// and then the form scrolls over the [foot], which stays in sight.
class _Card extends StatefulWidget {
  const _Card({
    required this.most,
    required this.small,
    required this.children,
    required this.foot,
  });

  final double most;
  final bool small;
  final List<Widget> children;

  /// Null while the keyboard needs its place.
  final List<Widget>? foot;

  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  bool _scrolls = false;

  bool _measured(ScrollMetricsNotification notification) {
    final scrolls = notification.metrics.maxScrollExtent > 0;
    if (scrolls != _scrolls) setState(() => _scrolls = scrolls);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final small = widget.small;
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: double.infinity,
        maxHeight: widget.most,
      ),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(FoxRadius.xl),
        ),
        child: _Rising(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: NotificationListener<ScrollMetricsNotification>(
                  onNotification: _measured,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      FoxSpace.lg,
                      small ? FoxSpace.lg : FoxSpace.lg + FoxSpace.sm,
                      FoxSpace.lg,
                      FoxSpace.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: small ? FoxSpace.sm : FoxSpace.md,
                      children: widget.children,
                    ),
                  ),
                ),
              ),
              if (widget.foot case final foot?)
                DecoratedBox(
                  key: const Key('profile-foot'),
                  decoration: BoxDecoration(
                    border: _scrolls
                        ? Border(
                            top: BorderSide(
                              color: colors.line,
                              width: FoxStroke.thin,
                            ),
                          )
                        : null,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      FoxSpace.lg,
                      FoxSpace.sm,
                      FoxSpace.lg,
                      (small ? FoxSpace.md : FoxSpace.xl) +
                          MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: FoxSpace.sm,
                      children: foot,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
