import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:customer/src/browsing/browse_cache.dart';
import 'package:customer/src/location/delivery_point.dart';
import 'package:customer/src/location/position.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

const _path = '/v1/customer/restaurants/$shamId';

// CU §9.1, «Before and instead of the page»: what stands there says why.
void main() {
  for (final (name, location, words) in [
    (
      'a place outside every zone',
      zoneAnswer('outside_zones'),
      'خارج منطقة التوصيل حالياً',
    ),
    (
      'a place that no restaurant serves',
      zoneAnswer('no_restaurants'),
      'لا توجد مطاعم توصل إلى موقعك حالياً',
    ),
  ]) {
    testWidgets('$name is not asked for as if none were chosen', (
      tester,
    ) async {
      final app = await itemApp(
        tester,
        open: null,
        before: (app) => app.server.on('/v1/customer/location', [location]),
      );
      expect(find.text(words).hitTestable(), findsOneWidget);
      expect(find.text('أين نوصل طلبك؟').hitTestable(), findsNothing);
      expect(find.text('تغيير العنوان').hitTestable(), findsOneWidget);
      await app.done(tester);
    });
  }

  testWidgets('a place the server did not check is tried again', (
    tester,
  ) async {
    final app = TestApp(
      overrides: [
        positionSourceProvider.overrideWithValue(FakePositionSource()),
      ],
    );
    app.server
      ..on(_path, [FakeAnswer(200, shamPage())])
      ..on('/v1/customer/location', [const FakeAnswer.none()]);
    await app.pump(tester, size: homePhone);
    unawaited(
      app.container.read(deliveryPointProvider.notifier).useCurrentLocation(),
    );
    unawaited(app.container.read(routerProvider).push('/restaurants/$shamId'));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تحميل قائمة المطعم'), findsOneWidget);
    app.server.on('/v1/customer/location', [zoneAnswer('served')]);
    final gate = app.server.gate = Completer<void>();
    await tester.tap(find.text('إعادة المحاولة').hitTestable());
    await settle(tester);
    expect(find.bySemanticsLabel('جارٍ تحميل القائمة'), findsOneWidget);
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(itemRow(shawarmaId, anywhere: true), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('the phone\'s back leaves a page that went under the search', (
    tester,
  ) async {
    final app = TestApp(
      device: MemoryDeviceStore()
        ..values[browsePageKey(shamId)] = BrowseEntry(
          savedAt: DateTime.now(),
          accountId: null,
          point: azaz,
          body: shamPage(),
        ).encode(),
    )..keepPlace();
    app.server.on(_path, [
      const FakeAnswer(404, {'error': 'unknown_restaurant'}),
    ]);
    await app.pump(tester, size: homePhone);
    final gate = app.server.gate = Completer<void>();
    unawaited(app.container.read(routerProvider).push('/restaurants/$shamId'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('menu-search-open')));
    await settle(tester);
    expect(find.byKey(const Key('menu-search')), findsOneWidget);
    gate.complete();
    app.server.gate = null;
    await tester.pumpAndSettle();
    expect(find.text('المطعم غير متاح حالياً'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(app.container.read(routerProvider).state.uri.path, '/');
    await app.done(tester);
  });

  testWidgets('a closed restaurant says too that it does not deliver here', (
    tester,
  ) async {
    final app = await itemApp(
      tester,
      open: null,
      page: shamPage(
        state: 'closed',
        opensAt: DateTime.utc(2027, 1, 5, 6).toIso8601String(),
        deliversHere: false,
      ),
    );
    expect(find.textContaining('مغلق — يفتح'), findsOneWidget);
    expect(find.text('هذا المطعم لا يوصل إلى هذا العنوان'), findsOneWidget);
    expect(find.text('تغيير العنوان'), findsOneWidget);
    await app.done(tester);
  });
}
