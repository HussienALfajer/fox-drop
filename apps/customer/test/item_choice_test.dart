import 'package:core_api/core_api.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/cart/item_choice.dart';
import 'package:customer/src/orders/order_again.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

CustomerRestaurantPageDtoOutput _page(List<Map<String, Object?>> items) =>
    CoreApi().serializers.deserializeWith(
      CustomerRestaurantPageDtoOutput.serializer,
      shamPage(items: items),
    )!;

MenuItem _item(
  List<Map<String, Object?>> groups, {
  int price = 14000,
  Map<String, Object?>? fromPrice,
}) => _page([
  menuItem(
    shawarmaId,
    'شيش طاووق',
    price,
    groups: groups,
    fromPrice: fromPrice,
  ),
]).menu.first.items.first;

String _id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

/// The size of the drawing: one of three, the dearest off.
Map<String, Object?> _size() => menuGroup(_id(1), 'الحجم', 1, 1, [
  menuOption(_id(11), 'وجبة لشخص', 1000),
  menuOption(_id(12), 'نصف كيلو', 16000),
  menuOption(_id(13), 'كيلو كامل', 42000, available: false),
]);

Map<String, Object?> _bread() => menuGroup(_id(2), 'الخبز', 1, 1, [
  menuOption(_id(21), 'خبز تنور', 0),
  menuOption(_id(22), 'خبز صاج', 0),
]);

Map<String, Object?> _extras() => menuGroup(_id(3), 'إضافات', 0, 2, [
  menuOption(_id(31), 'بصل مشوي', 0),
  menuOption(_id(32), 'بندورة مشوية', 1000),
  menuOption(_id(33), 'صلصة ثوم', 1500),
  menuOption(_id(34), 'لبن بالخيار', 2000, available: false),
]);

/// Two to four kinds, the cheapest off.
Map<String, Object?> _kinds() => menuGroup(_id(4), 'أنواع المشاوي', 2, 4, [
  menuOption(_id(41), 'كباب', 0, available: false),
  menuOption(_id(42), 'شيش', 500),
  menuOption(_id(43), 'شقف', 3500),
  menuOption(_id(44), 'كبدة', 700),
  menuOption(_id(45), 'ريش', 6000),
  menuOption(_id(46), 'كفتة', 900),
]);

Cart _cart(List<CartLine> lines, {String restaurant = shamId}) => Cart(
  restaurantId: restaurant,
  restaurantName: 'مطعم الشام',
  lines: lines,
  changedAt: DateTime.utc(2026, 12, 28),
);

