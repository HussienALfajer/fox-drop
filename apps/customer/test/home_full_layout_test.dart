import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/browsing/categories.dart';
import 'package:customer/src/home/pull.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'pictures.dart';
import 'support.dart';

String _id(int n) => '00000000-0000-4000-8000-0000000000b$n';
String _category(int n) => '00000000-0000-4000-8000-0000000000c$n';

const _names = [
  'شاورما',
  'مشاوي على الفحم والحطب',
  'عصائر',
  'حلويات شامية',
  'بيتزا',
  'برغر',
  'فطائر ومعجنات',
];
final _categories = [
  for (final (i, name) in _names.indexed) {'id': _category(i), 'name': name},
];

const _longName = 'مطبخ الخضرة للوجبات المنزلية والحلويات الشامية والمشاوي';

/// Every kind of card, with long names and all it may say at once.
final _cards = [
  card(
    _id(1),
    _longName,
    categories: _categories,
    coverKey: 'covers/1.jpg',
    rating: 4.8,
    free: true,
    favourite: true,
    testMode: true,
  ),
  card(_id(2), 'برغر', categories: []),
  card(_id(3), _longName, state: 'busy', categories: _categories),
  card(_id(4), _longName, state: 'paused', rating: 4.25),
  card(
    _id(5),
    _longName,
    state: 'closed',
    opensAt: DateTime.utc(2026, 11, 10, 6).toIso8601String(),
    categories: _categories,
  ),
];

final _home = homeAnswer(
  _cards,
  sections: [
    section('banners'),
    section('categories'),
    section('nearest', ids: [for (var i = 1; i <= 5; i++) _id(i)]),
    section(
      'custom',
      title: 'مختارات الشتاء من مطابخ المدينة القديمة وما حولها من القرى',
      ids: [_id(1), _id(5)],
    ),
    section('offers', ids: [_id(1)]),
  ],
  banners: [
    for (final (i, title) in [
      'وجبة العائلة كلها بسعر واحد طوال هذا الأسبوع',
      'مشاوي',
    ].indexed)
      {
        'id': 'b$i',
        'title': title,
        'imageKey': 'banners/$i.jpg',
        'target': 'restaurant',
        'restaurantIds': [_id(1)],
        'categoryId': null,
        'code': null,
      },
  ],
);

typedef _State = ({
  String name,
  bool signedIn,
  void Function(TestApp app)? before,
  Future<void> Function(WidgetTester tester, TestApp app)? then,
});

_State _state(
  String name, {
  bool signedIn = true,
  void Function(TestApp app)? before,
  Future<void> Function(WidgetTester tester, TestApp app)? then,
}) => (name: name, signedIn: signedIn, before: before, then: then);

Future<void> _choose(WidgetTester tester, TestApp app, int category) async {
  app.container
      .read(chosenCategoryProvider.notifier)
      .choose(_category(category));
  await settle(tester);
}

void _contact(TestApp app) => app.server.on('/v1/customer/contact', [
  const FakeAnswer(200, {
    'phone': '+963944000000',
    'whatsapp': '+963944000001',
  }),
]);

const _message =
    'توقفنا مؤقتاً بسبب العاصفة في المدينة وما حولها. تصفّح المطاعم الآن، '
    'واطلب حين نعود إن شاء الله.';

final _states = [
  _state('the whole home'),
  _state('a guest', signedIn: false),
  _state(
    'pictures that do not come',
    before: (app) => app.image = (_) => FailingImage(),
  ),
  _state('a category', then: (tester, app) => _choose(tester, app, 1)),
  _state(
    'a category without a restaurant that takes orders',
    then: (tester, app) async {
      await _choose(tester, app, 0);
      for (final filter in HomeFilter.values) {
        app.container.read(homeFiltersProvider.notifier).toggle(filter);
      }
      await tester.pumpAndSettle();
    },
  ),
  _state(
    'an emergency stop',
    before: (app) => app.emergencyStop(active: true, browseMessage: _message),
  ),
  _state(
    'a block',
    before: (app) {
      _contact(app);
      app.accountState(block: {'until': null, 'reason': _message});
    },
  ),
  _state(
    'the dues',
    before: (app) {
      _contact(app);
      app.accountState(dues: {'amount': '125000000', 'currency': 'TRY'});
    },
  ),
  _state(
    'a review',
    before: (app) {
      _contact(app);
      app.accountState(reviewStop: true);
    },
  ),
  _state(
    'outside the hours',
    before: (app) =>
        app.platform(hours: (open: false, opensAt: '2026-11-10T06:00:00.000Z')),
  ),
  _state(
    'offline',
    then: (tester, app) async {
      app.server.on('/v1/customer/restaurants', [const FakeAnswer.none()]);
      await pullHome(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('offline-retry')), findsOneWidget);
    },
  ),
  _state(
    'a section of its own',
    then: (tester, app) async {
      await tester.ensureVisible(find.text('عرض الكل').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('عرض الكل').first);
      await tester.pumpAndSettle();
    },
  ),
  _state(
    'no notifications',
    then: (tester, app) async {
      app.server.on('/v1/customer/notifications', [
        const FakeAnswer(200, {'notifications': <Object>[]}),
      ]);
      await tester.tap(find.byKey(const Key('home-bell')));
      await tester.pumpAndSettle();
    },
  ),
];

