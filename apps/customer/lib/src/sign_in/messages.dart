import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';

import '../fox/fox_scene.dart';

// What each thing that can happen says, and which drawing stands beside it
// (CU §5.2; the table is in docs/slices/D.16b-sign-in-components-and-fox.md).

/// Why no code was asked for the number.
String signInProblemText(AppLocalizations l10n, SignInState state) =>
    switch (state.problem!) {
      FoxPhoneProblem.empty => l10n.phoneEmpty,
      FoxPhoneProblem.missingDigits => l10n.phoneMissingDigits(
        state.reading.missing!,
      ),
      FoxPhoneProblem.tooLong => l10n.phoneTooLong,
      FoxPhoneProblem.landline => l10n.phoneLandline,
      FoxPhoneProblem.notMobilePrefix => l10n.phoneNotMobilePrefix(
        state.reading.prefix!,
      ),
      FoxPhoneProblem.unknownCode => l10n.phoneUnknownCode,
    };

/// Why the server gave no code, or did not take one while [checking] it.
String signInRefusalText(
  AppLocalizations l10n,
  AuthRefusal refusal, {
  required bool checking,
}) => switch (refusal.error) {
  AuthRefusal.network => l10n.signInError,
  'not_on_whatsapp' => l10n.signInWriteAnotherNumber,
  'hourly_limit' || 'ip_limit' => l10n.signInTryLater(
    ((refusal.retryAfterSec ?? 3600) / 60).ceil(),
  ),
  'daily_limit' => l10n.signInDailyLimit,
  'abroad_limit' => l10n.signInAbroadLimit,
  'app_check_failed' => l10n.signInAppCheckFailed,
  'wrong_code' => l10n.signInWrongCode(refusal.attemptsLeft ?? 0),
  'code_expired' => l10n.signInCodeExpired,
  'attempts_used' => l10n.signInAttemptsUsed,
  _ => checking ? l10n.signInCheckFailed : l10n.signInUnavailable,
};

/// The line under a closed code: a closed cell differs from an empty one by
/// its fill alone, so it says so whatever else was [refusal].
String signInClosedText(AppLocalizations l10n, AuthRefusal? refusal) =>
    refusal == null || refusal.error == 'attempts_used'
    ? l10n.signInAttemptsUsed
    : l10n.signInAttemptsUsedAnd(
        signInRefusalText(l10n, refusal, checking: false),
      );

FoxScene signInRefusalScene(AuthRefusal refusal) => switch (refusal.error) {
  AuthRefusal.network => FoxScene.offline,
  'not_on_whatsapp' => FoxScene.numberNotOnWhatsapp,
  'hourly_limit' ||
  'ip_limit' ||
  'daily_limit' ||
  'abroad_limit' ||
  'attempts_used' => FoxScene.codeAttemptsSpent,
  'app_check_failed' => FoxScene.appNotVerified,
  'wrong_code' => FoxScene.codeWrong,
  'code_expired' => FoxScene.codeExpired,
  _ => FoxScene.codeNotSent,
};

/// Waiting does not help here, so the support's numbers stand under the line.
bool signInNeedsSupport(AuthRefusal? refusal) => const {
  'daily_limit',
  'abroad_limit',
  'app_check_failed',
}.contains(refusal?.error);

/// The digits typed are no use any more. After any other refusal they stay, to
/// be checked again.
bool signInCodeIsDone(AuthRefusal refusal) => const {
  'wrong_code',
  'code_expired',
  'attempts_used',
}.contains(refusal.error);
