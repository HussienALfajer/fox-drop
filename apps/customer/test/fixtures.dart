import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_push/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/location/position.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/router.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'support.dart';

const shamId = '00000000-0000-4000-8000-0000000000b1';
const nourId = '00000000-0000-4000-8000-0000000000b2';
const shawarmaId = '00000000-0000-4000-8000-0000000000c1';
const falafelId = '00000000-0000-4000-8000-0000000000c2';
const fulId = '00000000-0000-4000-8000-0000000000c3';
const sizeGroupId = '00000000-0000-4000-8000-0000000000d1';
const extrasGroupId = '00000000-0000-4000-8000-0000000000d2';
const normalId = '00000000-0000-4000-8000-0000000000e1';
const largeId = '00000000-0000-4000-8000-0000000000e2';
const cheeseId = '00000000-0000-4000-8000-0000000000e3';
const garlicId = '00000000-0000-4000-8000-0000000000e4';
const runningId = '00000000-0000-4000-8000-0000000000e1';
const otherRunningId = '00000000-0000-4000-8000-0000000000e5';

Map<String, Object?> try_(int minor) => {'amount': '$minor', 'currency': 'TRY'};

Map<String, Object?> _state(String state, {String? opensAt, String? until}) => {
  'state': state,
  'busyMode': false,
  'until': until,
  'opensAt': opensAt,
  'message': null,
};

/// A category as a card names it.
const shawarma = {
  'id': '00000000-0000-4000-8000-0000000000c1',
  'name': 'شاورما',
};
const grills = {'id': '00000000-0000-4000-8000-0000000000c2', 'name': 'مشاوي'};
const juices = {'id': '00000000-0000-4000-8000-0000000000c3', 'name': 'عصائر'};

/// A category as the panel's list answers it.
Map<String, Object?> listed(
  Map<String, String> category, {
  String? imageKey,
  String? drawing,
}) => {...category, 'imageKey': imageKey, 'drawing': drawing};

/// A section of the home's answer.
Map<String, Object?> section(
  String kind, {
  String? title,
  List<String> ids = const [],
}) => {'kind': kind, 'title': title, 'restaurantIds': ids};

/// The home's answer.
FakeAnswer homeAnswer(
  List<Map<String, Object?>> restaurants, {
  List<Map<String, Object?>> sections = const [],
  List<Map<String, Object?>> banners = const [],
}) => FakeAnswer(200, {
  'restaurants': restaurants,
  'sections': sections,
  'banners': banners,
});

/// Pulls the home down and lets it go, as a customer who wants it read again.
Future<void> pullHome(WidgetTester tester) async {
  await tester.drag(find.byKey(const Key('home-page')), const Offset(0, 300));
  await tester.pump();
}

