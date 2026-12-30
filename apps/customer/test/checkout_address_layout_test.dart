// The states of checkout's address and note (the drawing of 2026-12-30) on a
// phone as most have and on a small one, at 100% and at Android's 130%, with the
// keyboard too: nothing overflows or is cut, what is pressed is 48 high, and a
// field that is typed in stands over the keyboard. What is under the note is
// looked at from slice D.22c on.
import 'dart:async';
import 'dart:math' as math;

import 'package:core_auth/testing.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/location/delivery_point.dart';
import 'package:customer/src/location/position.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'fixtures.dart';
import 'pictures.dart';
import 'support.dart';

const _location = '/v1/customer/location';

Map<String, Object?> _saved(
  String label,
  String zone,
  String street,
  String landmark, {
  String? own,
  String? floor,
  String? who,
  String? phone,
}) => {
  ...savedAddress(homeAddressId, label: label, customLabel: own),
  'neighbourhood': zone,
  'street': street,
  'landmark': landmark,
  'floor': floor,
  'recipientName': who,
  'contactPhone': phone,
};

final _home = _saved(
  'home',
  'حي المحطة',
  'شارع الجلاء، بناء 12',
  'قرب جامع النور',
  floor: 'الطابق 3',
);
final _family = _saved(
  'family',
  'حي الزهراء',
  'شارع المدرسة، بناء 7',
  'خلف مدرسة الأمل',
  who: 'أم أحمد',
  phone: '+963944000111',
);
final _long = _saved(
  'other',
  'حي المدينة القديمة الشمالي',
  'شارع الشهداء المتفرّع من ساحة الجامع الكبير، البناء الحجري الثاني بعد '
      'الفرن، الطابق الأرضي',
  'بين الفرن القديم ومحل الخياطة، مقابل باب الحديقة الأخضر الكبير',
  own: 'بيت خالتي في الحارة القديمة',
  who: 'عبد الرحمن محمد الحاج إبراهيم',
  phone: '+905321234567',
);

typedef _Case = ({
  String name,
  Map<String, Object?>? address,
  double accuracy,
  String zone,
  PositionResult? position,
  void Function(TestApp app)? before,
  Future<void> Function(WidgetTester tester, TestApp app)? then,
  bool waits,
});

_Case _case(
  String name, {
  Map<String, Object?>? address,
  double accuracy = 12,
  String zone = 'حي المحطة',
  PositionResult? position,
  void Function(TestApp app)? before,
  Future<void> Function(WidgetTester tester, TestApp app)? then,
  bool waits = false,
}) => (
  name: name,
  address: address,
  accuracy: accuracy,
  zone: zone,
  position: position,
  before: before,
  then: then,
  waits: waits,
);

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

Future<void> _name(WidgetTester tester, String name) async {
  final option = find.bySemanticsLabel(name);
  await tester.ensureVisible(option);
  await tester.tap(option);
  await tester.pumpAndSettle();
}

Future<void> _two(WidgetTester tester) async {
  await _type(tester, 'address-street', 'شارع الجلاء، بناء 12');
  await _type(tester, 'address-landmark', 'قرب جامع النور');
}

/// Leaves the fields, and shows the page from its top.
Future<void> _top(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final list = find.descendant(
    of: find.byKey(const Key('checkout-page')),
    matching: find.byType(Scrollable),
  );
  tester.state<ScrollableState>(list.first).position.jumpTo(0);
  await tester.pumpAndSettle();
}

Future<void> _see(WidgetTester tester, String key) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await Scrollable.ensureVisible(
    tester.element(find.byKey(Key(key))),
    alignment: 0.4,
  );
  await tester.pumpAndSettle();
}

Future<void> _locate(WidgetTester tester, TestApp app) async {
  await app.container.read(deliveryPointProvider.notifier).useCurrentLocation();
  await tester.pumpAndSettle();
}

/// A field with the keyboard under it.
Future<void> _typing(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  showKeyboard(tester, 280);
  await tester.pumpAndSettle();
  final phone = tester.view.physicalSize / tester.view.devicePixelRatio;
  final keyboard = tester.view.viewInsets.bottom / tester.view.devicePixelRatio;
  expect(
    tester.getRect(find.byKey(Key(key))).bottom,
    lessThanOrEqualTo(phone.height - keyboard),
  );
}

const _failed = (fix: null, failure: PositionFailure.failed);