/// Two orders with long words, one at each end of its way.
final _running = [
  orderJson(
    restaurant: _longName,
    status: 'arrived',
    total: '1249999950',
    captain: const {
      'firstName': 'سامر',
      'vehicle': 'motorbike',
      'atRestaurant': false,
      'canCall': false,
    },
  ),
  orderJson(
    id: otherRunningId,
    restaurantId: _id(2),
    restaurant: _longName,
    placedAt: '2026-11-07T12:10:00.000Z',
    total: '1249999950',
  ),
];

final _past = [
  for (final (i, id) in [_id(1), _id(2), _id(3)].indexed)
    pastOrder(
      i + 1,
      restaurantId: id,
      restaurant: _longName,
      items: const ['شاورما دجاج عربي كبيرة بالجبنة', 'بطاطا', 'عصير', 'كولا'],
      total: 1249999950,
    ),
];

/// D.18e: the running orders, the cart and «اطلب مرة أخرى».
_State _mine(
  String name, {
  List<Map<String, Object?>> orders = const [],
  bool cart = false,
  bool past = false,
  int? category,
}) => _state(
  name,
  before: (app) {
    runs(app, orders);
    ordered(app, past ? _past : const []);
  },
  then: (tester, app) async {
    if (cart) {
      await fillCart(app, lines: [cartLine(quantity: 50, unitPrice: 24999999)]);
    }
    category == null
        ? await settle(tester)
        : await _choose(tester, app, category);
  },
);

final _mineStates = [
  _mine('a cart', cart: true),
  for (final (i, each) in _running.reversed.indexed) ...[
    _mine('the order ${i + 1}', orders: [each]),
    _mine('the order ${i + 1} and a cart', orders: [each], cart: true),
  ],
  _mine(
    'two orders, a cart and past ones',
    orders: _running,
    cart: true,
    past: true,
  ),
  _mine('past orders', past: true),
  _mine('an order in a category', orders: [_running.last], category: 1),
];

const _looks = [
  (Size(390, 844), 1.0),
  (Size(360, 640), 1.0),
  (Size(360, 640), 1.3),
  (Size(390, 844), 1.3),
];

Future<TestApp> _open(
  WidgetTester tester, {
  required Size size,
  required double textScale,
  TextScaler? textScaler,
  bool signedIn = true,
  void Function(TestApp app)? before,
  bool comes = true,
  List<Override> overrides = const [],
}) async {
  final platform = tester.platformDispatcher
    ..textScaleFactorTestValue = textScale;
  addTearDown(platform.clearAllTestValues);
  final app = TestApp(signedIn: signedIn, overrides: overrides)..keepPlace();
  app.server
    ..on('/v1/customer/restaurants', [_home])
    ..on('/v1/customer/categories', [
      FakeAnswer(200, {
        'categories': [
          for (final (i, category) in _categories.indexed)
            listed(
              category.cast<String, String>(),
              drawing: i.isEven ? 'shawarma' : null,
            ),
        ],
      }),
    ]);
  before?.call(app);
  await app.pump(tester, size: size, settle: false, textScaler: textScaler);
  if (comes) {
    await settle(tester);
    // The answer is there: every section and the list count its restaurants.
    expect(find.byKey(const Key('home-loading')), findsNothing);
    expect(find.byKey(const Key('banners'), skipOffstage: false), findsOne);
  }
  return app;
}

void _targets(WidgetTester tester) {
  for (final button in find.byType(FoxPress).evaluate()) {
    final box = button.renderObject! as RenderBox;
    expect(
      box.size.shortestSide,
      greaterThanOrEqualTo(FoxSize.touch),
      reason: '${button.widget}',
    );
  }
}