/// The names in the order they stand on the screen, of those [names] that do.
List<String> inOrder(WidgetTester tester, Iterable<String> names) {
  final places = [
    for (final name in names)
      if (find.text(name).evaluate().isNotEmpty)
        (name, tester.getTopLeft(find.text(name).first).dy),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  return [for (final (name, _) in places) name];
}

Map<String, Object?> card(
  String id,
  String name, {
  String state = 'open',
  String? opensAt,
  bool testMode = false,
  bool favourite = false,
  bool free = false,
  List<Map<String, Object?>> categories = const [shawarma],
  String? coverKey,
  num? rating,
}) => {
  'id': id,
  'nameAr': name,
  'nameEn': null,
  'category': 'شاورما',
  'categories': categories,
  'logoKey': null,
  'coverKey': coverKey,
  'rating': rating,
  'ratingCount': rating == null ? null : 20,
  'testMode': testMode,
  'estimate': {'fromMin': 30, 'toMin': 40},
  'deliveryFee': {'fee': free ? null : try_(1000), 'free': free},
  'state': _state(state, opensAt: opensAt),
  'favourite': favourite,
};

/// An option of an item, [delta] over its price.
Map<String, Object?> menuOption(
  String id,
  String name,
  int delta, {
  bool available = true,
}) => {
  'id': id,
  'name': name,
  'priceDelta': try_(delta),
  'available': available,
};

Map<String, Object?> menuGroup(
  String id,
  String name,
  int min,
  int max,
  List<Map<String, Object?>> options,
) => {
  'id': id,
  'name': name,
  'minChoices': min,
  'maxChoices': max,
  'options': options,
};

/// An item of the menu.
Map<String, Object?> menuItem(
  String id,
  String name,
  int price, {
  bool available = true,
  String? reason,
  String? description,
  String? photoKey,
  String? badge,
  Map<String, Object?>? fromPrice,
  List<Map<String, Object?>> groups = const [],
}) => {
  'id': id,
  'name': name,
  'description': description,
  'photoKey': photoKey,
  'badge': ?badge,
  'price': try_(price),
  'fromPrice': fromPrice,
  'available': available,
  'unavailableReason': reason,
  'optionGroups': groups,
};

/// «مطعم الشام»'s page: a shawarma with a required size and optional
/// extras, a falafel off until tomorrow, and a breakfast item outside its
/// window. With [items], those alone; [more] stands over the rest.
Map<String, Object?> shamPage({
  String state = 'open',
  String? opensAt,
  bool deliversHere = true,
  List<Map<String, Object?>>? items,
  Map<String, Object?> more = const {},
}) => {..._sham(state, opensAt, deliversHere, items), ...more};

/// A category of the menu.
Map<String, Object?> menuCategory(
  int n,
  String name,
  List<Map<String, Object?>> items, {
  (int, int)? window,
}) => {
  'id': orderId(800 + n),
  'name': name,
  'window': window == null
      ? null
      : {'startsAt': window.$1, 'endsAt': window.$2},
  'items': items,
};

Map<String, Object?> _sham(
  String state,
  String? opensAt,
  bool deliversHere,
  List<Map<String, Object?>>? items,
) => {
  ...card(shamId, 'مطعم الشام', state: state, opensAt: opensAt),
  'description': null,
  'minimumOrder': try_(10000),
  'freeDeliveryFrom': try_(30000),
  'schedule': [
    {'weekday': 0, 'opensAt': 600, 'closesAt': 1380},
  ],
  'deliversHere': deliversHere,
  'menu': [
    {
      'id': '00000000-0000-4000-8000-0000000000f1',
      'name': 'شاورما',
      'window': null,
      'items':
          items ??
          [
            menuItem(
              shawarmaId,
              'شاورما دجاج',
              5000,
              groups: [
                menuGroup(sizeGroupId, 'الحجم', 1, 1, [
                  menuOption(normalId, 'عادي', 0),
                  menuOption(largeId, 'كبير', 1000),
                ]),
                menuGroup(extrasGroupId, 'إضافات', 0, 2, [
                  menuOption(cheeseId, 'جبنة', 500),
                  menuOption(garlicId, 'ثوم', 0, available: false),
                ]),
              ],
            ),
            menuItem(
              falafelId,
              'فلافل',
              3000,
              available: false,
              reason: 'tomorrow',
            ),
          ],
    },
    if (items == null)
      {
        'id': '00000000-0000-4000-8000-0000000000f2',
        'name': 'فطور',
        'window': {'startsAt': 360, 'endsAt': 720},
        'items': [
          menuItem(fulId, 'فول', 4000, available: false, reason: 'window'),
        ],
      },
  ],
};

/// The row of [id] on a restaurant's page, or with [anywhere] also when it is
/// out of the screen.
Finder itemRow(String id, {bool anywhere = false}) =>
    find.byKey(Key('item-$id'), skipOffstage: !anywhere);

/// An option on the item's page.
Finder itemOption(String id) => find.byKey(Key('option-$id'));

/// Brings [what] to the middle of its page, clear of what floats over the top
/// and the bottom.
Future<void> bringIn(WidgetTester tester, Finder what) async {
  await Scrollable.ensureVisible(tester.element(what), alignment: 0.5);
  await tester.pumpAndSettle();
}

final itemAdd = find.byKey(const Key('item-add'));
final itemMore = find.byKey(const Key('stepper-more'));
final itemLess = find.byKey(const Key('stepper-less'));

/// A phone on the page of «مطعم الشام» with [page], and with [open] on that
/// item's page.
Future<TestApp> itemApp(
  WidgetTester tester, {
  Map<String, Object?>? page,
  String? open = shawarmaId,
  Size size = homePhone,
  double textScale = 1,
  TextScaler? textScaler,
  bool still = false,
  bool signedIn = false,
  List<Override> overrides = const [],
  Future<void> Function(TestApp app)? cart,
  void Function(TestApp app)? before,
  MemoryDeviceStore? device,
}) async {
  final platform = tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: still,
    );
  addTearDown(platform.clearAllTestValues);
  final app = TestApp(signedIn: signedIn, overrides: overrides, device: device)
    ..keepPlace(account: signedIn ? accountId : null);
  app.server.on('/v1/customer/restaurants/$shamId', [
    FakeAnswer(200, page ?? shamPage()),
  ]);
  // The cart counts for itself: no answer at all would say that the restaurant
  // is gone.
  app.server.on(quotePath, [const FakeAnswer(500)]);
  before?.call(app);
  await app.pump(tester, size: size, textScaler: textScaler);
  await cart?.call(app);
  unawaited(app.container.read(routerProvider).push('/restaurants/$shamId'));
  await tester.pumpAndSettle();
  if (open != null) {
    // On a short phone with a large text the row is not built yet.
    await tester.scrollUntilVisible(
      itemRow(open),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(itemRow(open));
    await tester.pumpAndSettle();
    await tester.tap(itemRow(open));
    await tester.pumpAndSettle();
  }
  return app;
}

/// A customer in Azaz with the restaurants answered, on home.
Future<TestApp> browsingApp(
  WidgetTester tester, {
  bool signedIn = false,
  Map<String, Object?>? page,
  void Function(TestApp app)? before,
  FakePositionSource? position,
}) async {
  final app = TestApp(
    signedIn: signedIn,
    overrides: [
      positionSourceProvider.overrideWithValue(
        position ?? FakePositionSource(),
      ),
    ],
  );
  app.server.on('/v1/customer/location', [
    const FakeAnswer(200, {
      'state': 'served',
      'zone': {
        'id': '00000000-0000-4000-8000-0000000000a1',
        'name': 'الحي الشمالي',
      },
    }),
  ]);
  app.server.on(quotePath, [const FakeAnswer(500)]);
  app.server.on('/v1/customer/restaurants', [
    FakeAnswer(200, {
      'restaurants': [
        card(shamId, 'مطعم الشام'),
        card(
          nourId,
          'مطعم النور',
          state: 'closed',
          opensAt: DateTime.utc(2026, 11, 8, 6).toIso8601String(),
        ),
      ],
      // CU §8.1: the categories' row; no restaurant section unless a test
      // says otherwise.
      'sections': [
        {'kind': 'categories', 'title': null, 'restaurantIds': <Object?>[]},
      ],
    }),
  ]);
  app.server.on('/v1/customer/restaurants/$shamId', [
    FakeAnswer(200, page ?? shamPage()),
  ]);
  before?.call(app);
  await app.pump(tester);
  await tester.tap(find.text('استخدم موقعي الحالي'));
  await tester.pumpAndSettle();
  return app;
}

Future<void> openSham(WidgetTester tester) async {
  await tester.tap(find.text('مطعم الشام'));
  await tester.pumpAndSettle();
}

/// Adds a large shawarma with cheese, twice, from the restaurant page.
Future<void> addShawarma(WidgetTester tester) async {
  await tester.tap(find.text('شاورما دجاج'));
  await tester.pumpAndSettle();
  await tester.tap(itemOption(largeId));
  await tester.tap(itemOption(cheeseId));
  await tester.tap(itemMore);
  await tester.pump();
  await tester.tap(itemAdd);
  await tester.pumpAndSettle();
}

const homeAddressId = '00000000-0000-4000-8000-000000000201';
const workAddressId = '00000000-0000-4000-8000-000000000202';
const farAddressId = '00000000-0000-4000-8000-000000000203';

/// A saved address as the list answers it; outside every zone when
/// [neighbourhood] is null.
Map<String, Object?> savedAddress(
  String id, {
  String label = 'home',
  String? customLabel,
  double latitude = 36.5866,
  String? neighbourhood = 'حي المحطة',
}) => {
  'id': id,
  'location': {'latitude': latitude, 'longitude': 37.0463},
  'label': label,
  'customLabel': customLabel,
  'street': 'شارع القلعة، بناء 4',
  'floor': null,
  'landmark': 'قرب جامع النور',
  'contactPhone': null,
  'recipientName': null,
  'directions': null,
  'isDefault': id == homeAddressId,
  'neighbourhood': neighbourhood,
};

/// «البيت», «العمل», and «بيت أهلي» outside every zone.
final threeAddresses = [
  savedAddress(homeAddressId),
  savedAddress(workAddressId, label: 'work', latitude: 36.5901),
  savedAddress(
    farAddressId,
    label: 'other',
    customLabel: 'بيت أهلي',
    neighbourhood: null,
  ),
];

/// The zone check's answer.
FakeAnswer zoneAnswer(String state, {String? zone = 'حي المحطة'}) =>
    FakeAnswer(200, {
      'state': state,
      'zone': state == 'outside_zones' || zone == null
          ? null
          : {'id': '00000000-0000-4000-8000-0000000000a1', 'name': zone},
    });

/// An order as its own read and the list of the running ones answer it.
Map<String, Object?> orderJson({
  String id = runningId,
  String restaurantId = shamId,
  String restaurant = 'مطعم الشام',
  String placedAt = '2026-11-07T12:00:00.000Z',
  String status = 'placed',
  int version = 1,
  Map<String, Object?>? captain,
  Map<String, Object?>? cancellation,
  Map<String, Object?>? rejection,
  Map<String, Object?>? outcome,
  List<Map<String, Object?>>? lines,
  String? promisedAt,
  Map<String, Object?>? itemReport,
  List<Map<String, Object?>> removedLines = const [],
  Map<String, Object?>? doorPing,
  String? recipient,
  String? promoCode,
  String discount = '0',
  String total = '14000',
  Map<String, Object?>? redeliveryOf,
  Map<String, Object?>? delivery,
  List<Map<String, Object?>> timeline = const [],
  String rounding = '0',
  String? payIn,
  bool orderAgain = false,
  String? lateApologyAt,
}) => {
  'lateApologyAt': lateApologyAt,
  'id': id,
  'number': '10423',
  'redeliveryOf': redeliveryOf,
  'status': status,
  'version': version,
  'placedAt': placedAt,
  'promisedAt': promisedAt,
  'cancellation': cancellation,
  'rejection': rejection,
  'outcome': outcome,
  'delivery': delivery,
  'itemReport': itemReport,
  'doorPing': doorPing,
  'restaurant': {'id': restaurantId, 'nameAr': restaurant, 'nameEn': null},
  'captain': captain,
  'currency': 'TRY',
  'money': {
    'itemsValue': '13000',
    'deliveryFee': '1000',
    'deliveryFree': false,
    'discount': discount,
    'rounding': rounding,
    'total': total,
  },
  'promoCode': promoCode,
  'equivalents': <Object>[],
  'lines':
      lines ??
      [
        {
          'position': 0,
          'itemId': shawarmaId,
          'name': 'شاورما دجاج',
          'quantity': 2,
          'note': null,
          'options': <Object>[],
          'unitPrice': '6500',
          'lineTotal': '13000',
          'added': false,
          'quantityBefore': null,
        },
      ],
  'removedLines': removedLines,
  'timeline': timeline,
  'orderAgain': orderAgain,
  'edited': removedLines.isNotEmpty,
  'payIn': payIn,
  'note': null,
  'estimate': {'fromMin': 30, 'toMin': 40},
  'address': {
    'location': {'latitude': 36.5862, 'longitude': 37.0463},
    'neighbourhood': 'الحي الشمالي',
    'label': null,
    'customLabel': null,
    'street': 'شارع القلعة، بناء 4',
    'floor': null,
    'landmark': 'قرب جامع النور',
    'recipientName': recipient,
    'directions': null,
  },
};

String orderId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

/// An order as «طلباتي» lists it.
Map<String, Object?> pastOrder(
  int n, {
  String status = 'delivered',
  bool active = false,
  bool redelivery = false,
  String restaurantId = shamId,
  String restaurant = 'مطعم الشام',
  DateTime? placedAt,
  List<String> items = const ['شاورما'],
  int total = 14000,
}) => {
  'id': orderId(n),
  'number': '${10400 + n}',
  'restaurant': {'id': restaurantId, 'nameAr': restaurant, 'nameEn': null},
  'placedAt': (placedAt ?? DateTime.utc(2026, 11, 7, 12)).toIso8601String(),
  'status': status,
  'active': active,
  'total': try_(total),
  'redelivery': redelivery,
  'lines': [
    for (final item in items) {'name': item, 'quantity': 2},
  ],
  'orderAgain': !active && !redelivery,
};

/// The running orders, in their list and each as its own read answers it.
void runs(TestApp app, List<Map<String, Object?>> orders) {
  app.server.on('/v1/customer/orders/active', [
    FakeAnswer(200, {'orders': orders}),
  ]);
  for (final order in orders) {
    answers(app, order);
  }
}

/// What the server answers of [order] from now on.
void answers(TestApp app, Map<String, Object?> order) =>
    app.server.on('/v1/customer/orders/${order['id']}', [
      FakeAnswer(200, {'order': order}),
    ]);

/// The page of «طلباتي» that the home reads.
void ordered(TestApp app, List<Map<String, Object?>> orders) =>
    app.server.on('GET /v1/customer/orders', [
      FakeAnswer(200, {'orders': orders, 'next': null}),
    ]);

/// Lets what moves come to its place. The fox of a running order never rests,
/// so `pumpAndSettle` would wait for him.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const homePhone = Size(390, 844);

/// The home of a customer whose place is kept, with restaurants enough to be
/// scrolled.
Future<TestApp> homeApp(
  WidgetTester tester, {
  bool signedIn = true,
  Size size = homePhone,
  double textScale = 1,
  bool still = false,
  FakeAnswer? home,
  List<Map<String, Object?>> orders = const [],
  List<Map<String, Object?>> past = const [],
  List<Override> overrides = const [],
  void Function(TestApp app)? before,
}) async {
  final platform = tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: still,
    );
  addTearDown(platform.clearAllTestValues);
  final app = TestApp(signedIn: signedIn, overrides: overrides)
    ..keepPlace(account: signedIn ? accountId : null);
  app.server
    ..on('/v1/customer/restaurants', [
      home ??
          homeAnswer(
            [
              card(shamId, 'مطعم الشام'),
              card(nourId, 'مطعم النور'),
              for (var i = 3; i < 9; i++) card(orderId(900 + i), 'مطعم $i'),
            ],
            sections: [section('categories')],
          ),
    ])
    ..on('/v1/customer/restaurants/$shamId', [FakeAnswer(200, shamPage())]);
  runs(app, orders);
  ordered(app, past);
  before?.call(app);
  await app.pump(tester, size: size, settle: false);
  await settle(tester);
  return app;
}