final _cases = [
  _case('saved', address: _home),
  _case('family', address: _family),
  _case('long', address: _long),
  _case('here'),
  _case(
    'point',
    before: (app) => app.keepPlace(zone: 'حي السوق', accuracyMetres: null),
    accuracy: -1,
  ),
  _case('loose', accuracy: 180),
  _case(
    'locating',
    waits: true,
    then: (tester, app) async {
      unawaited(
        app.container.read(deliveryPointProvider.notifier).useCurrentLocation(),
      );
      await settle(tester);
    },
  ),
  _case('lost', position: _failed, then: _locate),
  _case(
    'outside',
    before: (app) => app.server.on(_location, [zoneAnswer('outside_zones')]),
  ),
  _case('no map', address: _home, before: (app) => app.stillMap.comes = false),
  _case(
    'no quote',
    address: _home,
    before: (app) => app.server.on(quotePath, [const FakeAnswer.none()]),
  ),
  _case(
    'form, filled',
    then: (tester, app) async {
      await _two(tester);
      await _press(tester, 'add-floor');
      await _type(tester, 'address-floor', 'الطابق 3، الباب الأيمن');
      await _press(tester, 'add-directions');
      await _type(
        tester,
        'address-directions',
        'المدخل من خلف البناء، بعد الباب الحديدي الأخضر.',
      );
      await _top(tester);
    },
  ),
  _case(
    'form, another person',
    then: (tester, app) async {
      await _two(tester);
      await _press(tester, 'add-recipient');
      await _type(tester, 'address-recipient', 'أم أحمد');
      await _type(tester, 'address-phone', '944000111');
      await _see(tester, 'address-recipient');
    },
  ),
  _case(
    'form, saved',
    then: (tester, app) async {
      await _two(tester);
      await _press(tester, 'address-save');
      await _name(tester, 'آخر');
      await _type(tester, 'address-custom-label', 'بيت خالتي');
      await _see(tester, 'address-save');
    },
  ),
  _case(
    'form, errors',
    then: (tester, app) async {
      await _press(tester, 'add-recipient');
      await confirmOrder(tester);
      await _top(tester);
    },
  ),
  _case(
    'form, typing',
    then: (tester, app) => _typing(tester, 'address-landmark'),
  ),
  _case(
    'note, ready',
    address: _home,
    then: (tester, app) async {
      await _press(tester, 'note-call_on_arrival');
      await _press(tester, 'note-no_cutlery');
      await _see(tester, 'write-note');
    },
  ),
  _case(
    'note, typing',
    address: _home,
    then: (tester, app) async {
      await _press(tester, 'note-call_on_arrival');
      await _press(tester, 'write-note');
      await _type(tester, 'order-note', 'الجرس لا يعمل');
      await _typing(tester, 'order-note');
    },
  ),
  _case(
    'note, nearly full',
    address: _home,
    then: (tester, app) async {
      await _press(tester, 'write-note');
      await _type(
        tester,
        'order-note',
        'الجرس لا يعمل، والباب الخارجي يُغلق مساءً. اطرق الشباك الأول على يمين '
            'المدخل، وسأنزل إليك. وإذا لم أكن هناك فاترك الطلب عند الجيران في '
            'الطابق الأول، باب 2. شكراً لك.',
      );
      await _see(tester, 'order-note');
    },
  ),
  _case(
    'note, a phone number',
    address: _home,
    then: (tester, app) async {
      await _press(tester, 'write-note');
      await _type(tester, 'order-note', 'اتصل بي على 0944 123 456');
      await _see(tester, 'order-note');
    },
  ),
  _case(
    'far',
    position: (
      fix: const PositionFix(GeoPoint(36.6042, 37.0503), 20),
      failure: null,
    ),
    then: (tester, app) async {
      await _two(tester);
      // The keyboard hides the button.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await confirmOrder(tester);
    },
  ),
  _case(
    'panel',
    address: _home,
    then: (tester, app) => _press(tester, 'address-card'),
  ),
];

void _check(WidgetTester tester, Size size) {
  expect(tester.takeException(), isNull);
  for (final target in find.byType(FoxPress).evaluate()) {
    final box = target.renderObject! as RenderBox;
    expect(
      box.size.shortestSide,
      greaterThanOrEqualTo(FoxSize.touch),
      reason: '${target.widget}',
    );
  }
  for (final text in find.byType(RichText).evaluate()) {
    final paragraph = text.renderObject! as RenderParagraph;
    expect(paragraph.didExceedMaxLines, isFalse, reason: '${text.widget}');
    // No word is cut in two, nor an amount.
    expect(
      paragraph.size.width + 0.5,
      greaterThanOrEqualTo(
        math.min(paragraph.getMinIntrinsicWidth(double.infinity), size.width),
      ),
      reason: '${text.widget}',
    );
  }
}

void main() {
  for (final each in _cases) {
    for (final size in const [Size(390, 844), Size(360, 640)]) {
      for (final large in [false, true]) {
        testWidgets('${each.name}, ${size.width.round()} × '
            '${size.height.round()}${large ? ' with large text' : ''}', (
          tester,
        ) async {
          final position = FakePositionSource(
            each.position ?? (fix: const PositionFix(azaz, 12), failure: null),
          );
          final app = await checkoutApp(
            tester,
            addresses: [?each.address],
            accuracy: each.accuracy < 0 ? null : each.accuracy,
            zone: each.address?['neighbourhood'] as String? ?? each.zone,
            position: position,
            size: size,
            textScale: large ? 1.3 : 1,
            before: each.before,
          );
          final gate = each.waits ? position.gate = Completer<void>() : null;
          _check(tester, size);
          await each.then?.call(tester, app);
          _check(tester, size);
          await picture(tester, each.name);
          gate?.complete();
          await tester.pumpAndSettle();
          await app.done(tester);
        });
      }
    }
  }
}
