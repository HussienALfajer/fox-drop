import 'dart:convert';

import 'package:core_api/core_api.dart' show Date;
import 'package:core_auth/core_auth.dart';
import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_push/testing.dart';
import 'package:core_storage/core_storage.dart';
import 'package:customer/src/api.dart';
import 'package:customer/src/app.dart';
import 'package:customer/src/auth.dart';
import 'package:customer/src/device.dart';
import 'package:customer/src/home/rolling_digits.dart';
import 'package:customer/src/location/last_place.dart';
import 'package:customer/src/location/pin.dart';
import 'package:customer/src/location/still_map.dart';
import 'package:customer/src/media_image.dart';
import 'package:customer/src/notifications/permission.dart';
import 'package:customer/src/opening_ride/ride.dart';
import 'package:customer/src/orders/captain_map.dart';
import 'package:customer/src/orders/door_ring.dart';
import 'package:customer/src/profile/birthday_sheet.dart';
import 'package:customer/src/sign_in/default_country.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'pictures.dart';

/// Android's own table for text at 130% since version 14: the larger a text, the
/// less it grows.
class AndroidTextCurve extends TextScaler {
  const AndroidTextCurve();

  static const _from = [0.0, 8.0, 10.0, 12.0, 14.0, 18.0, 20.0, 24.0, 30.0];
  static const _to = [0.0, 10.4, 13.0, 15.6, 18.8, 21.6, 23.6, 26.4, 30.0];

  @override
  double scale(double fontSize) {
    final after = _from.indexWhere((size) => size >= fontSize);
    if (after < 0) return fontSize;
    if (after == 0) return 0;
    final part =
        (fontSize - _from[after - 1]) / (_from[after] - _from[after - 1]);
    return _to[after - 1] + part * (_to[after] - _to[after - 1]);
  }

  @override
  double get textScaleFactor => 1.3;
}

const accountId = '00000000-0000-4000-8000-000000000001';

/// A 1×1 transparent PNG, every image's answer in the tests.
final transparentPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

/// A picture that does not come.
class FailingImage extends ImageProvider<FailingImage> {
  @override
  Future<FailingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    FailingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Future.error('no picture'));
}

/// The customer app on a [FakeServer], with memory stores: no server or
/// device needed.
/// A [DoorRinger] a test reads.
class FakeDoorRinger implements DoorRinger {
  bool ringing = false;

  @override
  void ring() => ringing = true;

  @override
  void stop() => ringing = false;
}

/// Turns the open birthday sheet's wheels, as they are read: the day, the
/// month, the year.
Future<void> turnBirthday(
  WidgetTester tester, {
  required Date today,
  int? day,
  int? month,
  int? year,
}) async {
  final wheels = tester
      .widgetList<ListWheelScrollView>(find.byType(ListWheelScrollView))
      .map((wheel) => wheel.controller! as FixedExtentScrollController)
      .toList();
  if (day != null) wheels[0].jumpToItem(day);
  if (month != null) wheels[1].jumpToItem(month);
  if (year != null) wheels[2].jumpToItem(birthdayYears(today).indexOf(year));
  await tester.pumpAndSettle();
}

/// A tall phone, so a sheet's last button is on screen.
const _tallPhone = Size(800, 2400);

class TestApp {
  TestApp({
    bool signedIn = false,
    bool ride = false,
    this.overrides = const [],
    FakeNotificationPermission? permission,
    MemoryDeviceStore? device,
  }) : _plays = ride,
       permission = permission ?? FakeNotificationPermission(allowed: true),
       device = device ?? MemoryDeviceStore() {
    readyNotes({'call_on_arrival': 'اتصل بي عند الوصول'});
    platform();
    terms();
    emergencyStop();
    accountState();
    // AP §9.13: no category unless a test says otherwise.
    server.on('/v1/customer/categories', [
      const FakeAnswer(200, {'categories': <Object?>[]}),
    ]);
    server.on('/v1/customer/status', [
      const FakeAnswer(200, {'status': 'ok', 'serverTime': 1}),
    ]);
    if (signedIn) {
      secure.values['session'] = jsonEncode({
        'accessToken': 'access-0',
        'accessTokenExpiresAt': DateTime.now()
            .add(const Duration(hours: 1))
            .toUtc()
            .toIso8601String(),
        'refreshToken': 'refresh-0',
        'accountId': accountId,
      });
      completedProfile();
    }
  }

  /// Whether the opening scene plays, which a test asks for.
  final bool _plays;

  final server = FakeServer();
  final secure = MemorySecureStore();
  final MemoryDeviceStore device;
  // The phone allows notifications unless a test says otherwise, so no
  // order asks (CU §4.4).
  final FakeNotificationPermission permission;

  /// The image URLs the screens asked for (CU §4.5), answered from memory.
  final mediaUrls = <String>[];

  /// What each of them answers; a test may give a picture that fails.
  ImageProvider Function(String url) image = (url) =>
      drawing ? photo(url) : MemoryImage(transparentPng);