/// Scrolls the home by [distance]; back with a negative one.
Future<void> scrollHome(WidgetTester tester, double distance) async {
  await tester.drag(find.byKey(const Key('home-page')), Offset(0, -distance));
  await settle(tester);
}

/// A line of the cart: [unitPrice] in minor units, and its [options] by their
/// ids.
CartLine cartLine({
  int quantity = 1,
  int unitPrice = 6500,
  String? note,
  String item = shawarmaId,
  String name = 'شاورما دجاج',
  Map<String, String> options = const {},
}) => CartLine(
  itemId: item,
  name: name,
  optionIds: [...options.keys],
  optionNames: [...options.values],
  quantity: quantity,
  note: note,
  unitPrice: '$unitPrice',
  currency: 'TRY',
);

/// A problem of a quote; [line] is its place in the cart.
Map<String, Object?> problem(
  String code, {
  int? line,
  List<String> options = const [],
  DateTime? opensAt,
  String? message,
  String? refusal,
  int? amount,
  DateTime? until,
}) => {
  'code': code,
  'line': line,
  'optionIds': options,
  'opensAt': opensAt?.toIso8601String(),
  'message': message,
  'refusal': refusal,
  'amount': amount == null ? null : try_(amount),
  'until': until?.toIso8601String(),
};

