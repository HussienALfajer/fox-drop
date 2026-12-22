import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// The container of an app, the same in its `main.dart` and in its tests.
///
/// A failed read is an error at once, so its screen says so with «إعادة
/// المحاولة». Riverpod's own default would repeat it ten times over 38 s
/// behind a spinner, a refusal such as a 403 included.
ProviderContainer appContainer({List<Override> overrides = const []}) =>
    ProviderContainer(overrides: overrides, retry: (count, error) => null);

extension FailedReads on Ref {
  /// Runs [read] and, when it fails, reads this provider again [after] a
  /// wait, until an answer comes. The error shows meanwhile. For a read used
  /// where no screen says that it failed or offers to try again.
  Future<T> readAgainOnFailure<T>(
    Future<T> Function() read, {
    Duration after = const Duration(seconds: 30),
  }) async {
    try {
      return await read();
    } catch (_) {
      if (mounted) {
        final timer = Timer(after, invalidateSelf);
        onDispose(timer.cancel);
      }
      rethrow;
    }
  }
}
