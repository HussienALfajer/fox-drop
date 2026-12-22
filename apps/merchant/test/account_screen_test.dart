import 'package:core_auth/testing.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/src/account/account_screen.dart';
import 'package:merchant/src/api.dart';

/// «الحساب» in a container built as `lib/main.dart` builds it: no `retry`, so
/// Riverpod's own applies. Every other harness of the app passes a `retry`
/// that never retries, which hides what a person sees on a failed read.
Future<ProviderContainer> _pump(WidgetTester tester, FakeServer server) async {
  final container = ProviderContainer(
    overrides: [coreApiProvider.overrideWithValue(server.client())],
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: AccountScreen(),
      ),
    ),
  );
  // The answer arrives within a second.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return container;
}

Future<void> _done(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(const SizedBox());
  container.dispose();
}

void main() {
  testWidgets('a failed read says so at once, with «إعادة المحاولة»', (
    tester,
  ) async {
    final server = FakeServer()
      ..on('/v1/merchant/account', [const FakeAnswer(500)]);
    final container = await _pump(tester, server);
    final spinner = find.byType(CircularProgressIndicator).evaluate().length;
    final retry = find.text('إعادة المحاولة').evaluate().length;
    await _done(tester, container);
    expect((spinner: spinner, retry: retry), (spinner: 0, retry: 1));
  });

  testWidgets('a 403 says the account is the owners’, and is read once', (
    tester,
  ) async {
    final server = FakeServer()
      ..on('/v1/merchant/account', [const FakeAnswer(403)]);
    final container = await _pump(tester, server);
    final spinner = find.byType(CircularProgressIndicator).evaluate().length;
    final reads = server.to('/v1/merchant/account').length;
    await _done(tester, container);
    expect((spinner: spinner, reads: reads), (spinner: 0, reads: 1));
  });
}