/// A code of «الأكواد المتاحة لك»: what it [saves] on this cart, or what its
/// minimum still lacks.
Map<String, Object?> codeJson(
  String code, {
  String kind = 'percentage',
  int? percentBp,
  int? amount,
  int? maxDiscount,
  int? minOrder,
  Map<String, Object?>? hours,
  bool personal = false,
  int? saves,
  int? lacks,
}) => {
  'code': code,
  'personal': personal,
  'kind': kind,
  'percentBp': percentBp,
  'amount': amount?.toString(),
  'maxDiscount': maxDiscount?.toString(),
  'minOrder': minOrder?.toString(),
  'hours': hours,
  'validTo': '2027-01-15T18:00:00.000Z',
  'discount': saves?.toString(),
  'missing': lacks?.toString(),
};

/// The server's answer for [lines], counted as it counts (`quote.ts`): a line
/// without a price in [prices] is in no amount. [prices] are by the line's
/// place, where they are not the ones the phone knows, [equivalents] the total in
/// the other currencies, and [code] the one that applies, with its [discount].
Map<String, Object?> quoteFor(
  List<CartLine> lines, {
  String version = 'v1',
  Map<String, int> equivalents = const {},
  String? code,
  int discount = 0,
  bool codeAboveItems = false,
  List<Map<String, Object?>> codes = const [],
  (String, int)? suggested,
  Map<int, int?> prices = const {},
  List<Map<String, Object?>> problems = const [],
  int fee = 2000,
  int minimum = 15000,
  int? maximum = 300000,
  int? free = 40000,
  int rounding = 0,
  String state = 'open',
  DateTime? opensAt,
  DateTime? until,
  String? message,
}) {
  int? unit(int at) =>
      prices.containsKey(at) ? prices[at] : int.parse(lines[at].unitPrice);
  final worth = [
    for (final (at, line) in lines.indexed) (unit(at) ?? 0) * line.quantity,
  ].fold(0, (sum, each) => sum + each);
  final paid = free != null && worth >= free ? 0 : fee;
  int left(int limit) => worth < limit ? limit - worth : 0;
  return {
    'version': version,
    'restaurant': {
      'id': shamId,
      ..._state(
        state,
        opensAt: opensAt?.toIso8601String(),
        until: until?.toIso8601String(),
      ),
      'message': message,
    },
    'lines': [
      for (final (at, line) in lines.indexed)
        {
          'itemId': line.itemId,
          'name': line.name,
          'quantity': line.quantity,
          'note': line.note,
          'options': <Object>[],
          'unitPrice': unit(at)?.toString(),
          'lineTotal': unit(at) == null ? null : '${unit(at)! * line.quantity}',
        },
    ],
    'currency': 'TRY',
    'money': {
      'itemsValue': '$worth',
      'deliveryFee': '$paid',
      'fullDeliveryFee': '$fee',
      'deliveryFree': paid == 0,
      'discount': '$discount',
      'rounding': '$rounding',
      'total': '${worth + paid - discount + rounding}',
    },
    'promoCode': code == null
        ? null
        : {
            'code': code,
            'kind': 'fixed_amount',
            'discount': '$discount',
            'fixedAmountAboveItems': codeAboveItems,
          },
    'availableCodes': codes,
    'suggestedCode': switch (suggested) {
      (final code, final saves) => {'code': code, 'discount': '$saves'},
      null => null,
    },
    'equivalents': [
      for (final MapEntry(key: currency, value: amount) in equivalents.entries)
        {'amount': '$amount', 'currency': currency},
    ],
    'payIn': null,
    'estimate': {'fromMin': 30, 'toMin': 40},
    'minimumOrder': {
      ...try_(minimum),
      'reached': worth >= minimum,
      'missing': '${left(minimum)}',
    },
    'maximumOrder': maximum == null
        ? null
        : {
            ...try_(maximum),
            'exceeded': worth > maximum,
            'excess': '${worth > maximum ? worth - maximum : 0}',
          },
    'freeDelivery': free == null
        ? null
        : {
            'threshold': '$free',
            'reached': worth >= free,
            'missing': '${left(free)}',
          },
    'rates': <Object>[],
    'problems': [
      if (worth < minimum) problem('below_minimum_order'),
      if (maximum != null && worth > maximum) problem('above_maximum_order'),
      ...problems,
    ],
  };
}