void main() {
  group('picking (CU §9.4)', () {
    test('a required choice of one changes, and is never left empty', () {
      final choice = ItemChoice(_item([_size()]));
      final size = choice.item.optionGroups.first;
      expect(choice.toggle(size, _id(11)), OptionPress.changed);
      expect(choice.toggle(size, _id(12)), OptionPress.changed);
      expect(choice.chosen[size.id], {_id(12)});
      expect(choice.toggle(size, _id(12)), OptionPress.kept);
      expect(choice.chosen[size.id], {_id(12)});
    });

    test('an optional choice of one can be taken off', () {
      final choice = ItemChoice(
        _item([
          menuGroup(_id(5), 'مشروب', 0, 1, [
            menuOption(_id(51), 'عيران', 1000),
            menuOption(_id(52), 'كولا', 1500),
          ]),
        ]),
      );
      final drink = choice.item.optionGroups.first;
      choice.toggle(drink, _id(51));
      choice.toggle(drink, _id(52));
      expect(choice.chosen[drink.id], {_id(52)});
      expect(choice.toggle(drink, _id(52)), OptionPress.changed);
      expect(choice.chosen[drink.id], isEmpty);
    });

    test('over the maximum nothing changes, and it is answered', () {
      final choice = ItemChoice(_item([_extras()]));
      final extras = choice.item.optionGroups.first;
      choice.toggle(extras, _id(31));
      choice.toggle(extras, _id(32));
      expect(choice.toggle(extras, _id(33)), OptionPress.full);
      expect(choice.chosen[extras.id], {_id(31), _id(32)});
      expect(choice.toggle(extras, _id(31)), OptionPress.changed);
      expect(choice.toggle(extras, _id(33)), OptionPress.changed);
    });

    test('an unavailable option cannot be picked (CU §9.3)', () {
      final choice = ItemChoice(_item([_size()]));
      final size = choice.item.optionGroups.first;
      expect(choice.toggle(size, _id(13)), OptionPress.kept);
      expect(choice.chosen[size.id], isEmpty);
    });
  });

  group('the price', () {
    test('until it is whole it is the least it can still be', () {
      final choice = ItemChoice(
        _item([_size(), _bread(), _extras()], fromPrice: try_(15000)),
      );
      final [size, bread, extras] = choice.item.optionGroups.toList();
      expect(choice.isFrom, isTrue);
      expect(choice.unitPrice, '15000');
      choice.toggle(extras, _id(33));
      expect(choice.unitPrice, '16500');
      choice.toggle(size, _id(12));
      // The bread is still missing, and it is free.
      expect(choice.isFrom, isTrue);
      expect(choice.unitPrice, '31500');
      choice.toggle(bread, _id(21));
      expect(choice.isFrom, isFalse);
      expect(choice.unitPrice, '31500');
      choice.quantity = 3;
      expect(choice.linePrice, '94500');
      expect(choice.toLine().lineTotal, '94500');
    });

    test('required choices that cost nothing leave the price as it is', () {
      final choice = ItemChoice(_item([_bread()]));
      expect(choice.whole, isFalse);
      expect(choice.isFrom, isFalse);
      expect(choice.unitPrice, '14000');
    });

    test('a group of two to four counts the cheapest that are left', () {
      final choice = ItemChoice(_item([_kinds()], fromPrice: try_(15200)));
      final kinds = choice.item.optionGroups.first;
      expect(choice.unitPrice, '15200');
      choice.toggle(kinds, _id(45));
      expect(choice.unitPrice, '20500');
      choice.toggle(kinds, _id(42));
      expect(choice.isFrom, isFalse);
      expect(choice.unitPrice, '20500');
      choice.toggle(kinds, _id(43));
      expect(choice.unitPrice, '24000');
    });

    test(
      'whatever the order of the choices, the button and the line agree',
      () {
        final picks = [(0, _id(12)), (1, _id(22)), (2, _id(31)), (2, _id(33))];
        void permute(List<(int, String)> done, List<(int, String)> left) {
          if (left.isEmpty) {
            final choice = ItemChoice(
              _item([_size(), _bread(), _extras()]),
              quantity: 4,
            );
            for (final (group, option) in done) {
              choice.toggle(choice.item.optionGroups[group], option);
            }
            expect(choice.unitPrice, '31500');
            expect(choice.linePrice, choice.toLine().lineTotal);
            expect(choice.toLine().optionIds, [
              for (final (_, id) in picks) id,
            ]);
            return;
          }
          for (final next in left) {
            permute([...done, next], [...left]..remove(next));
          }
        }

        permute([], picks);
      },
    );

    test('a required choice of one is priced over the cheapest available', () {
      final choice = ItemChoice(_item([_size(), _kinds(), _extras()]));
      String? extra(int group, int option) {
        final of = choice.item.optionGroups[group];
        return choice.extraOf(of, of.options[option]);
      }

      expect(
        [for (var i = 0; i < 3; i++) extra(0, i)],
        [null, '15000', '41000'],
      );
      // Two of several, and what may be left out: their own prices.
      expect(extra(1, 0), isNull);
      expect(extra(1, 1), '500');
      expect(extra(2, 0), isNull);
      expect(extra(2, 2), '1500');
    });

    test('an unavailable option under the cheapest one shows no price', () {
      final choice = ItemChoice(
        _item([
          menuGroup(_id(1), 'الحجم', 1, 1, [
            menuOption(_id(11), 'صغير', 0, available: false),
            menuOption(_id(12), 'وسط', 1000),
          ]),
        ]),
      );
      final size = choice.item.optionGroups.first;
      expect(choice.extraOf(size, size.options[0]), isNull);
      expect(choice.extraOf(size, size.options[1]), isNull);
      expect(choice.unitPrice, '15000');
    });

    test('no sum over two currencies', () {
      final choice = ItemChoice(
        _item([
          menuGroup(_id(1), 'الحجم', 1, 1, [
            menuOption(_id(11), 'صغير', 0),
            {
              ...menuOption(_id(12), 'كبير', 0),
              'priceDelta': {'amount': '200', 'currency': 'USD'},
            },
          ]),
          _extras(),
        ]),
      );
      final [size, extras] = choice.item.optionGroups.toList();
      expect(choice.isFrom, isFalse);
      expect(choice.unitPrice, isNull);
      expect(choice.linePrice, isNull);
      expect(choice.extraOf(size, size.options[1]), '200');
      choice.toggle(size, _id(11));
      choice.toggle(extras, _id(33));
      expect(choice.unitPrice, '15500');
      choice.toggle(size, _id(12));
      expect(choice.whole, isTrue);
      expect(choice.unitPrice, isNull);
    });
  });

  group('how many can be added', () {
    ItemChoice hummus({String note = ''}) =>
        ItemChoice(_item([]), quantity: 9, note: note);

    test('20, less what an equal line of the cart holds', () {
      final choice = hummus();
      final line = choice.toLine().copyWith(quantity: 15);
      expect(choice.heldIn(null, shamId), 0);
      expect(choice.heldIn(_cart([line]), shamId), 15);
      expect(choice.heldIn(_cart([line], restaurant: nourId), shamId), 0);
      // Another note is another line.
      expect(hummus(note: 'بدون بصل').heldIn(_cart([line]), shamId), 0);
    });

    test('the line that is edited does not count, an equal one does', () {
      final edited = hummus(note: 'بدون بصل').toLine();
      final plain = hummus().toLine().copyWith(quantity: 6);
      final cart = _cart([edited, plain]);
      final choice = ItemChoice.ofLine(_item([]), edited);
      expect(choice.heldIn(cart, shamId, editing: edited.key), 0);
      choice.note = '';
      expect(choice.heldIn(cart, shamId, editing: edited.key), 6);
    });
  });

  group('a new read of the menu', () {
    test('releases an option that is off, and keeps the rest', () {
      final choice = ItemChoice(
        _item([_size(), _extras()]),
        quantity: 3,
        note: 'بدون بصل',
      );
      final [size, extras] = choice.item.optionGroups.toList();
      choice.toggle(size, _id(12));
      choice.toggle(extras, _id(33));

      final after = choice.on(
        _item([
          menuGroup(_id(1), 'الحجم', 1, 1, [
            menuOption(_id(11), 'وجبة لشخص', 1200),
            menuOption(_id(12), 'نصف كيلو', 16000, available: false),
          ]),
          menuGroup(_id(3), 'إضافات', 0, 2, [
            menuOption(_id(33), 'صلصة ثوم', 1700),
          ]),
        ]),
      );
      expect(after.chosen[_id(1)], isEmpty);
      expect(after.chosen[_id(3)], {_id(33)});
      expect(after.incompleteGroups.map((group) => group.id), [_id(1)]);
      expect(after.unitPrice, '16900');
      expect(after.quantity, 3);
      expect(after.note, 'بدون بصل');
    });

    test('a line whose option is off opens with its group to choose', () {
      final whole = ItemChoice(_item([_size(), _bread()]));
      final [size, bread] = whole.item.optionGroups.toList();
      whole
        ..toggle(size, _id(12))
        ..toggle(bread, _id(22));
      final now = _item([
        menuGroup(_id(1), 'الحجم', 1, 1, [
          menuOption(_id(11), 'وجبة لشخص', 1000),
          menuOption(_id(12), 'نصف كيلو', 16000, available: false),
        ]),
        _bread(),
      ]);
      final choice = ItemChoice.ofLine(now, whole.toLine());
      expect(choice.incompleteGroups.map((group) => group.id), [_id(1)]);
      expect(choice.chosen[_id(2)], {_id(22)});
    });
  });

  group('a phone number in a note (Q25)', () {
    // The server's list: `quote-route.test.ts` (D.19a).
    const notes = {
      '0933123456': true,
      '٠٩٣٣١٢٣٤٥٦': true,
      '1234567': true,
      '0944 123 456': true,
      '+963-944-123-456': true,
      '+963 (944) 123.456': true,
      '٠٩٤٤ ١٢٣ ٤٥٦': true,
      '0944\u00a0123\u2011456': true,
      '\u200e0944\u200f 123\u2069 456': true,
      'اتصل 0944 – 123 – 456 عند الوصول': true,
      '123456': false,
      '123 456': false,
      '12/1/2027': false,
      '2 كباب و 3 لبن': false,
      '1234, 5678': false,
      '1234، 5678': false,
      'طابق 12 شقة 34 باب 567': false,
      'بدون بصل': false,
    };
    for (final MapEntry(key: note, value: refused) in notes.entries) {
      test('«$note» is ${refused ? 'refused' : 'accepted'}', () {
        expect(hasPhoneNumber(note), refused);
      });
    }

    test('ordering again leaves out a refused note and keeps the line', () {
      final page = _page([menuItem(shawarmaId, 'حمص', 4000)]);
      OrderedLine line(String note) => (
        itemId: shawarmaId,
        name: 'حمص',
        quantity: 2,
        note: note,
        optionIds: const [],
      );
      final rebuilt = rebuildLines(
        [line('0944 123 456'), line('بدون بصل')],
        page.menu,
        const {},
      );
      expect(rebuilt.skipped, isEmpty);
      expect(rebuilt.lines.map((line) => line.note), [null, 'بدون بصل']);
    });
  });
}
