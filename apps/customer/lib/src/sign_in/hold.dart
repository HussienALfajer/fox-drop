import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the sign-in screen is on: the router then leaves a customer who has
/// just signed in on it until its verified step ends (CU §5.2). A plain
/// holder, not state: the router reads it, and changing it rebuilds nothing.
class SignInHold {
  Object? _screen;

  bool get on => _screen != null;

  void take(Object screen) => _screen = screen;

  /// Another screen may have taken it before [screen] was gone.
  void leave(Object screen) {
    if (_screen == screen) _screen = null;
  }
}

final signInHoldProvider = Provider<SignInHold>((ref) => SignInHold());