const quotePath = '/v1/customer/quote';

/// A phone on the cart, opened from the home or, with [over], from the
/// restaurant's page. The quote answers for [lines] unless [quotes] say what.
Future<TestApp> cartApp(
  WidgetTester tester,
  List<CartLine> lines, {
  List<FakeAnswer>? quotes,
  Map<String, Object?>? page,
  bool over = false,
  String restaurant = 'مطعم الشام',
  String? code,
  Size size = homePhone,
  double textScale = 1,
  TextScaler? textScaler,
  bool still = false,
  bool place = true,
  bool rests = true,
  MemoryDeviceStore? device,
  List<Override> overrides = const [],
  void Function(TestApp app)? before,
}) async {
  final platform = tester.platformDispatcher
    ..textScaleFactorTestValue = textScale
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
      disableAnimations: still,
    );
  addTearDown(platform.clearAllTestValues);
  final app = TestApp(overrides: overrides, device: device);
  if (place) app.keepPlace();
  app.server
    ..on('/v1/customer/restaurants/$shamId', [
      FakeAnswer(200, page ?? shamPage()),
    ])
    ..on(quotePath, quotes ?? [FakeAnswer(200, quoteFor(lines))]);
  before?.call(app);
  await app.pump(tester, size: size, textScaler: textScaler);
  if (lines.isNotEmpty) {
    await fillCart(app, restaurant: restaurant, lines: lines);
    if (code != null) {
      await app.container.read(cartProvider.notifier).setCode(code);
    }
  }
  final router = app.container.read(routerProvider);
  if (over) {
    unawaited(router.push('/restaurants/$shamId'));
    await tester.pumpAndSettle();
  }
  unawaited(router.push('/cart'));
  rests ? await tester.pumpAndSettle() : await settle(tester);
  return app;
}

