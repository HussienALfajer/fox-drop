import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

// CU U54, CA §9.5 (slice D.22a): what the customer will have in hand, and the
// change the captain prepares before the door.
Map<String, Object?> _payWith(String change) => {
  'amount': '5000',
  'currency': 'USD',
  'change': change,
};

const _currencyOnly = 'الزبون سيدفع بـ \$';
const _withChange = 'مع الزبون 50 \$. جهّز الباقي: 40 \$';
const _exact = 'مع الزبون المبلغ تماماً: 50 \$';

const _steps = [
  ('to the restaurant', 'accepted', 'assigned'),
  ('at the restaurant', 'accepted', 'at_merchant'),
  ('waiting for the pickup', 'accepted', 'pickup_pending'),
  ('to the customer', 'picked_up', 'picked_up'),
  ('at the customer', 'arrived', 'at_customer'),
];

void main() {
  for (final (step, status, track) in _steps) {
    Map<String, Object?> order({
      Map<String, Object?>? payWith,
      int version = 3,
    }) => orderJson(
      status: status,
      track: track,
      version: version,
      pickedUp: status != 'accepted',
      request: track == 'pickup_pending' ? requestJson() : null,
      payWith: payWith,
    );

    Future<TestApp> open(
      WidgetTester tester,
      Map<String, Object?> shown,
    ) async {
      final app = TestApp();
      app.work(
        availability: [availabilityJson(state: 'busy')],
        orders: [shown],
      );
      await app.pump(tester);
      await app.live(tester);
      return app;
    }

    testWidgets('$step: says the change to prepare, in place of the currency '
        'alone', (tester) async {
      final app = await open(tester, order(payWith: _payWith('4000')));
      expect(find.text(_withChange), findsOneWidget);
      expect(find.text(_currencyOnly), findsNothing);
      await app.done(tester);
    });

    testWidgets('$step: says that the customer has the exact amount', (
      tester,
    ) async {
      final app = await open(tester, order(payWith: _payWith('0')));
      expect(find.text(_exact), findsOneWidget);
      expect(find.textContaining('جهّز الباقي'), findsNothing);
      expect(find.text(_currencyOnly), findsNothing);
      await app.done(tester);
    });

    testWidgets('$step: drops the amount once an edit raised the total above '
        'it', (tester) async {
      final app = await open(tester, order(payWith: _payWith('4000')));
      app.work(
        availability: [availabilityJson(state: 'busy')],
        orders: [order(version: 9)],
      );
      app.transport.event('order.edited', 9);
      await app.settle(tester);
      expect(find.textContaining('مع الزبون'), findsNothing);
      // The currency stays where CA §9.5 shows it: on the way to the customer
      // and at the door.
      expect(
        find.text(_currencyOnly),
        status == 'accepted' ? findsNothing : findsOneWidget,
      );
      await app.done(tester);
    });
  }
}
