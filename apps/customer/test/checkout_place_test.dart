// What the review of slice D.22b found in checkout's address and note.
import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart';
import 'package:customer/src/location/pin.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';

const _location = '/v1/customer/location';
const _street = GeoPoint(36.5901, 37.0412);

void main() {
  testWidgets('the word over the card opens the map at a loose position, and a '
      'pin that could not be checked is asked about again', (tester) async {
    final app = await checkoutApp(tester, accuracy: 180);
    await tester.tap(find.text('عدّل الدبوس'));
    await tester.pumpAndSettle();
    expect(app.pinMap.initial, const MapCamera(azaz, streetZoom));

    app.server.on(_location, [const FakeAnswer.none()]);
    app.pinMap.move(const MapCamera(_street, 17));
    await tester.pump();
    await tester.tap(find.byKey(const Key('confirm-pin')));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر الاتصال بالخادم'), findsOneWidget);
    expect(find.text('تعذّر تحديد موقعك الآن'), findsNothing);

    app.server.on(_location, [zoneAnswer('served')]);
    await tester.tap(find.text('إعادة المحاولة').first);
    await tester.pumpAndSettle();
    expect(
      app.server.to(_location).last.uri.queryParameters['latitude'],
      '${_street.latitude}',
    );
    expect(find.text('النقطة التي اخترتها على الخريطة'), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('ready notes of 200 characters go alone, and leave no room', (
    tester,
  ) async {
    final app = await checkoutApp(
      tester,
      addresses: [savedAddress(homeAddressId)],
      notes: {'one': 'ب' * 99, 'two': 'ت' * 99},
    );
    for (final code in ['one', 'two']) {
      final chip = find.byKey(Key('note-$code'));
      await tester.ensureVisible(chip);
      await tester.pumpAndSettle();
      // Wider than the phone: where it starts.
      await tester.tapAt(tester.getTopRight(chip) + const Offset(-30, 24));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.byKey(const Key('write-note')));
    await tester.tap(find.byKey(const Key('write-note')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('الملاحظة أطول من 200 حرفاً'), findsNothing);
    await confirmOrder(tester);
    expect((app.bodyOf(ordersPath)['note']! as String).length, 200);
    await app.done(tester);
  });
}
