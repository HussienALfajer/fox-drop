import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:customer/src/restaurant/category_tabs.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

// CU §4.5: what waits has the real page's heights, so nothing jumps when the
// restaurant arrives.
void main() {
  // The test font is twice as wide as the real one: a wide phone keeps each text
  // on one line.
  for (final size in const [Size(800, 844), Size(800, 640)]) {
    testWidgets('nothing jumps as the page arrives, '
        '${size.width.round()} × ${size.height.round()}', (tester) async {
      final app = TestApp()..keepPlace();
      app.server.on('/v1/customer/restaurants/$shamId', [
        FakeAnswer(200, shamPage()),
      ]);
      await app.pump(tester, size: size);
      final gate = app.server.gate = Completer<void>();
      unawaited(
        app.container.read(routerProvider).push('/restaurants/$shamId'),
      );
      await settle(tester);
      final logo = tester.getRect(find.byKey(const Key('bone-logo')));
      final tabs = tester.getRect(find.byKey(const Key('bone-tabs')));

      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const Key('restaurant-logo'))), logo);
      expect(tester.getRect(find.byType(CategoryTabs)), tabs);
      await app.done(tester);
    });
  }
}
