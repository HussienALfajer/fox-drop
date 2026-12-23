import 'package:core_auth/core_auth.dart';
import 'package:core_auth/testing.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/src/account/account_screen.dart';
import 'package:merchant/src/api.dart';

/// «الحساب» in the container `lib/main.dart` runs ([appContainer]): what a
/// person sees on a failed read.
Future<void> _pump(WidgetTester tester, FakeServer server) async {
  await tester.pumpWidget(
    TestScope(
      container: appContainer(
        overrides: [coreApiProvider.overrideWithValue(server.client())],
      ),
      child: const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: AccountScreen(),
      ),
    ),
  );
  // The answer arrives within a second.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('a failed read says so at once, with «إعادة المحاولة»', (
    tester,
  ) async {
    final server = FakeServer()
      ..on('/v1/merchant/account', [const FakeAnswer(500)]);
    await _pump(tester, server);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });

  testWidgets('a 403 says the account is the owners’, and is read once', (
    tester,
  ) async {
    final server = FakeServer()
      ..on('/v1/merchant/account', [const FakeAnswer(403)]);
    await _pump(tester, server);
    expect(find.text('الحساب للمالكين فقط.'), findsOneWidget);
    expect(server.to('/v1/merchant/account'), hasLength(1));
  });
}
