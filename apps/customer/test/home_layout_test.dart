import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/home/parts.dart';
import 'package:customer/src/home/place_panel.dart';
import 'package:customer/src/location/position.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'pictures.dart';
import 'support.dart';

/// A state of the home, reached as a customer reaches it.
typedef _State = ({
  String name,
  bool signedIn,
  PositionFailure? failure,
  String zone,
  int restaurants,
  List<String> presses,
});

_State _state(
  String name, {
  bool signedIn = false,
  PositionFailure? failure,
  String zone = 'served',
  int restaurants = 200,
  List<String> presses = const ['ask-here'],
}) => (
  name: name,
  signedIn: signedIn,
  failure: failure,
  zone: zone,
  restaurants: restaurants,
  presses: presses,
);

final _states = [
  _state('the first question', presses: const []),
  _state('no permission', failure: PositionFailure.denied),
  _state('no permission for good', failure: PositionFailure.blocked),
  _state('the location service off', failure: PositionFailure.serviceOff),
  _state('no position', failure: PositionFailure.failed),
  _state('no answer', zone: 'none'),
  _state(
    'no permission, with addresses',
    signedIn: true,
    failure: PositionFailure.denied,
  ),
  _state(
    'a permission of the settings, with addresses',
    signedIn: true,
    failure: PositionFailure.blocked,
  ),
  _state('outside every zone', zone: 'outside_zones'),
  _state(
    'a vote that failed',
    zone: 'outside_zones',
    presses: const ['ask-here', 'ask-vote'],
  ),
  _state(
    'a vote thanked',
    zone: 'outside_zones',
    presses: const ['ask-here', 'ask-vote', 'ask-vote'],
  ),
  _state('outside, with addresses', signedIn: true, zone: 'outside_zones'),
  _state('no restaurants', zone: 'no_restaurants'),
  _state('the restaurants did not come', restaurants: 500),
  _state('the restaurants'),
  _state(
    'the panel',
    signedIn: true,
    presses: const ['ask-here', 'place-pill'],
  ),
  _state('the panel of a guest', presses: const ['ask-here', 'place-pill']),
  _state('a guest’s orders', presses: const ['open-my-orders']),
  _state('a guest’s account', presses: const ['open-account']),
  _state('no orders', signedIn: true, presses: const ['open-my-orders']),
  _state('the search without a place', presses: const ['open-search']),
];

/// Presses what a short phone may have under its edge.
Future<void> _press(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<TestApp> _show(
  WidgetTester tester,
  _State state, {
  required Size size,
  double textScale = 1,
  bool still = false,
  Brightness brightness = Brightness.light,
}) async {
  final platform = tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..platformBrightnessTestValue = brightness
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: still,
    );
  addTearDown(platform.clearAllTestValues);
  final failure = state.failure;
  final app = TestApp(
    signedIn: state.signedIn,
    overrides: [
      positionSourceProvider.overrideWithValue(
        FakePositionSource(
          failure == null ? null : (fix: null, failure: failure),
        ),
      ),
    ],
  )..addresses(threeAddresses);
  app.server.on('/v1/customer/location', [
    state.zone == 'none' ? const FakeAnswer.none() : zoneAnswer(state.zone),
  ]);
  app.server.on('/v1/customer/zone-votes', [
    const FakeAnswer.none(),
    const FakeAnswer(200, {'status': 'recorded'}),
  ]);
  app.server.on('/v1/customer/restaurants', [
    FakeAnswer(state.restaurants, {
      'restaurants': [card(shamId, 'مطعم الشام')],
    }),
  ]);
  app.server.on('/v1/customer/orders', [
    const FakeAnswer(200, {'orders': <Object>[], 'next': null}),
  ]);
  await app.pump(tester, size: size);
  for (final key in state.presses) {
    await _press(tester, key);
  }
  return app;
}

// What a phone shows of each state: nothing overflows, every target is 48 and
// what is needed is in reach.
void main() {
  testWidgets('a vote that failed never hides that nothing is delivered here', (
    tester,
  ) async {
    final failed = _states.firstWhere(
      (state) => state.name == 'a vote that failed',
    );
    final app = await _show(
      tester,
      failed,
      size: const Size(360, 640),
      textScale: 1.3,
    );
    expect(find.text('لا نوصل إلى هذا المكان بعد.'), findsOneWidget);
    await app.done(tester);
  });

  for (final state in _states) {
    for (final (size, textScale) in const [
      (Size(390, 844), 1.0),
      (Size(360, 640), 1.0),
      (Size(360, 640), 1.3),
    ]) {
      testWidgets(
        '${state.name}, ${size.width.round()} × ${size.height.round()} at '
        '${(textScale * 100).round()}%',
        (tester) async {
          final app = await _show(
            tester,
            state,
            size: size,
            textScale: textScale,
          );
          expect(tester.takeException(), isNull);
          for (final button in find.byType(FoxPress).evaluate()) {
            final box = button.renderObject! as RenderBox;
            expect(
              box.size.shortestSide,
              greaterThanOrEqualTo(FoxSize.touch),
              reason: '${button.widget}',
            );
          }
          await picture(tester, state.name);
          await app.done(tester);
        },
      );
    }
  }

  for (final (size, textScale) in const [
    (Size(390, 844), 1.0),
    (Size(390, 844), 1.3),
    (Size(360, 640), 1.0),
    (Size(360, 640), 1.3),
  ]) {
    testWidgets('a long name covers nothing under it, ${size.height.round()} '
        'at ${(textScale * 100).round()}%', (tester) async {
      final platform = tester.platformDispatcher
        ..textScaleFactorTestValue = textScale;
      addTearDown(platform.clearAllTestValues);
      final app = TestApp(signedIn: true)
        ..keepPlace(
          accuracyMetres: null,
          addressId: homeAddressId,
          addressName: (label: 'other', custom: 'بيت خالتي أم محمد الجديد'),
          account: accountId,
        )
        ..addresses(const []);
      await app.pump(tester, size: size);
      expect(
        tester.getRect(find.byKey(const Key('place-pill'))).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(const Key('home-search'))).top,
        ),
      );
      await app.done(tester);
    });
  }

  testWidgets('a title on two lines breaks near its middle', (tester) async {
    const title = 'لا توجد مطاعم توصل إلى موقعك حالياً';
    const style = TextStyle(fontSize: 10);
    Future<Size> show(double width) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
            child: SizedBox(
              width: width,
              child: const EvenTitle(title, style: style),
            ),
          ),
        ),
      );
      return tester.getSize(find.text(title));
    }

    final one = await show(700);
    final two = await show(one.width - 10);
    expect(two.height, one.height * 2);
    expect(two.width, lessThan(one.width * 0.65));
  });

  for (final brightness in Brightness.values) {
    testWidgets('with reduced motion nothing moves by ${brightness.name}', (
      tester,
    ) async {
      final app = await _show(
        tester,
        _state('the restaurants', signedIn: true),
        size: const Size(390, 844),
        still: true,
        brightness: brightness,
      );
      await tester.tap(find.byKey(const Key('place-pill')));
      await tester.pump();
      await tester.pump();
      expect(find.byType(PlacePanel), findsOneWidget);
      expect(tester.getSize(find.byType(PlacePanel)).width, 390 - 2 * 12);
      // The small give under the finger alone is left.
      for (var beat = 0; beat < 3; beat++) {
        await tester.pump(FoxMotion.press);
      }
      expect(tester.hasRunningAnimations, isFalse);
      await app.done(tester);
    });
  }
}
