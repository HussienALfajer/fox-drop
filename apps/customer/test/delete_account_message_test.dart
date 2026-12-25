import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:customer/src/account/delete_account_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// The closure's code is refused in the sign-in's words (slice D.16c).
void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  for (final (error, text) in [
    ('attempts_used', 'استنفدت محاولات هذا الرمز، اطلب رمزاً جديداً'),
    ('code_expired', 'انتهت صلاحية الرمز، اطلب رمزاً جديداً'),
    ('hourly_limit', 'طلبات كثيرة، حاول بعد 5 دقائق'),
  ]) {
    test('$error has its own words', () {
      expect(
        deleteAccountMessage(
          l10n,
          AuthRefusal(error, status: 400, retryAfterSec: 300),
        ),
        text,
      );
    });
  }

  test('abroad_limit says why, and what to do', () {
    expect(
      deleteAccountMessage(l10n, const AuthRefusal('abroad_limit')),
      l10n.signInAbroadLimit,
    );
  });
}
