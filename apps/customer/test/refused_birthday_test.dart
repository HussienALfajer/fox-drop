import 'package:core_auth/testing.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/fox/fox.dart';
import 'package:customer/src/fox/fox_scene.dart';
import 'package:customer/src/profile/profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  // CU §5.3: what is wrong is said until it is put right.
  testWidgets('a refused birthday stays refused while a name changes', (
    tester,
  ) async {
    final app = TestApp(signedIn: true);
    app.server.on('/v1/customer/profile', [
      const FakeAnswer(200, {
        'completed': false,
        'profile': null,
        'phone': '+963944123456',
      }),
      const FakeAnswer(400, {'error': 'invalid_birthday'}),
    ]);
    await app.pump(tester);
    final name = find.byKey(const Key('profile-first-name'));
    await tester.enterText(name, 'ليان');
    await tester.tap(find.text('أنثى'));
    await tester.tap(find.byKey(const Key('profile-terms')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختر التاريخ'));
    await tester.pumpAndSettle();
    await turnBirthday(
      tester,
      today: syriaToday(app.container.read(serverClockProvider).now()),
      day: 15,
      month: 3,
      year: 1998,
    );
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('اختر تاريخاً قبل اليوم'), findsOneWidget);

    await tester.enterText(name, 'ليانا');
    await tester.pumpAndSettle();
    expect(find.text('اختر تاريخاً قبل اليوم'), findsOneWidget);
    expect(tester.widget<Fox>(find.byType(Fox)).scene, FoxScene.detailsMissing);
    await app.done(tester);
  });
}