/// The ready notes the panel starts with, by their codes (AP §9.13).
const readyNotes = {
  'call_on_arrival': 'اتصل بي عند الوصول',
  'do_not_knock': 'لا تطرق الباب',
  'send_cutlery': 'أرسلوا أدوات طعام',
  'no_cutlery': 'لا أحتاج أدوات طعام',
};

/// A phone on checkout, opened from the cart, for a customer whose place is
/// kept: the phone's own, as exact as [accuracy] says (a point on the map when
/// null). An order that is sent has no answer unless [before] gives one, so
/// checkout stays.
Future<TestApp> checkoutApp(
  WidgetTester tester, {
  bool signedIn = true,
  List<Map<String, Object?>> addresses = const [],
  double? accuracy = 12,
  String zone = 'حي المحطة',
  List<CartLine>? lines,
  Map<String, String> notes = readyNotes,
  FakePositionSource? position,
  String restaurant = 'مطعم الشام',
  String? code,
  Size size = homePhone,
  double textScale = 1,
  MemoryDeviceStore? device,
  FakeNotificationPermission? permission,
  List<Override> overrides = const [],
  bool rests = true,
  void Function(TestApp app)? before,
}) async {
  final platform = tester.platformDispatcher
    ..textScaleFactorTestValue = textScale;
  addTearDown(platform.clearAllTestValues);
  final app =
      TestApp(
          signedIn: signedIn,
          device: device,
          permission: permission,
          overrides: [
            positionSourceProvider.overrideWithValue(
              position ?? FakePositionSource(),
            ),
            ...overrides,
          ],
        )
        ..keepPlace(zone: zone, accuracyMetres: accuracy)
        ..addresses(addresses)
        ..readyNotes(notes);
  final cart = lines ?? [cartLine(quantity: 3)];
  app.server
    ..on('/v1/customer/restaurants/$shamId', [FakeAnswer(200, shamPage())])
    ..on(quotePath, [FakeAnswer(200, quoteFor(cart))])
    ..on(ordersPath, [const FakeAnswer.none()]);
  before?.call(app);
  await app.pump(tester, size: size);
  if (cart.isNotEmpty) {
    await fillCart(app, restaurant: restaurant, lines: cart);
    await app.container.read(cartProvider.notifier).setCode(code);
  }
  final router = app.container.read(routerProvider);
  unawaited(router.push('/cart'));
  await tester.pumpAndSettle();
  unawaited(router.push('/checkout'));
  rests ? await tester.pumpAndSettle() : await settle(tester);
  return app;
}

