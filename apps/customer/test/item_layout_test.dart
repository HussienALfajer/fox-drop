import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'pictures.dart';
import 'support.dart';

String _id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

const _photo = 'menu/items/one.png';
const _long =
    'صحن العائلة الكبير من المشاوي الحلبية المشكّلة مع الأرز والسلطة والخبز '
    'الساخن';

Map<String, Object?> _extras() => menuGroup(_id(3), 'إضافات', 0, 3, [
  menuOption(_id(31), 'بصل مشوي', 0),
  menuOption(_id(32), 'بندورة مشوية', 1000),
  menuOption(_id(33), 'مخلل مشكّل', 1000),
  menuOption(_id(34), 'صلصة ثوم', 1500),
  menuOption(_id(35), 'لبن بالخيار', 2000, available: false),
]);

Map<String, Object?> _tawook() => menuItem(
  shawarmaId,
  'شيش طاووق',
  14000,
  description: 'صدر دجاج متبّل باللبن والثوم والليمون، مع بطاطا وصلصة ثوم.',
  photoKey: _photo,
  badge: 'most_ordered',
  fromPrice: try_(15000),
  groups: [
    menuGroup(_id(1), 'الحجم', 1, 1, [
      menuOption(_id(11), 'وجبة لشخص، 4 أسياخ', 1000),
      menuOption(_id(12), 'نصف كيلو', 16000),
      menuOption(_id(13), 'كيلو كامل', 42000, available: false),
    ]),
    _extras(),
  ],
);

Map<String, Object?> _plain({
  String? photoKey = _photo,
  bool available = true,
}) => menuItem(
  shawarmaId,
  'كباب أورفلي',
  19000,
  description: 'لحم مفروم مع فليفلة حمراء حادة.',
  photoKey: photoKey,
  badge: 'spicy',
  available: available,
  reason: available ? null : 'tomorrow',
);

Map<String, Object?> _longest() => menuItem(
  shawarmaId,
  _long,
  145000,
  description: List.filled(
    4,
    'كباب حلبي وشيش طاووق وشقف غنم مع أرز.',
  ).join(' '),
  photoKey: _photo,
  badge: 'new',
  fromPrice: try_(145000),
  groups: [
    menuGroup(
      _id(5),
      'اختر طريقة تحضير اللحم ودرجة نضجه كما تحبها العائلة',
      1,
      2,
      [
        menuOption(
          _id(51),
          'مشوي على الفحم مع دبس الرمان والثوم والبهارات الحلبية الخاصة بالمحل',
          12500,
        ),
        menuOption(_id(52), 'نصف استواء', 0),
        menuOption(_id(53), 'مطبوخ بالكرز الحامض على الطريقة القديمة', 115000),
      ],
    ),
    _extras(),
  ],
);

typedef _State = ({
  String name,
  Map<String, Object?> page,
  Future<void> Function(TestApp app)? cart,
  Future<void> Function(WidgetTester tester)? then,
});

_State _state(
  String name,
  Map<String, Object?> item, {
  String state = 'open',
  Future<void> Function(TestApp app)? cart,
  Future<void> Function(WidgetTester tester)? then,
}) => (
  name: name,
  page: shamPage(
    state: state,
    opensAt: DateTime.utc(2026, 11, 8, 6).toIso8601String(),
    items: [item],
  ),
  cart: cart,
  then: then,
);

Future<void> _pick(WidgetTester tester, Iterable<int> options) async {
  for (final option in options) {
    await bringIn(tester, itemOption(_id(option)));
    await tester.tap(itemOption(_id(option)));
    await tester.pumpAndSettle();
  }
}

Future<void> _type(WidgetTester tester, String note) async {
  await bringIn(tester, find.byKey(const Key('item-note')));
  await tester.tap(find.byKey(const Key('item-note')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('item-note')), note);
  await tester.pumpAndSettle();
}