  /// The `tel:` and WhatsApp links the app opened.
  final launched = <Uri>[];

  /// The door ping's sound (CU §11.7).
  final doorRinger = FakeDoorRinger();

  /// The map under the pin (CU §7.1).
  final pinMap = FakePinMap();

  /// The map that does not move: checkout's address, and the far pin.
  final stillMap = FakeStillMap();

  /// Each view the captain's map drew (CU §11.3), the latest last.
  final mapViews = <RouteView>[];
  final List<Override> overrides;
  final transport = FakeTransport();
  late final ProviderContainer container;

  /// The answer of `GET /v1/customer/content` (AP §9.13) with these ready notes
  /// for an order, by their codes.
  void readyNotes(Map<String, String> notes) =>
      server.on('/v1/customer/content', [
        FakeAnswer(200, {
          'reasons': {
            'customer_cancel': <Object?>[],
            'customer_problem': <Object?>[],
            'order_note': [
              for (final MapEntry(key: code, value: label) in notes.entries)
                {'code': code, 'label': label, 'note': 'none'},
            ],
            'restaurant_rating_low': <Object?>[],
            'restaurant_rating_mid': <Object?>[],
            'restaurant_rating_high': <Object?>[],
            'captain_rating_low': <Object?>[],
            'captain_rating_mid': <Object?>[],
            'captain_rating_high': <Object?>[],
          },
          'faq': [
            {
              'question': 'كيف أدفع ثمن طلبي؟',
              'answer': 'نقداً للكابتن عند الباب.',
            },
          ],
        }),
      ]);

  /// The answer of `GET /v1/customer/platform` (CU §4.2, §4.7): no update
  /// and no maintenance unless a test says otherwise.
  void platform({
    String updateNeed = 'none',
    String? updateMessage,
    bool maintenance = false,
    String? maintenanceMessage,
    ({bool open, String? opensAt})? hours,
  }) => server.on('/v1/customer/platform', [
    FakeAnswer(200, {
      'updateNeed': updateNeed,
      'updateMessage': ?updateMessage,
      'maintenance': maintenance,
      'maintenanceMessage': ?maintenanceMessage,
      if (hours != null)
        'hours': {'open': hours.open, 'opensAt': hours.opensAt},
    }),
  ]);

  /// The answer of `GET /v1/customer/emergency-stop` (AP §9.1.6): no stop
  /// unless a test says otherwise.
  void emergencyStop({
    bool active = false,
    String browseMessage = 'نتوقف قليلاً ونعود قريباً',
    String delayNotice = 'قد يتأخر طلبك بسبب ظرف طارئ',
  }) => server.on('/v1/customer/emergency-stop', [
    FakeAnswer(200, {
      'active': active,
      'startedAt': active ? '2026-11-09T09:00:00.000Z' : null,
      'browseMessage': active ? browseMessage : null,
      'delayNotice': active ? delayNotice : null,
    }),
  ]);

  /// The answer of `GET /v1/customer/account-state` (CU §5.5, slice
  /// 2.25a): an account free to order unless a test says otherwise.
  void accountState({
    bool reviewStop = false,
    Map<String, Object?>? block,
    Map<String, Object?>? dues,
    Map<String, Object?>? office,
  }) => server.on('/v1/customer/account-state', [
    FakeAnswer(200, {
      'reviewStop': reviewStop,
      'block': block,
      'dues': dues,
      'office': office,
    }),
  ]);

  /// The answer of `GET /v1/customer/terms` (AP §9.13): version 1, accepted,
  /// unless a test says otherwise.
  void terms({
    int version = 1,
    String body = 'شروط FOX DROP',
    bool pending = false,
  }) => server.on('/v1/customer/terms', [
    FakeAnswer(200, {
      'version': version,
      'body': body,
      'publishedAt': '2026-11-08T09:00:00.000Z',
      'pending': pending,
    }),
  ]);

  /// A served place kept from the last opening (CU §7.1), which the server
  /// still serves.
  void keepPlace({
    GeoPoint point = azaz,
    double? accuracyMetres = 12,
    String zone = 'الحي الشمالي',
    String? addressId,
    AddressName? addressName,
    String? account,
  }) {
    device.values[lastPlaceKey] = LastPlace(
      point: point,
      accuracyMetres: accuracyMetres,
      zoneName: zone,
      addressId: addressId,
      addressName: addressName,
      accountId: account,
    ).encode();
    server
      ..on('/v1/customer/location', [
        FakeAnswer(200, {
          'state': 'served',
          'zone': {'id': '00000000-0000-4000-8000-0000000000a1', 'name': zone},
        }),
      ])
      ..on('/v1/customer/restaurants', [
        const FakeAnswer(200, {'restaurants': <Object>[]}),
      ]);
  }

