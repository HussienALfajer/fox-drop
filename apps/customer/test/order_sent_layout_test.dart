// The head of an order that waits for the restaurant (D.22d, CU §11.1), on a
// phone as most have and on a small one, at 100% and at Android's 130%: nothing
// overflows, and the way back stands over all of it.
import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/orders/order_sent.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'pictures.dart';
import 'support.dart';

const _path = '/v1/customer/orders/$runningId';
const _long = 'مطعم ومشاوي بيت العائلة الحلبية الأصيلة، فرع الكورنيش';

const _small = Size(360, 640);

void main() {
  for (final (size, scale) in [
    (homePhone, 1.0),
    (homePhone, 1.3),
    (_small, 1.0),
    (_small, 1.3),
  ]) {
    for (final (name, answer, sent, down) in [
      ('sent', FakeAnswer(200, {'order': orderJson()}), null, false),
      ('sent-down', FakeAnswer(200, {'order': orderJson()}), null, true),
      ('sent-lost', const FakeAnswer(500), 'مطعم الشام', false),
      ('sent-long', const FakeAnswer(500), _long, false),
    ]) {
      testWidgets('$name at ${size.width.round()} and ${scale}x', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final app = TestApp(signedIn: true);
        app.server
          ..on(_path, [answer])
          ..on('/v1/customer/orders/active', [
            const FakeAnswer(200, {'orders': <Object>[]}),
          ]);
        await app.pump(tester, size: size);
        app.container
            .read(routerProvider)
            .go(
              '/orders/$runningId',
              extra: sent == null
                  ? null
                  : JustSent(restaurant: sent, fromMin: 30, toMin: 40),
            );
        await tester.pumpAndSettle();
        if (down) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -520),
          );
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        final back = tester.getRect(find.byKey(const Key('page-back')));
        expect(back.width, greaterThanOrEqualTo(FoxSize.touch));
        expect(find.byKey(const Key('page-back')).hitTestable(), findsOne);
        await picture(tester, name);
        await app.done(tester);
      });
    }
  }
}
