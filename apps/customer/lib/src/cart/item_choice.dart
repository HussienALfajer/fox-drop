import 'package:core_api/core_api.dart';

import 'cart.dart';

typedef MenuItem = CustomerRestaurantPageDtoOutputMenuInnerItemsInner;
typedef OptionGroup =
    CustomerRestaurantPageDtoOutputMenuInnerItemsInnerOptionGroupsInner;
typedef ItemOption =
    CustomerRestaurantPageDtoOutputMenuInnerItemsInnerOptionGroupsInnerOptionsInner;

/// An item note is up to 100 characters (CU §9.4, fixed), counted as the
/// server counts them, in UTF-16 units.
const maxItemNote = 100;

/// 7 digits or more read as a phone number, which a note cannot carry (Q25),
/// also with spaces, dashes, dots, brackets or marks of direction between
/// them. The twin of the server's rule (D.19a).
final _phone = RegExp(
  r'\p{Nd}(?:[\s\p{Pd}.()+\u061c\u200e\u200f\u202a-\u202e\u2066-\u2069]*'
  r'\p{Nd}){6}',
  unicode: true,
);

bool hasPhoneNumber(String text) => _phone.hasMatch(text);

/// What a press on an option did.
enum OptionPress {
  changed,

  /// Nothing: a required choice of one is never left empty, and an unavailable
  /// option is not picked.
  kept,

  /// Nothing: the group holds its maximum.
  full,
}

/// What is chosen on an item's page (CU §9.4).
class ItemChoice {
  ItemChoice(
    this.item, {
    Map<String, Set<String>>? chosen,
    this.quantity = 1,
    this.note = '',
  }) : chosen = chosen ?? {for (final group in item.optionGroups) group.id: {}};

  /// The page opened from a line of the cart («تعديل»). An option that is gone
  /// or off is left out, so its group asks again.
  factory ItemChoice.ofLine(MenuItem item, CartLine line) => ItemChoice(
    item,
    chosen: _available(item, line.optionIds.contains),
    quantity: line.quantity,
    note: line.note ?? '',
  );

  /// The same choice on [item] as it was read again.
  ItemChoice on(MenuItem item) => ItemChoice(
    item,
    chosen: _available(
      item,
      (id) => chosen.values.any((picked) => picked.contains(id)),
    ),
    quantity: quantity,
    note: note,
  );

  static Map<String, Set<String>> _available(
    MenuItem item,
    bool Function(String id) picked,
  ) => {
    for (final group in item.optionGroups)
      group.id: group.options
          .where((option) => option.available && picked(option.id))
          .take(group.maxChoices)
          .map((option) => option.id)
          .toSet(),
  };

  final MenuItem item;
  final Map<String, Set<String>> chosen;
  int quantity;
  String note;

  /// A press on an option: a group of one choice swaps it, another adds or
  /// removes it, up to the group's maximum.
  OptionPress toggle(OptionGroup group, String optionId) {
    final option = group.options.firstWhere((o) => o.id == optionId);
    final picked = chosen[group.id]!;
    if (picked.contains(optionId)) {
      if (_oneOf(group)) return OptionPress.kept;
      picked.remove(optionId);
    } else if (!option.available) {
      return OptionPress.kept;
    } else if (group.maxChoices == 1) {
      picked
        ..clear()
        ..add(optionId);
    } else if (picked.length < group.maxChoices) {
      picked.add(optionId);
    } else {
      return OptionPress.full;
    }
    return OptionPress.changed;
  }

  static bool _oneOf(OptionGroup group) =>
      group.minChoices == 1 && group.maxChoices == 1;

  /// The groups whose minimum is not reached yet.
  List<OptionGroup> get incompleteGroups => [
    for (final group in item.optionGroups)
      if (chosen[group.id]!.length < group.minChoices) group,
  ];

  /// Whether every required choice is made.
  bool get whole => incompleteGroups.isEmpty;

  /// Whether the price is «من»: a choice that may change it is still missing.
  bool get isFrom =>
      !whole &&
      unitPrice != null &&
      item.optionGroups.any(
        (group) =>
            group.minChoices > 0 &&
            group.options.any((option) => _delta(option) != BigInt.zero),
      );

  String? get trimmedNote {
    final value = note.trim();
    return value.isEmpty ? null : value;
  }

  bool get noteHasPhone => hasPhoneNumber(note);

  static BigInt _delta(ItemOption option) =>
      BigInt.parse(option.priceDelta!.amount);

  bool _sameCurrency(ItemOption option) =>
      option.priceDelta!.currency == item.price!.currency;

  /// What the available options of [group] add, the least first.
  static List<BigInt> _deltas(
    OptionGroup group, {
    Set<String> without = const {},
  }) => [
    for (final option in group.options)
      if (option.available && !without.contains(option.id)) _delta(option),
  ]..sort();

  /// The item's price with what is chosen, in minor units, and with the
  /// cheapest available options for what is still required: with nothing chosen
  /// it is the menu's own «من» (CU §9.3). Null when it would add up two
  /// currencies, as the server refuses to.
  String? get unitPrice {
    var total = BigInt.parse(item.price!.amount);
    for (final group in item.optionGroups) {
      final picked = chosen[group.id]!;
      for (final option in group.options) {
        if (!picked.contains(option.id)) continue;
        if (!_sameCurrency(option)) return null;
        total += _delta(option);
      }
      final missing = group.minChoices - picked.length;
      if (missing <= 0) continue;
      if (!group.options.every(_sameCurrency)) return null;
      total += _deltas(
        group,
        without: picked,
      ).take(missing).fold(BigInt.zero, (sum, delta) => sum + delta);
    }
    return total.toString();
  }

  /// [unitPrice] for all of them.
  String? get linePrice => switch (unitPrice) {
    final unit? => (BigInt.parse(unit) * BigInt.from(quantity)).toString(),
    null => null,
  };

  /// What [option] shows it adds, in minor units, or null for nothing: in a
  /// required choice of one, over the cheapest available one, which «من» holds
  /// already; elsewhere its own.
  String? extraOf(OptionGroup group, ItemOption option) {
    var extra = _delta(option);
    if (_oneOf(group) && group.options.every(_sameCurrency)) {
      extra -= _deltas(group).firstOrNull ?? BigInt.zero;
    }
    return extra > BigInt.zero ? extra.toString() : null;
  }

  /// How many of the same line [cart] holds already, the line with the key
  /// [editing] not counted: together they are at most [maxQuantity].
  int heldIn(Cart? cart, String restaurantId, {String? editing}) {
    if (cart == null || cart.restaurantId != restaurantId) return 0;
    final key = toLine().key;
    if (key == editing) return 0;
    return cart.lines
        .where((line) => line.key == key)
        .fold(0, (sum, line) => sum + line.quantity);
  }

  /// The cart line, in the menu's option order.
  CartLine toLine() {
    final picked = [
      for (final group in item.optionGroups)
        for (final option in group.options)
          if (chosen[group.id]!.contains(option.id)) option,
    ];
    return CartLine(
      itemId: item.id,
      name: item.name,
      optionIds: [for (final option in picked) option.id],
      optionNames: [for (final option in picked) option.name],
      quantity: quantity,
      note: trimmedNote,
      // Without a sum it is never added: the page and «اطلب مرة أخرى» see to it.
      unitPrice: unitPrice ?? item.price!.amount,
      currency: item.price!.currency,
    );
  }
}