  /// The signed-in customer's saved addresses (CU §7.3).
  void addresses(List<Map<String, Object?>> addresses) =>
      server.on('/v1/customer/addresses', [
        FakeAnswer(200, {'addresses': addresses}),
      ]);

  /// The profile answer of a customer who completed «أكمل بياناتك».
  void completedProfile() => server.on('/v1/customer/profile', [
    const FakeAnswer(200, {
      'completed': true,
      'phone': '+963944123456',
      'profile': {
        'firstName': 'سارة',
        'lastName': null,
        'gender': 'female',
        'birthday': null,
      },
    }),
  ]);

  /// The answers of a sign-in that succeeds, for a customer who completed
  /// «أكمل بياناتك» or a [fresh] account.
  void signInAnswers({bool fresh = false, int resendAfterSec = 60}) {
    server.on('/v1/customer/auth/code', [codeSent(resendAfterSec)]);
    server.on('/v1/customer/auth/sign-in', [
      FakeAnswer(200, {
        'accountId': accountId,
        'sessionId': '00000000-0000-4000-8000-000000000002',
        'newAccount': fresh,
        ...tokens('1', DateTime.now().add(const Duration(hours: 1))),
      }),
    ]);
    if (fresh) {
      server.on('/v1/customer/profile', [
        const FakeAnswer(200, {
          'completed': false,
          'phone': '+963944123456',
          'profile': null,
        }),
      ]);
    } else {
      completedProfile();
    }
  }

  static FakeAnswer codeSent([int resendAfterSec = 60]) => FakeAnswer(200, {
    'channel': 'whatsapp',
    'resendAfterSec': resendAfterSec,
    'expiresAt': DateTime.now()
        .add(const Duration(minutes: 5))
        .toUtc()
        .toIso8601String(),
  });

  /// On the sign-in screen: the number, «إرسال الرمز», then the code, which
  /// submits by itself. It ends on the verified step.
  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(find.byType(EditableText), '0944123456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('إرسال الرمز'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), '482913');
    await tester.pumpAndSettle();
  }

  /// The verified step ends (about 2.4 s) and the app moves on.
  Future<void> leaveSignIn(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
    // A screen under another (the terms) is built once that one covers it, in
    // the last frame: its request is still to be answered.
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
  }

  /// What a phone gives the app, from memory: `window.dart` runs on it too.
  List<Override> get phone => [
    customerAuth.store.overrideWithValue(secure),
    customerAuth.device.overrideWithValue(device),
    customerAuth.defaultCountry.overrideWith(cityPhoneCountry),
    deviceStoreProvider.overrideWithValue(device),
    realtimeTransportProvider.overrideWithValue(transport),
    notificationPermissionProvider.overrideWithValue(permission),
    doorRingerProvider.overrideWithValue(doorRinger),
    pinMapProvider.overrideWithValue(pinMap.build),
    stillMapProvider.overrideWithValue(stillMap.build),
    routeMapProvider.overrideWithValue(({required view}) {
      mapViews.add(view);
      return const SizedBox.shrink(key: Key('route-map'));
    }),
    customerAuth.launch.overrideWithValue((uri) async {
      launched.add(uri);
      return true;
    }),
  ];

  Future<void> pump(
    WidgetTester tester, {
    Size size = _tallPhone,
    bool settle = true,
    TextScaler? textScaler,
  }) async {
    showPhone(tester, size);
    if (drawing && tester.platformDispatcher.textScaleFactor > 1) {
      textScaler ??= const AndroidTextCurve();
    }
    container = appContainer(
      overrides: [
        authApiProvider.overrideWithValue(server.client()),
        coreApiProvider.overrideWith((ref) {
          final api = server.client();
          api.dio.interceptors.add(customerAuth.interceptor(ref, api.dio));
          return api;
        }),
        mediaBaseProvider.overrideWithValue('https://api.test/media'),
        mediaLoaderProvider.overrideWithValue((url) {
          mediaUrls.add(url);
          return image(url);
        }),
        ...phone,
        if (!_plays) openingRideProvider.overrideWith((ref) => Ride.over()),
        ...overrides,
      ],
    );
    await tester.pumpWidget(
      TestScope(
        container: container,
        child: textScaler == null
            ? const CustomerApp()
            : Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                  child: const CustomerApp(),
                ),
              ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  /// Ends the app inside the test, so live order screens stop their polling
  /// before Flutter checks for pending timers.
  Future<void> done(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    // The home under another screen reads as that one goes: its request is
    // still to be answered.
    await tester.pump(const Duration(milliseconds: 1));
  }

  /// The JSON body of the only request to [path].
  Map<String, dynamic> bodyOf(String path, {int index = 0}) {
    final data = server.to(path)[index].data;
    return (data is String ? jsonDecode(data) : data) as Map<String, dynamic>;
  }
}

/// [text], as `formatMoney` gives it, where its digits roll.
Finder rolling(String text) => find.byWidgetPredicate(
  (widget) => widget is RollingDigits && widget.text == text,
);