const ordersPath = 'POST /v1/customer/orders';

/// Checkout's one button, over the foot of its page.
final checkoutNext = find.byKey(const Key('confirm-order'));
bool checkoutNextOn(WidgetTester tester) =>
    tester.widget<FoxPress>(checkoutNext).onPressed != null;

Future<void> confirmOrder(WidgetTester tester) async {
  await tester.tap(checkoutNext);
  await tester.pumpAndSettle();
}

/// The two fields that every address has.
Future<void> fillAddress(WidgetTester tester) async {
  for (final (key, text) in [
    ('address-street', 'شارع القلعة، بناء 4'),
    ('address-landmark', 'قرب جامع النور'),
  ]) {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.enterText(find.byKey(Key(key)), text);
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// The cart's own button, and whether it can be pressed.
final cartNext = find.byKey(const Key('cart-continue'));
bool cartNextOn(WidgetTester tester) =>
    tester.widget<FoxPress>(cartNext).onPressed != null;

/// «−» or «+» of a line of the cart: `less` or `more`.
Finder cartStep(int line, String side) => find.descendant(
  of: find.byKey(Key('cart-line-$line')),
  matching: find.byKey(Key('stepper-$side')),
);

/// Until a changed cart is asked for: presses that come together are asked
/// once.
Future<void> asked(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

/// Fills the cart from «مطعم الشام», or another restaurant.
Future<void> fillCart(
  TestApp app, {
  String restaurantId = shamId,
  String restaurant = 'مطعم الشام',
  List<CartLine>? lines,
}) => app.container
    .read(cartProvider.notifier)
    .replaceWith(restaurantId, restaurant, lines ?? [cartLine()]);
