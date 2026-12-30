// Checkout's address and note (CU §7.3 to §7.5, §10.3, §10.7; slice D.22b).
import 'dart:async';

import 'package:core_auth/testing.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/account/addresses.dart';
import 'package:customer/src/checkout/checkout.dart';
import 'package:customer/src/content.dart';
import 'package:customer/src/home/place_panel.dart';
import 'package:customer/src/location/delivery_point.dart';
import 'package:customer/src/location/pin.dart';
import 'package:customer/src/location/position.dart';
import 'package:customer/src/router.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'support.dart';

const _location = '/v1/customer/location';
const _addresses = '/v1/customer/addresses';
const _ownNameId = '00000000-0000-4000-8000-000000000204';
const _newId = '00000000-0000-4000-8000-000000000205';
const _street = GeoPoint(36.5901, 37.0412);

/// 2 km north of the kept place.
const _away = GeoPoint(36.6042, 37.0463);

/// The four names and one of the customer's own that reads as one of them.
final _named = [
  savedAddress(homeAddressId),
  savedAddress(workAddressId, label: 'work', latitude: 36.5901),
  savedAddress(farAddressId, label: 'family', latitude: 36.5931),
  savedAddress(
    _ownNameId,
    label: 'other',
    customLabel: 'الأهل',
    latitude: 36.5961,
  ),
];

final _card = find.byKey(const Key('address-card'));
final _panel = find.byType(PlacePanel);
final _map = find.byKey(const Key('still-map'));

Finder _in(Finder where, String text) =>
    find.descendant(of: where, matching: find.textContaining(text));

/// The first icon in [where]: a place's own.
FoxGlyph _glyphIn(WidgetTester tester, Finder where) => tester
    .widgetList<FoxIcon>(
      find.descendant(of: where, matching: find.byType(FoxIcon)),
    )
    .map((icon) => icon.glyph)
    .firstWhere((glyph) => glyph != FoxGlyph.clock);

Future<void> _press(WidgetTester tester, String key) async {
  final what = find.byKey(Key(key));
  await tester.ensureVisible(what);
  await tester.pumpAndSettle();
  await tester.tap(what);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pumpAndSettle();
}

Future<void> _two(WidgetTester tester) async {
  await _type(tester, 'address-street', 'شارع القلعة، بناء 4');
  await _type(tester, 'address-landmark', 'قرب جامع النور');
}

/// The first order is refused, so the page can be changed and sent again; one
/// without an answer would keep it as it was sent.
void _refusedOnce(TestApp app) => app.server.on(ordersPath, [
  const FakeAnswer(409, {'error': 'quote_changed'}),
  const FakeAnswer.none(),
]);

Map<String, Object?> _sent(TestApp app, {int index = 0}) =>
    app.bodyOf(ordersPath, index: index);

/// The unsaved address of the last order that was sent.
Map<String, Object?> _to(TestApp app) =>
    _sent(app, index: app.server.to(ordersPath).length - 1)['unsavedAddress']!
        as Map<String, Object?>;

CheckoutForm _form({
  String street = 'شارع القلعة',
  String landmark = 'قرب الفرن',
  String who = '',
  String phone = '',
  String country = 'SY',
  bool other = false,
}) => CheckoutForm(
  street: street,
  landmark: landmark,
  recipientName: who,
  contactPhone: phone,
  contactCountry: country,
  parts: {if (other) AddressPart.recipient},
);

