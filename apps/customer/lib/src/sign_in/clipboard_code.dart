import 'package:core_auth/core_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

final _digits = RegExp(r'\d+');

/// The sign-in code in a text copied from WhatsApp, or null: six digits, and
/// no other number beside them, so a phone number or an amount is no code.
String? signInCodeIn(String text) {
  final numbers = _digits.allMatches(westernDigits(text)).toList();
  final only = numbers.length == 1 ? numbers.single[0]! : '';
  return only.length == 6 ? only : null;
}

/// The code on the clipboard, on Android alone: an iPhone would ask the
/// customer for permission each time (CU §5.2 item 2).
Future<String?> copiedSignInCode() async {
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  final data = await Clipboard.getData(Clipboard.kTextPlain);
  return signInCodeIn(data?.text ?? '');
}