/// The drawing's states, by its own names.
final _states = [
  _state('item', _plain()),
  _state('must', _tawook()),
  _state('done', _tawook(), then: (tester) => _pick(tester, [12, 32, 34])),
  _state(
    'miss',
    _tawook(),
    then: (tester) async {
      await tester.tap(itemAdd);
      await tester.pumpAndSettle();
    },
  ),
  _state('full', _tawook(), then: (tester) => _pick(tester, [31, 32, 33, 34])),
  _state('bare', _plain(photoKey: null)),
  _state('longItem', _longest()),
  _state('longOpts', _longest(), then: (tester) => _pick(tester, [51, 53])),
  _state(
    'phone',
    _plain(),
    then: (tester) => _type(tester, 'اتصل بي على 0944123456'),
  ),
  _state('typed', _plain(), then: (tester) => _type(tester, 'ب ' * 48)),
  _state(
    'most',
    _plain(),
    cart: (app) => fillCart(app, lines: [cartLine(quantity: 19)]),
  ),
  _state('offItem', _plain(available: false)),
  _state('shutItem', _tawook(), state: 'closed'),
];

/// The targets that are on the screen are 48 at least.
void _targets(WidgetTester tester) {
  for (final target in find.byType(FoxPress).evaluate()) {
    final box = target.renderObject! as RenderBox;
    expect(
      box.size.shortestSide,
      greaterThanOrEqualTo(FoxSize.touch),
      reason: '${target.widget}',
    );
  }
}

/// The button says its price whole.
void _whole(WidgetTester tester) {
  for (final text
      in find
          .descendant(of: itemAdd, matching: find.byType(RichText))
          .evaluate()) {
    final paragraph = text.renderObject! as RenderParagraph;
    expect(paragraph.didExceedMaxLines, isFalse);
  }
}

void main() {
  for (final state in _states) {
    for (final size in const [Size(390, 844), Size(360, 640)]) {
      for (final large in [false, true]) {
        testWidgets('${state.name}, ${size.width.round()} × '
            '${size.height.round()}${large ? ' with large text' : ''}', (
          tester,
        ) async {
          final app = await itemApp(
            tester,
            page: state.page,
            cart: state.cart,
            size: size,
            textScale: large ? 1.3 : 1,
            textScaler: large ? const AndroidTextCurve() : null,
          );
          await state.then?.call(tester);
          await picture(tester, state.name);
          final scroll = tester
              .state<ScrollableState>(
                find
                    .descendant(
                      of: find.byKey(const Key('item-page')),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              )
              .position;
          for (var at = 0.0; ; at += size.height / 3) {
            scroll.jumpTo(at.clamp(0, scroll.maxScrollExtent));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            _targets(tester);
            _whole(tester);
            if (at >= scroll.maxScrollExtent) break;
          }
          // The bottom is whole on the screen, over all the rest.
          expect(
            tester.getRect(itemAdd).bottom,
            lessThanOrEqualTo(size.height),
          );
          await app.done(tester);
        });
      }
    }
  }

  for (final (size, keyboard) in const [
    (Size(390, 844), 300.0),
    (Size(360, 640), 260.0),
  ]) {
    testWidgets('the button and the note stand over the keyboard, '
        '${size.height.round()}', (tester) async {
      final app = await itemApp(
        tester,
        page: shamPage(items: [_tawook()]),
        size: size,
      );
      await bringIn(tester, find.byKey(const Key('item-note')));
      await tester.tap(find.byKey(const Key('item-note')));
      showKeyboard(tester, keyboard);
      await tester.pumpAndSettle();
      final free = size.height - keyboard;
      expect(tester.takeException(), isNull);
      expect(tester.getRect(itemAdd).bottom, lessThanOrEqualTo(free));
      final note = tester.getRect(find.byType(EditableText));
      expect(note.bottom, lessThanOrEqualTo(tester.getRect(itemAdd).top));
      expect(note.top, greaterThan(60));
      expect(itemAdd.hitTestable(), findsOneWidget);
      await app.done(tester);
    });
  }

  testWidgets('film: opens, and closes', (tester) async {
    final app = await itemApp(
      tester,
      open: null,
      page: shamPage(
        items: [
          _tawook(),
          for (var i = 0; i < 4; i++)
            menuItem(_id(700 + i), 'صنف ${i + 1}', 1000, photoKey: _photo),
        ],
      ),
    );
    final row = itemRow(_tawook()['id']! as String);
    await bringIn(tester, row);
    await film(tester, 'opens', (_) => tester.tap(row));
    await tester.pumpAndSettle();
    await film(
      tester,
      'closes',
      (_) => tester.tap(find.byKey(const Key('page-back'))),
    );
    await app.done(tester);
  });
}