void main() {
  group('the icon of a name', () {
    test('each of the four; every other name has the pin', () {
      for (final (name, glyph) in <(AddressName?, FoxGlyph)>[
        ((label: 'home', custom: null), FoxGlyph.home),
        ((label: 'work', custom: null), FoxGlyph.work),
        ((label: 'family', custom: null), FoxGlyph.family),
        ((label: 'other', custom: 'بيت خالتي'), FoxGlyph.pin),
        ((label: 'other', custom: 'الأهل'), FoxGlyph.pin),
        ((label: 'villa', custom: null), FoxGlyph.pin),
        (null, FoxGlyph.pin),
      ]) {
        expect(addressGlyph(name), glyph, reason: '$name');
      }
    });

    for (final (from, opens)
        in <(String, Future<TestApp> Function(WidgetTester))>[
          (
            'the home',
            (tester) async {
              final app = TestApp(signedIn: true)
                ..keepPlace()
                ..addresses(_named);
              await app.pump(tester);
              await _press(tester, 'place-pill');
              return app;
            },
          ),
          (
            'the restaurant’s page',
            (tester) async {
              final app = await itemApp(
                tester,
                open: null,
                // Only then has it the button.
                page: shamPage(deliversHere: false),
                signedIn: true,
                before: (app) => app.addresses(_named),
              );
              // In sight already: scrolled to, it goes under the bar.
              await tester.tap(find.byKey(const Key('restaurant-place')));
              await tester.pumpAndSettle();
              return app;
            },
          ),
          (
            'checkout',
            (tester) async {
              final app = await checkoutApp(tester, addresses: _named);
              await _press(tester, 'address-card');
              return app;
            },
          ),
        ]) {
      testWidgets('each address has its own in the panel over $from', (
        tester,
      ) async {
        final app = await opens(tester);
        for (final (id, glyph) in [
          (homeAddressId, FoxGlyph.home),
          (workAddressId, FoxGlyph.work),
          (farAddressId, FoxGlyph.family),
          (_ownNameId, FoxGlyph.pin),
        ]) {
          expect(_glyphIn(tester, find.byKey(Key('place-address-$id'))), glyph);
        }
        await app.done(tester);
      });
    }

    testWidgets('in the card, and in the choice of a name', (tester) async {
      final app = await checkoutApp(tester, addresses: _named);
      expect(_glyphIn(tester, _card), FoxGlyph.home);
      await _press(tester, 'address-card');
      await _press(tester, 'place-address-$farAddressId');
      expect(_glyphIn(tester, _card), FoxGlyph.family);
      await _press(tester, 'address-card');
      await _press(tester, 'place-map');
      app.pinMap.move(const MapCamera(GeoPoint(36.6, 37.06), 17));
      await tester.pump();
      await _press(tester, 'confirm-pin');
      expect(_glyphIn(tester, _card), FoxGlyph.pin);
      await _press(tester, 'address-save');
      for (final (name, glyph) in [
        ('البيت', FoxGlyph.home),
        ('العمل', FoxGlyph.work),
        ('الأهل', FoxGlyph.family),
        ('آخر', FoxGlyph.pin),
      ]) {
        expect(_glyphIn(tester, find.bySemanticsLabel(name)), glyph);
      }
      await app.done(tester);
    });
  });

  group('the card', () {
    testWidgets('a saved address: its name, its street, and no form', (
      tester,
    ) async {
      final app = await checkoutApp(tester, addresses: _named);
      expect(_in(_card, 'التوصيل إلى'), findsOneWidget);
      expect(_in(_card, 'البيت، حي المحطة'), findsOneWidget);
      expect(_in(_card, 'شارع القلعة، بناء 4، قرب جامع النور'), findsOneWidget);
      expect(_in(_card, 'يستلم'), findsNothing);
      expect(_in(_card, 'يصل خلال'), findsOneWidget);
      expect(find.byKey(const Key('address-street')), findsNothing);
      final frame = app.stillMap.frames.last;
      final pin = frame.place(const GeoPoint(36.5866, 37.0463));
      expect(pin.dx, closeTo(frame.size.width * 0.27, 0.5));
      expect(pin.dy, closeTo(frame.size.height * 0.58, 0.5));
      await app.done(tester);
    });

    testWidgets('another person receives it: the card says who', (
      tester,
    ) async {
      final app = await checkoutApp(
        tester,
        addresses: [
          {
            ...savedAddress(homeAddressId, label: 'family'),
            'floor': 'الطابق 3',
            'recipientName': 'أم أحمد',
            'contactPhone': '+963944000111',
          },
        ],
      );
      expect(_in(_card, 'يستلم: أم أحمد'), findsOneWidget);
      expect(_in(_card, 'الطابق 3'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('the phone’s own place, and a point on the map', (
      tester,
    ) async {
      final app = await checkoutApp(tester);
      expect(_in(_card, 'حي المحطة'), findsOneWidget);
      expect(_in(_card, 'موقعك الحالي'), findsOneWidget);
      app.server.on(_location, [zoneAnswer('served', zone: 'حي الزهراء')]);
      await _press(tester, 'address-card');
      await _press(tester, 'place-map');
      app.pinMap.move(const MapCamera(_street, 17));
      await tester.pump();
      await _press(tester, 'confirm-pin');
      expect(_in(_card, 'حي الزهراء'), findsOneWidget);
      expect(_in(_card, 'النقطة التي اخترتها على الخريطة'), findsOneWidget);
      // The old piece of the map went with the old place.
      expect(_map, findsOneWidget);
      final frame = app.stillMap.frames.last;
      expect(frame.place(_street).dx, closeTo(frame.size.width * 0.27, 0.5));
      await app.done(tester);
    });

    testWidgets('not found, then being located, then found', (tester) async {
      final position = FakePositionSource((
        fix: null,
        failure: PositionFailure.failed,
      ));
      final app = await checkoutApp(tester, position: position);
      await app.container
          .read(deliveryPointProvider.notifier)
          .useCurrentLocation();
      await tester.pumpAndSettle();
      expect(_in(_card, 'لم نعرف موقعك'), findsOneWidget);
      expect(find.text('تعذّر تحديد موقعك الآن'), findsOneWidget);
      expect(_in(_card, 'يصل خلال'), findsNothing);

      final gate = position.gate = Completer<void>();
      position.result = (fix: const PositionFix(azaz, 12), failure: null);
      await tester.tap(find.text('إعادة المحاولة').first);
      await settle(tester);
      expect(_in(_card, 'نحدّد موقعك…'), findsOneWidget);
      expect(find.text('تعذّر تحديد موقعك الآن'), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(_in(_card, 'موقعك الحالي'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('«تغيير العنوان» of a place that was not found opens the '
        'panel', (tester) async {
      final app = await checkoutApp(
        tester,
        position: FakePositionSource((
          fix: null,
          failure: PositionFailure.failed,
        )),
      );
      await app.container
          .read(deliveryPointProvider.notifier)
          .useCurrentLocation();
      await tester.pumpAndSettle();
      await tester.tap(find.text('تغيير العنوان'));
      await tester.pumpAndSettle();
      expect(_panel, findsOneWidget);
      await app.done(tester);
    });

    testWidgets('outside every zone it says so, with no time', (tester) async {
      final app = await checkoutApp(
        tester,
        before: (app) =>
            app.server.on(_location, [zoneAnswer('outside_zones')]),
      );
      expect(_in(_card, 'خارج منطقة التوصيل حالياً'), findsOneWidget);
      expect(_in(_card, 'يصل خلال'), findsNothing);
      await app.done(tester);
    });

    testWidgets('until the map comes its ground is there, with the credit', (
      tester,
    ) async {
      final app = await checkoutApp(
        tester,
        addresses: _named,
        before: (app) => app.stillMap.comes = false,
      );
      expect(_map, findsOneWidget);
      expect(_in(_card, '© OpenStreetMap'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('a screen reader meets one button with all of it', (
      tester,
    ) async {
      final app = await checkoutApp(tester, addresses: _named);
      final node = tester.getSemantics(_card);
      expect(node, isSemantics(isButton: true, hasTapAction: true));
      for (final part in [
        'التوصيل إلى',
        'البيت، حي المحطة',
        'شارع القلعة، بناء 4',
        'يصل خلال',
      ]) {
        expect(node.label, contains(part));
      }
      await app.done(tester);
    });
  });

  group('the panel from checkout', () {
    testWidgets('a choice changes the place and asks the price there', (
      tester,
    ) async {
      final app = await checkoutApp(tester, addresses: _named);
      await _press(tester, 'address-card');
      expect(find.text('التوصيل إلى موقعي الحالي'), findsOneWidget);
      await _press(tester, 'place-address-$workAddressId');
      expect(_panel, findsNothing);
      expect(_in(_card, 'العمل، حي المحطة'), findsOneWidget);
      final asked = app.server.to(quotePath);
      final last = app.bodyOf(quotePath, index: asked.length - 1);
      expect((last['location'] as Map)['latitude'], 36.5901);
      await app.done(tester);
    });

    testWidgets('one that fails is said there, and the place stays', (
      tester,
    ) async {
      final app = await checkoutApp(tester, addresses: _named);
      await _press(tester, 'address-card');
      app.server.on(_location, [const FakeAnswer.none()]);
      await _press(tester, 'place-address-$workAddressId');
      expect(_panel, findsOneWidget);
      await tester.tapAt(const Offset(195, 830));
      await tester.pumpAndSettle();
      expect(_panel, findsNothing);
      expect(_in(_card, 'البيت، حي المحطة'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('a guest signs in from it and is back on checkout', (
      tester,
    ) async {
      final app = await checkoutApp(
        tester,
        signedIn: false,
        before: (app) => app.signInAnswers(),
      );
      await _press(tester, 'address-card');
      expect(find.byKey(const Key('place-add')), findsNothing);
      await _press(tester, 'place-sign-in');
      await app.signIn(tester);
      await app.leaveSignIn(tester);
      expect(placeOnTop(app.container.read(routerProvider)), '/checkout');
      expect(find.byKey(const Key('checkout-page')), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('«إضافة عنوان» comes back with the new address', (
      tester,
    ) async {
      final app = await checkoutApp(tester, addresses: [_named.first]);
      await _press(tester, 'address-card');
      await _press(tester, 'place-add');
      await _press(tester, 'address-pin');
      app.pinMap.move(const MapCamera(_street, 17));
      await tester.pump();
      await _press(tester, 'confirm-pin');
      await _press(tester, 'label-family');
      await _type(tester, 'address-street', 'شارع المدرسة، بناء 7');
      await _type(tester, 'address-landmark', 'خلف المدرسة');
      final saved = savedAddress(_newId, label: 'family', latitude: 36.5901);
      app.server.on('POST $_addresses', [FakeAnswer(201, saved)]);
      app.addresses([_named.first, saved]);
      await _press(tester, 'save-address');
      expect(app.bodyOf('POST $_addresses')['label'], 'family');
      expect(_panel, findsNothing);
      expect(_in(_card, 'الأهل، حي المحطة'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('leaving «إضافة عنوان» changes nothing', (tester) async {
      final app = await checkoutApp(tester, addresses: [_named.first]);
      await _press(tester, 'address-card');
      await _press(tester, 'place-add');
      app.container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(_panel, findsOneWidget);
      expect(_in(_card, 'البيت، حي المحطة'), findsWidgets);
      await app.done(tester);
    });
  });

  group('the form', () {
    test('its limits are the server’s', () {
      Set<FormProblem> of(CheckoutForm form) =>
          formProblems(form, unsaved: true, note: '');
      expect(of(_form()), isEmpty);
      for (final (length, good) in [
        (2, false),
        (3, true),
        (100, true),
        (101, false),
      ]) {
        final text = 'ب' * length;
        expect(of(_form(street: ' $text ')).isEmpty, good, reason: '$length');
        expect(of(_form(landmark: text)).isEmpty, good, reason: '$length');
      }
      Set<FormProblem> who(String name, {String phone = '944000111'}) =>
          of(_form(who: name, phone: phone, other: true));
      expect(who('أم أحمد'), isEmpty);
      expect(who('Um Ahmad'), isEmpty);
      for (final name in ['', 'أ', '12345', 'أحمد 2', 'أ' * 61]) {
        expect(who(name), {FormProblem.recipientName}, reason: name);
      }
      expect(who('أ' * 60), isEmpty);
      // Nobody else receives it: nothing to check.
      expect(of(_form(who: '', phone: '')), isEmpty);
      expect(of(_form(other: true)), {
        FormProblem.recipientName,
        FormProblem.contactPhone,
      });
    });

    test('the number is a Syrian or a Turkish mobile (CU §7.3)', () {
      String? read(String typed, {String country = 'SY'}) =>
          _form(phone: typed, country: country, other: true).contactE164;
      expect(read('944000111'), '+963944000111');
      expect(read('0944 000 111'), '+963944000111');
      expect(read('5321234567', country: 'TR'), '+905321234567');
      expect(read('+905321234567'), '+905321234567');
      expect(read('+4915123456789'), isNull, reason: 'of another country');
      expect(read('94400'), isNull, reason: 'half typed');
      expect(read('0112345678'), isNull, reason: 'a landline');
      expect(read(''), isNull);
    });

    testWidgets('asks for two fields; each button brings its own', (
      tester,
    ) async {
      final app = await checkoutApp(tester);
      Finder field(String key) => find.byKey(Key('address-$key'));
      expect(find.byType(FoxTextField), findsNWidgets(2));
      expect(field('street'), findsOneWidget);
      expect(field('landmark'), findsOneWidget);
      for (final (button, brings) in [
        ('add-floor', ['floor']),
        ('add-recipient', ['recipient', 'phone']),
        ('add-directions', ['directions']),
      ]) {
        for (final key in brings) {
          expect(field(key), findsNothing);
        }
        await _press(tester, button);
        for (final key in brings) {
          expect(field(key), findsOneWidget);
        }
        expect(find.byKey(Key(button)), findsNothing);
      }
      await app.done(tester);
    });

    testWidgets('each error stands under its field and goes as it is mended', (
      tester,
    ) async {
      final app = await checkoutApp(tester);
      await _press(tester, 'add-recipient');
      await _press(tester, 'address-save');
      await tester.ensureVisible(find.bySemanticsLabel('آخر'));
      await tester.tap(find.bySemanticsLabel('آخر'));
      await tester.pumpAndSettle();
      const errors = [
        ('address-street', 'اكتب الشارع والبناء', 'شارع القلعة'),
        ('address-landmark', 'اكتب علامة قريبة يعرفها الكابتن', 'قرب الفرن'),
        ('address-recipient', 'اكتب اسم المستلم', 'أم أحمد'),
        ('address-phone', 'اكتب رقم المستلم', '944000111'),
        ('address-custom-label', 'اكتب اسماً للعنوان', 'بيت خالتي'),
      ];
      for (final (_, error, _) in errors) {
        expect(find.text(error), findsNothing);
      }
      await confirmOrder(tester);
      expect(app.server.to(ordersPath), isEmpty);
      // The first one is in sight.
      expect(find.text(errors.first.$2).hitTestable(), findsOneWidget);
      for (final (key, error, good) in errors) {
        expect(find.text(error), findsOneWidget, reason: key);
        expect(
          tester.getTopLeft(find.text(error)).dy,
          greaterThan(tester.getTopLeft(find.byKey(Key(key))).dy),
        );
        final data = tester
            .getSemantics(
              find.descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(EditableText),
              ),
            )
            .getSemanticsData();
        expect(
          data.validationResult,
          SemanticsValidationResult.invalid,
          reason: key,
        );
        await _type(tester, key, good);
        expect(find.text(error), findsNothing, reason: key);
      }
      await app.done(tester);
    });

    testWidgets('a short text and a wrong number say what is wrong', (
      tester,
    ) async {
      final app = await checkoutApp(tester);
      await _type(tester, 'address-street', 'شا');
      await _type(tester, 'address-landmark', 'قرب الفرن');
      await _press(tester, 'add-recipient');
      await _type(tester, 'address-recipient', 'أم أحمد');
      await _type(tester, 'address-phone', '9441');
      await confirmOrder(tester);
      expect(find.text('اكتب 3 أحرف على الأقل'), findsOneWidget);
      expect(find.text('رقم الهاتف غير صحيح'), findsOneWidget);
      await app.done(tester);
    });

    testWidgets('another person’s name and number go with the order; «إزالة» '
        'takes both away', (tester) async {
      final app = await checkoutApp(tester, before: _refusedOnce);
      await _two(tester);
      await _press(tester, 'add-recipient');
      await _type(tester, 'address-recipient', 'أم أحمد');
      await _type(tester, 'address-phone', '0944000111');
      await confirmOrder(tester);
      expect(_to(app)['recipientName'], 'أم أحمد');
      expect(_to(app)['contactPhone'], '+963944000111');

      await _press(tester, 'remove-recipient');
      expect(find.byKey(const Key('address-phone')), findsNothing);
      await confirmOrder(tester);
      expect(app.server.to(ordersPath), hasLength(2));
      // The account's own number.
      expect(_to(app)['recipientName'], isNull);
      expect(_to(app)['contactPhone'], isNull);
      await _press(tester, 'add-recipient');
      expect(find.text('أم أحمد'), findsNothing);
      await app.done(tester);
    });

    testWidgets('the number’s country is Syria or Turkey', (tester) async {
      final app = await checkoutApp(tester);
      await _two(tester);
      await _press(tester, 'add-recipient');
      await _type(tester, 'address-recipient', 'أم أحمد');
      await tester.tap(find.text('+963'));
      await tester.pumpAndSettle();
      expect(find.text('سوريا'), findsOneWidget);
      expect(find.text('ألمانيا'), findsNothing);
      await tester.tap(find.text('تركيا'));
      await tester.pumpAndSettle();
      expect(find.text('+90'), findsOneWidget);
      await _type(tester, 'address-phone', '5321234567');
      await confirmOrder(tester);
      expect(_to(app)['contactPhone'], '+905321234567');
      await app.done(tester);
    });

    for (final (name, label, custom) in [
      ('البيت', 'home', null),
      ('العمل', 'work', null),
      ('الأهل', 'family', null),
      ('آخر', 'other', 'بيت خالتي'),
    ]) {
      testWidgets('it is saved as «$name»', (tester) async {
        final app = await checkoutApp(tester);
        app.server.on('POST $_addresses', [
          FakeAnswer(
            201,
            savedAddress(_newId, label: label, customLabel: custom),
          ),
        ]);
        await _two(tester);
        await _press(tester, 'address-save');
        await tester.ensureVisible(find.bySemanticsLabel(name));
        await tester.tap(find.bySemanticsLabel(name));
        await tester.pumpAndSettle();
        if (custom != null) await _type(tester, 'address-custom-label', custom);
        await confirmOrder(tester);
        final body = app.bodyOf('POST $_addresses');
        expect((body['label'], body['customLabel']), (label, custom));
        await app.done(tester);
      });
    }

    testWidgets('what was typed is there after leaving the page', (
      tester,
    ) async {
      final app = await checkoutApp(tester);
      await _two(tester);
      await _press(tester, 'add-floor');
      await _type(tester, 'address-floor', 'الطابق 3');
      await _press(tester, 'add-recipient');
      await _type(tester, 'address-recipient', 'أم أحمد');
      await _press(tester, 'page-back');
      final router = app.container.read(routerProvider);
      expect(placeOnTop(router), '/cart');
      unawaited(router.push('/checkout'));
      await tester.pumpAndSettle();
      for (final text in ['شارع القلعة، بناء 4', 'الطابق 3', 'أم أحمد']) {
        expect(find.text(text), findsOneWidget);
      }
      await app.done(tester);
    });
  });

  group('on «تأكيد الطلب»', () {
    testWidgets('a guest is told of a missing field before the sign-in, and '
        'confirms again after it', (tester) async {
      final app = await checkoutApp(
        tester,
        signedIn: false,
        before: (app) => app.signInAnswers(),
      );
      await _type(tester, 'address-street', 'شارع القلعة، بناء 4');
      await confirmOrder(tester);
      expect(find.text('اكتب علامة قريبة يعرفها الكابتن'), findsOneWidget);
      expect(placeOnTop(app.container.read(routerProvider)), '/checkout');

      await _type(tester, 'address-landmark', 'قرب جامع النور');
      await _press(tester, 'add-directions');
      await _type(tester, 'address-directions', 'الباب الأزرق');
      await confirmOrder(tester);
      expect(placeOnTop(app.container.read(routerProvider)), '/sign-in');
      await app.signIn(tester);
      await app.leaveSignIn(tester);
      expect(app.server.to(ordersPath), isEmpty);
      expect(find.text('الباب الأزرق'), findsOneWidget);
      await confirmOrder(tester);
      expect(_to(app)['street'], 'شارع القلعة، بناء 4');
      expect(_to(app)['directions'], 'الباب الأزرق');
      await app.done(tester);
    });

    testWidgets('a position of 100 m is good enough', (tester) async {
      final app = await checkoutApp(tester, accuracy: 100);
      expect(find.textContaining('دقة موقعك'), findsNothing);
      await _two(tester);
      await confirmOrder(tester);
      expect(app.server.to(ordersPath), hasLength(1));
      await app.done(tester);
    });

    testWidgets('one of 101 m waits for its pin, which the press opens', (
      tester,
    ) async {
      final app = await checkoutApp(tester, accuracy: 101);
      expect(find.textContaining('دقة موقعك'), findsOneWidget);
      expect(find.textContaining('101 م'), findsOneWidget);
      await _two(tester);
      await confirmOrder(tester);
      expect(app.server.to(ordersPath), isEmpty);
      expect(app.pinMap.initial, const MapCamera(azaz, streetZoom));

      app.pinMap.move(const MapCamera(_street, 18));
      await tester.pump();
      await _press(tester, 'confirm-pin');
      expect(find.textContaining('دقة موقعك'), findsNothing);
      expect(find.text('شارع القلعة، بناء 4'), findsOneWidget);
      // The phone is where the point was: the pin is near it.
      await confirmOrder(tester);
      expect(app.server.to(ordersPath), hasLength(1));
      expect((_to(app)['location']! as Map)['latitude'], _street.latitude);
      await app.done(tester);
    });

    testWidgets('leaving that map sends nothing', (tester) async {
      final app = await checkoutApp(tester, accuracy: 180);
      await _two(tester);
      await confirmOrder(tester);
      app.container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      // In its card, and over the button while that is scrolled away.
      expect(find.textContaining('دقة موقعك'), findsWidgets);
      expect(app.server.to(ordersPath), isEmpty);
      await app.done(tester);
    });
  });

  group('the far pin (CU §7.5)', () {
    const title = 'هل أنت متأكد من العنوان؟';
    const distance = 'النقطة تبعد 2.0 كم عن موقعك الحالي.';

    Future<TestApp> far(
      WidgetTester tester, {
      PositionResult position = (
        fix: const PositionFix(_away, 20),
        failure: null,
      ),
    }) async {
      final app = await checkoutApp(
        tester,
        position: FakePositionSource(position),
      );
      await _two(tester);
      await confirmOrder(tester);
      return app;
    }

    testWidgets('shows both points, and «نعم» sends', (tester) async {
      final app = await far(tester);
      expect(find.text(title), findsOneWidget);
      expect(find.text(distance), findsOneWidget);
      expect(app.server.to(ordersPath), isEmpty);
      final frame = app.stillMap.frames.last;
      for (final point in [azaz, _away]) {
        expect((Offset.zero & frame.size).contains(frame.place(point)), isTrue);
      }
      await tester.tap(find.text('نعم، أرسل إلى هذا العنوان'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);
      expect(app.server.to(ordersPath), hasLength(1));
      await app.done(tester);
    });

    testWidgets('«تغيير العنوان» opens the panel and sends nothing', (
      tester,
    ) async {
      final app = await far(tester);
      await tester.tap(find.text('تغيير العنوان'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);
      expect(_panel, findsOneWidget);
      expect(app.server.to(ordersPath), isEmpty);
      await app.done(tester);
    });

    testWidgets('closed, it sends nothing', (tester) async {
      final app = await far(tester);
      await tester.tapAt(const Offset(195, 60));
      await tester.pumpAndSettle();
      expect(find.text(title), findsNothing);
      expect(_panel, findsNothing);
      expect(app.server.to(ordersPath), isEmpty);
      await app.done(tester);
    });

    for (final failure in [PositionFailure.denied, PositionFailure.failed]) {
      testWidgets('${failure.name}: no position, no question', (tester) async {
        final app = await far(tester, position: (fix: null, failure: failure));
        expect(find.text(title), findsNothing);
        expect(app.server.to(ordersPath), hasLength(1));
        await app.done(tester);
      });
    }
  });

  group('the note (CU §10.3 item 2)', () {
    const ready = [
      ReasonChoice('call_on_arrival', 'اتصل بي عند الوصول'),
      ReasonChoice('send_cutlery', 'نريد ملاعق'),
      ReasonChoice('no_cutlery', 'بلا ملاعق'),
    ];

    test('the ready ones and the written one are one text', () {
      expect(orderNote(ready, const CheckoutForm()), '');
      expect(
        orderNote(
          ready,
          const CheckoutForm(
            readyNotes: {'send_cutlery', 'call_on_arrival', 'gone'},
            note: ' الجرس لا يعمل ',
          ),
        ),
        'اتصل بي عند الوصول، نريد ملاعق، الجرس لا يعمل',
      );
    });

    test('200 characters go, 201 do not', () {
      Set<FormProblem> of(int length) => formProblems(
        const CheckoutForm(),
        unsaved: false,
        note: 'ب' * length,
      );
      expect(of(200), isEmpty);
      expect(of(201), {FormProblem.noteTooLong});
    });

    Future<TestApp> open(
      WidgetTester tester, {
      Map<String, String> notes = readyNotes,
      void Function(TestApp app)? before,
    }) => checkoutApp(tester, addresses: _named, notes: notes, before: before);

    testWidgets('two ready ones and a written one are sent together', (
      tester,
    ) async {
      final app = await open(tester, before: _refusedOnce);
      expect(find.byKey(const Key('order-note')), findsNothing);
      await _press(tester, 'note-send_cutlery');
      await _press(tester, 'note-call_on_arrival');
      await _press(tester, 'write-note');
      expect(find.byKey(const Key('write-note')), findsNothing);
      await _type(tester, 'order-note', 'الجرس لا يعمل');
      await confirmOrder(tester);
      expect(
        _sent(app)['note'],
        'اتصل بي عند الوصول، أرسلوا أدوات طعام، الجرس لا يعمل',
      );
      // One that is let go is not sent.
      await _press(tester, 'note-call_on_arrival');
      await confirmOrder(tester);
      expect(_sent(app, index: 1)['note'], 'أرسلوا أدوات طعام، الجرس لا يعمل');
      await app.done(tester);
    });

    testWidgets('the two of the cutlery take each other’s place, whatever '
        'they say', (tester) async {
      final app = await open(
        tester,
        notes: {'send_cutlery': 'نريد ملاعق', 'no_cutlery': 'بلا ملاعق'},
      );
      bool chosen(String code) =>
          tester.widget<FoxChip>(find.byKey(Key('note-$code'))).chosen;
      await _press(tester, 'note-send_cutlery');
      expect((chosen('send_cutlery'), chosen('no_cutlery')), (true, false));
      await _press(tester, 'note-no_cutlery');
      expect((chosen('send_cutlery'), chosen('no_cutlery')), (false, true));
      await _press(tester, 'note-no_cutlery');
      expect((chosen('send_cutlery'), chosen('no_cutlery')), (false, false));
      await app.done(tester);
    });

    testWidgets('what is left counts both, from 40 on', (tester) async {
      final app = await open(tester);
      const chip = 'اتصل بي عند الوصول';
      await _press(tester, 'note-call_on_arrival');
      await _press(tester, 'write-note');
      final room = 200 - '$chip، '.length;
      await _type(tester, 'order-note', 'ب' * (room - 41));
      expect(find.textContaining('بقي'), findsNothing);
      await _type(tester, 'order-note', 'ب' * (room - 40));
      expect(find.text('بقي 40 حرفاً'), findsOneWidget);
      // No more than there is room for.
      await _type(tester, 'order-note', 'ب' * (room + 5));
      await confirmOrder(tester);
      expect(_sent(app)['note'], '$chip، ${'ب' * room}');
      await app.done(tester);
    });

    testWidgets('a ready one that has no room says so, and nothing is sent', (
      tester,
    ) async {
      final app = await open(tester);
      await _press(tester, 'write-note');
      await _type(tester, 'order-note', 'ب' * 195);
      await _press(tester, 'note-do_not_knock');
      expect(find.text('الملاحظة أطول من 200 حرفاً'), findsOneWidget);
      await confirmOrder(tester);
      expect(app.server.to(ordersPath), isEmpty);
      await _press(tester, 'note-do_not_knock');
      expect(find.text('الملاحظة أطول من 200 حرفاً'), findsNothing);
      await app.done(tester);
    });

    testWidgets('a phone number is refused once the field is left, and on '
        '«تأكيد الطلب»', (tester) async {
      const refused =
          'لا تكتب أرقام هواتف في الملاحظة. رقم التواصل يصل إلى الكابتن '
          'تلقائياً.';
      final app = await open(tester);
      await _press(tester, 'write-note');
      await _type(tester, 'order-note', 'اتصل بي على 0944 123 456');
      expect(find.text(refused), findsNothing);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      expect(find.text(refused), findsOneWidget);
      await confirmOrder(tester);
      expect(app.server.to(ordersPath), isEmpty);
      await _type(tester, 'order-note', 'الجرس لا يعمل');
      expect(find.text(refused), findsNothing);
      await confirmOrder(tester);
      expect(_sent(app)['note'], 'الجرس لا يعمل');
      await app.done(tester);
    });

    testWidgets('no ready ones while Content is not read; the written one '
        'goes', (tester) async {
      final app = await open(
        tester,
        before: (app) =>
            app.server.on('/v1/customer/content', [const FakeAnswer.none()]),
      );
      expect(find.text('اتصل بي عند الوصول'), findsNothing);
      await _press(tester, 'write-note');
      await _type(tester, 'order-note', 'الجرس لا يعمل');
      await confirmOrder(tester);
      expect(_sent(app)['note'], 'الجرس لا يعمل');
      await app.done(tester);
    });
  });

  group('while the saved addresses are read', () {
    void written(TestApp app) => app.container
        .read(checkoutFormProvider.notifier)
        .update(
          (form) => form.copyWith(
            street: 'شارع آخر، بناء 9',
            landmark: 'قرب مكان آخر',
          ),
        );

    testWidgets('what was written for another place is shown, not sent', (
      tester,
    ) async {
      final read = Completer<List<SavedAddress>>();
      final app = await checkoutApp(
        tester,
        overrides: [savedAddressesProvider.overrideWith((ref) => read.future)],
      );
      written(app);
      await tester.pumpAndSettle();
      final street = find.byKey(const Key('address-street'));
      expect(street, findsNothing);
      await confirmOrder(tester);
      expect(
        app.server.requests
            .where((each) => each.method == 'POST')
            .where((each) => each.path == ordersPath),
        isEmpty,
      );
      expect(street.hitTestable(), findsOneWidget);
      read.complete(const []);
      await tester.pumpAndSettle();
      expect(street, findsOneWidget);
      await app.done(tester);
    });

    testWidgets('one that failed is read again under the open form', (
      tester,
    ) async {
      var reads = 0;
      final app = await checkoutApp(
        tester,
        overrides: [
          savedAddressesProvider.overrideWith(
            (ref) => reads++ == 0
                ? Future.error(Exception('cut'))
                : Completer<List<SavedAddress>>().future,
          ),
        ],
      );
      final street = find.byKey(const Key('address-street'));
      expect(street, findsOneWidget);
      app.container.invalidate(savedAddressesProvider);
      await tester.pumpAndSettle();
      expect(reads, 2);
      expect(street, findsOneWidget);
      await app.done(tester);
    });
  });
}
