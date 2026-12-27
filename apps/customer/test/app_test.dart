import 'package:customer/src/router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// The help, which a guest opens from «حسابي».
Future<void> _openHelp(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('open-account')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('المساعدة'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a guest starts at «أين نوصل طلبك؟», in Arabic, right to left', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester);

    final ask = find.text('أين نوصل طلبك؟');
    expect(ask, findsOneWidget);
    expect(Directionality.of(tester.element(ask)), TextDirection.rtl);
    // A guest's start reads only the version and maintenance (CU §4.2).
    expect(app.server.requests.map((request) => request.uri.path), [
      '/v1/customer/platform',
    ]);
  });

  testWidgets('opens the customer FAQ from Content (CU §13)', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await _openHelp(tester);
    await tester.tap(find.text('كيف أدفع ثمن طلبي؟'));
    await tester.pumpAndSettle();
    expect(find.text('نقداً للكابتن عند الباب.'), findsOneWidget);
  });

  testWidgets('Material’s own labels are Arabic (AP §4.7)', (tester) async {
    final app = TestApp();
    await app.pump(tester);
    await _openHelp(tester);
    expect(find.byTooltip('رجوع'), findsOneWidget);
  });

  testWidgets('answers an unknown route with the not-found screen', (
    tester,
  ) async {
    final app = TestApp();
    await app.pump(tester);
    app.container.read(routerProvider).go('/unknown');
    await tester.pumpAndSettle();

    expect(find.text('الصفحة غير موجودة'), findsOneWidget);
  });
}