// D.18d: the home with all it may hold: nothing overflows and every target is
// 48, from its top to its end.
void main() {
  for (final state in [..._states, ..._mineStates]) {
    for (final (size, textScale) in _looks) {
      testWidgets(
        '${state.name}, ${size.width.round()} × ${size.height.round()} at '
        '${(textScale * 100).round()}%',
        (tester) async {
          final app = await _open(
            tester,
            size: size,
            textScale: textScale,
            signedIn: state.signedIn,
            before: state.before,
          );
          await state.then?.call(tester, app);
          expect(tester.takeException(), isNull);
          _targets(tester);
          await picture(tester, state.name);
          for (var i = 0; i < 6; i++) {
            await tester.dragFrom(
              Offset(size.width / 2, size.height * 0.7),
              Offset(0, -size.height * 0.4),
            );
            await settle(tester);
            expect(tester.takeException(), isNull);
            _targets(tester);
            if (state == _states.first) {
              await picture(tester, '${state.name}, down ${i + 1}');
            }
          }
          if (find.byKey(const Key('home-page')).evaluate().isNotEmpty) {
            final scroll = tester
                .widget<CustomScrollView>(find.byKey(const Key('home-page')))
                .controller!;
            expect(scroll.offset, greaterThan(0));
          }
          await app.done(tester);
        },
      );
    }
  }

  for (final (size, textScale) in _looks) {
    testWidgets('loading, then the home, ${size.height.round()} at '
        '${(textScale * 100).round()}%', (tester) async {
      late final Completer<void> gate;
      final app = await _open(
        tester,
        size: size,
        textScale: textScale,
        comes: false,
        before: (app) => gate = app.server.gate = Completer<void>(),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byKey(const Key('home-loading')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await picture(tester, 'loading');
      gate.complete();
      app.server.gate = null;
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-loading')), findsNothing);
      expect(find.byKey(const Key('banners')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await app.done(tester);
    });
  }

  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets("nothing overflows at ${size.height.round()} with Android's "
        'curve of large text', (tester) async {
      final app = await _open(
        tester,
        size: size,
        textScale: 1.3,
        textScaler: const AndroidTextCurve(),
      );
      for (var i = 0; i < 8; i++) {
        expect(tester.takeException(), isNull);
        await tester.dragFrom(
          Offset(size.width / 2, size.height * 0.7),
          Offset(0, -size.height * 0.4),
        );
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      await app.done(tester);
    });
  }

  testWidgets('film: a category opens', (tester) async {
    final app = await _open(tester, size: const Size(390, 844), textScale: 1);
    await film(
      tester,
      'a category opens',
      (_) => tester.tap(find.byKey(Key('category-${_category(1)}'))),
    );
    await app.done(tester);
  });

  testWidgets('film: the categories come', (tester) async {
    final answer = Completer<void>();
    final app = await _open(
      tester,
      size: const Size(390, 844),
      textScale: 1,
      comes: false,
      overrides: [
        categoriesProvider.overrideWith((ref) async* {
          await answer.future;
          yield [
            for (final (i, name) in _names.indexed)
              Category(
                (category) => category
                  ..id = _category(i)
                  ..name = name,
              ),
          ];
        }),
      ],
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const Key('categories')), findsNothing);
    await film(tester, 'the categories come', (_) async => answer.complete());
    expect(find.byKey(const Key('categories')), findsOneWidget);
    await app.done(tester);
  });

  testWidgets('film: a pull', (tester) async {
    final app = await _open(tester, size: const Size(390, 844), textScale: 1);
    await film(tester, 'a pull', (frame) async {
      final finger = await tester.startGesture(const Offset(195, 500));
      for (var i = 0; i < 12; i++) {
        await finger.moveBy(const Offset(0, 20));
        await frame();
      }
      await finger.up();
    }, lasts: const Duration(milliseconds: 1200));
    await app.done(tester);
  });

  testWidgets('film: an order opens', (tester) async {
    final app = await _open(
      tester,
      size: const Size(390, 844),
      textScale: 1,
      before: (app) => runs(app, [_running.last]),
    );
    await film(
      tester,
      'an order opens',
      (_) => tester.tap(find.byKey(const Key('order-card-$otherRunningId'))),
    );
    await app.done(tester);
  });

  testWidgets('a pull fills the mark, asks once, and lets the page back', (
    tester,
  ) async {
    final app = await _open(tester, size: const Size(390, 844), textScale: 1);
    final top = tester.getTopLeft(find.byKey(const Key('home-search'))).dy;
    int asked() => app.server.to('/v1/customer/restaurants').length;
    final before = asked();

    // A little, and back: nothing is read.
    await tester.drag(find.byKey(const Key('home-page')), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(asked(), before);

    final finger = await tester.startGesture(const Offset(195, 500));
    await finger.moveBy(const Offset(0, 40));
    await finger.moveBy(const Offset(0, 200));
    await tester.pump();
    expect(find.byType(PullMark), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('home-search'))).dy,
      greaterThan(top + 40),
    );
    expect(asked(), before);
    await finger.up();
    await tester.pumpAndSettle();
    expect(asked(), before + 1);
    expect(tester.getTopLeft(find.byKey(const Key('home-search'))).dy, top);
    await app.done(tester);
  });
}
