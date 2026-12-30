import 'dart:async';
import 'dart:convert';

import 'package:core_storage/core_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../device.dart';

/// The cart is kept on the device this long after its last change (CU
/// §10.1, fixed).
const cartLifetime = Duration(hours: 24);

const _cartKey = 'cart';

/// A line of the cart: an item with its chosen options, quantity and note.
/// The same item with other options or another note is another line (CU
/// §9.4).
class CartLine {
  const CartLine({
    required this.itemId,
    required this.name,
    required this.optionIds,
    required this.optionNames,
    required this.quantity,
    required this.note,
    required this.unitPrice,
    required this.currency,
  });

  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
    itemId: json['itemId'] as String,
    name: json['name'] as String,
    optionIds: (json['optionIds'] as List).cast<String>(),
    optionNames: (json['optionNames'] as List).cast<String>(),
    quantity: json['quantity'] as int,
    note: json['note'] as String?,
    unitPrice: json['unitPrice'] as String,
    currency: json['currency'] as String,
  );

  final String itemId;
  final String name;
  final List<String> optionIds;
  final List<String> optionNames;
  final int quantity;
  final String? note;

  /// The unit price the customer last saw, in minor units: the quote's
  /// `knownUnitPrice` (CU §10.1).
  final String unitPrice;
  final String currency;

  /// Lines with this key are one line: the same item, options and note.
  String get key => jsonEncode([
    itemId,
    [...optionIds]..sort(),
    note,
  ]);

  String get lineTotal =>
      (BigInt.parse(unitPrice) * BigInt.from(quantity)).toString();

  CartLine copyWith({int? quantity, String? unitPrice}) => CartLine(
    itemId: itemId,
    name: name,
    optionIds: optionIds,
    optionNames: optionNames,
    quantity: quantity ?? this.quantity,
    note: note,
    unitPrice: unitPrice ?? this.unitPrice,
    currency: currency,
  );

  Map<String, dynamic> toJson() => {
    'itemId': itemId,
    'name': name,
    'optionIds': optionIds,
    'optionNames': optionNames,
    'quantity': quantity,
    'note': note,
    'unitPrice': unitPrice,
    'currency': currency,
  };
}

/// One restaurant's cart (CU §10.1).
class Cart {
  const Cart({
    required this.restaurantId,
    required this.restaurantName,
    required this.lines,
    required this.changedAt,
    this.code,
  });

  factory Cart.fromJson(Map<String, dynamic> json) => Cart(
    restaurantId: json['restaurantId'] as String,
    restaurantName: json['restaurantName'] as String,
    lines: [
      for (final line in json['lines'] as List)
        CartLine.fromJson(line as Map<String, dynamic>),
    ],
    changedAt: DateTime.parse(json['changedAt'] as String),
    code: json['code'] as String?,
  );

  final String restaurantId;
  final String restaurantName;
  final List<CartLine> lines;
  final DateTime changedAt;

  /// The order's code (CU §10.4), as the customer typed it, sent with every
  /// quote and the order command; null without one. One code per order.
  final String? code;

  /// The same, last changed at [at].
  Cart changed(DateTime at) => Cart(
    restaurantId: restaurantId,
    restaurantName: restaurantName,
    lines: lines,
    changedAt: at,
    code: code,
  );

  Map<String, dynamic> toJson() => {
    'restaurantId': restaurantId,
    'restaurantName': restaurantName,
    'lines': [for (final line in lines) line.toJson()],
    'changedAt': changedAt.toUtc().toIso8601String(),
    'code': code,
  };
}

/// Whether [a] and [b] order the same things, whatever they cost.
bool sameOrder(Cart a, Cart b) =>
    a.restaurantId == b.restaurantId &&
    a.lines.length == b.lines.length &&
    a.lines.indexed.every((each) {
      final (at, line) = each;
      return line.key == b.lines[at].key &&
          line.quantity == b.lines[at].quantity;
    });

class CartState {
  const CartState(this.cart, {this.expired = false});

  /// Null while empty.
  final Cart? cart;

  /// «انتهت صلاحية سلتك»: the stored cart was older than [cartLifetime].
  /// It stays until the next item is added.
  final bool expired;

  bool get isEmpty => cart == null;
}

/// What [CartController.add] did.
enum CartAdd { added, otherRestaurant }

/// The cart, kept on the device (owner decision 2026-11-07).
class CartController extends AsyncNotifier<CartState> {
  DeviceStore get _store => ref.read(deviceStoreProvider);

  DateTime _now() => ref.read(clockProvider)();

  /// How long [cart] is still kept when nothing touches it (CU §10.1).
  Duration left(Cart cart) => cartLifetime - _now().difference(cart.changedAt);

  @override
  Future<CartState> build() async {
    try {
      final stored = await _store.read(_cartKey);
      if (stored == null) return const CartState(null);
      final cart = Cart.fromJson(jsonDecode(stored) as Map<String, dynamic>);
      if (_now().difference(cart.changedAt) > cartLifetime) {
        await _store.delete(_cartKey);
        return const CartState(null, expired: true);
      }
      return CartState(cart);
    } on Object {
      // An unreadable value starts an empty cart.
      unawaited(_store.delete(_cartKey).catchError((Object _) {}));
      return const CartState(null);
    }
  }

  /// Adds [line] from the restaurant; a line with the same item, options and
  /// note gains its quantity, up to [maxQuantity]. A cart of another
  /// restaurant is left as it is: the screen asks first (CU §10.1), then
  /// calls [startNew].
  Future<CartAdd> add(
    String restaurantId,
    String restaurantName,
    CartLine line,
  ) async {
    final current = await _fresh();
    if (current != null && current.restaurantId != restaurantId) {
      return CartAdd.otherRestaurant;
    }
    final lines = [...?current?.lines];
    final index = lines.indexWhere((l) => l.key == line.key);
    if (index == -1) {
      lines.add(line);
    } else {
      final quantity = lines[index].quantity + line.quantity;
      lines[index] = line.copyWith(
        quantity: quantity > maxQuantity ? maxQuantity : quantity,
      );
    }
    await _save(restaurantId, restaurantName, lines, code: current?.code);
    return CartAdd.added;
  }

  /// «سلة جديدة»: empties the cart and starts it with [line].
  Future<void> startNew(
    String restaurantId,
    String restaurantName,
    CartLine line,
  ) => _save(restaurantId, restaurantName, [line]);

  /// The cart rebuilt from an order (CU §11.9, §12.3), replacing whatever
  /// it held: the screen asks first when it is not empty.
  Future<void> replaceWith(
    String restaurantId,
    String restaurantName,
    List<CartLine> lines,
  ) => _save(restaurantId, restaurantName, lines);

  /// «−» and «+»; 0 removes the line.
  Future<void> setQuantity(int index, int quantity) => _change((lines) {
    if (index >= lines.length) return;
    if (quantity <= 0) {
      lines.removeAt(index);
    } else {
      lines[index] = lines[index].copyWith(
        quantity: quantity > maxQuantity ? maxQuantity : quantity,
      );
    }
  });

  /// «−» on a row of the menu: one less of the line with [key], whatever the
  /// row shows; the last one takes the line with it.
  Future<void> takeOne(String key) => _change((lines) {
    final index = lines.indexWhere((l) => l.key == key);
    if (index == -1) return;
    final quantity = lines[index].quantity - 1;
    if (quantity == 0) {
      lines.removeAt(index);
    } else {
      lines[index] = lines[index].copyWith(quantity: quantity);
    }
  });

  /// «+» on a line of the cart: one more of the line with [key].
  Future<void> addOne(String key) => _change((lines) {
    final index = lines.indexWhere((l) => l.key == key);
    if (index == -1 || lines[index].quantity >= maxQuantity) return;
    lines[index] = lines[index].copyWith(quantity: lines[index].quantity + 1);
  });

  Future<void> remove(int index) => _change((lines) {
    if (index < lines.length) lines.removeAt(index);
  });

  /// «تعديل»: the item page's new choice for the line with [key]. A choice
  /// that matches another line joins it (CU §9.4). False when the line is no
  /// longer in the cart, which is left as it is.
  Future<bool> replace(String key, CartLine line) async {
    var found = false;
    await _change((lines) {
      final index = lines.indexWhere((l) => l.key == key);
      if (index == -1) return;
      found = true;
      final other = lines.indexWhere((l) => l.key == line.key);
      if (other == -1 || other == index) {
        lines[index] = line;
        return;
      }
      final quantity = lines[other].quantity + line.quantity;
      lines[other] = line.copyWith(
        quantity: quantity > maxQuantity ? maxQuantity : quantity,
      );
      lines.removeAt(index);
    });
    return found;
  }

  /// «حذف» on a problem: the line with [key], if it is still in the cart.
  Future<void> removeKey(String key) =>
      _change((lines) => lines.removeWhere((l) => l.key == key));

  /// «تراجع»: the line that was at [at] of [from], as it was. It goes back to
  /// its place, or joins the same line when that was added again meanwhile; a
  /// cart that was emptied comes back with its restaurant and its code. Nothing
  /// happens when another restaurant's cart began, and an emptied one whose 24
  /// hours have passed since [from] last changed has expired.
  Future<void> giveBack(Cart from, int at) async {
    final line = from.lines[at];
    final current = await _fresh();
    if (current != null && current.restaurantId != from.restaurantId) return;
    if (current == null && _now().difference(from.changedAt) > cartLifetime) {
      return _keep(const CartState(null, expired: true));
    }
    final lines = [...?current?.lines];
    final same = lines.indexWhere((l) => l.key == line.key);
    if (same == -1) {
      lines.insert(at.clamp(0, lines.length), line);
    } else {
      final quantity = lines[same].quantity + line.quantity;
      lines[same] = lines[same].copyWith(
        quantity: quantity > maxQuantity ? maxQuantity : quantity,
      );
    }
    await _save(
      from.restaurantId,
      from.restaurantName,
      lines,
      code: current == null ? from.code : current.code,
    );
  }

  /// «موافق» on «تغيّر سعر…» (CU Appendix C): the customer saw the new price
  /// of the line with [key], if it is still in the cart.
  Future<void> acceptPrice(String key, String unitPrice) => _change((lines) {
    final index = lines.indexWhere((l) => l.key == key);
    if (index != -1) {
      lines[index] = lines[index].copyWith(unitPrice: unitPrice);
    }
  });

  /// «تطبيق» (CU §10.4): the code for the order, trimmed and with Western
  /// digits (AP §4.7); the server checks it with every quote. Null is
  /// «إزالة».
  Future<void> setCode(String? code) async {
    final cart = await _fresh();
    if (cart == null) return;
    final trimmed = code == null ? null : withWesternDigits(code).trim();
    await _save(
      cart.restaurantId,
      cart.restaurantName,
      cart.lines,
      code: trimmed == null || trimmed.isEmpty ? null : trimmed,
    );
  }

  /// After the order is placed (CU §10.7).
  Future<void> clear() => _keep(const CartState(null));

  /// The order that was sent with [sent] is given up, a day later: the cart
  /// goes with it while it is still that one, or its last minute could make a
  /// second order.
  Future<void> expireWith(Cart sent) async {
    final cart = await _fresh();
    if (cart != null && sameOrder(cart, sent)) {
      await _keep(const CartState(null, expired: true));
    }
  }

  /// The cart, emptied first when it is older than [cartLifetime] (CU
  /// §10.1): checkout and the order command read it through this.
  Future<Cart?> current() => _fresh();

  Future<Cart?> _fresh() async {
    await future;
    // As it is now: another change of the same moment may have come first.
    final cart = state.requireValue.cart;
    if (cart != null && _now().difference(cart.changedAt) > cartLifetime) {
      await _keep(const CartState(null, expired: true));
      // Another change may have begun a new one meanwhile.
      return state.value?.cart;
    }
    return cart;
  }

  Future<void> _change(void Function(List<CartLine> lines) change) async {
    final cart = await _fresh();
    if (cart == null) return;
    final lines = [...cart.lines];
    change(lines);
    await _save(cart.restaurantId, cart.restaurantName, lines, code: cart.code);
  }

  /// A new cart ([startNew], [replaceWith]) starts without a code.
  Future<void> _save(
    String restaurantId,
    String restaurantName,
    List<CartLine> lines, {
    String? code,
  }) async {
    if (lines.isEmpty) return clear();
    await _keep(
      CartState(
        Cart(
          restaurantId: restaurantId,
          restaurantName: restaurantName,
          lines: List.unmodifiable(lines),
          changedAt: _now(),
          code: code,
        ),
      ),
    );
  }

  /// What the phone holds, while changes are on their way to it.
  CartState? _kept;
  Future<void> _writing = Future.value();

  /// Shows [next] at once, so that the next change starts from it, and puts it
  /// on the phone after the changes before it. When the phone cannot keep it,
  /// what it holds is shown again: a second try would add it twice.
  Future<void> _keep(CartState next) async {
    _kept ??= state.value;
    state = AsyncData(next);
    final write = _writing.then((_) async {
      if (next.cart case final cart?) {
        await _store.write(_cartKey, jsonEncode(cart.toJson()));
      } else {
        await _store.delete(_cartKey);
      }
      _kept = next;
    });
    _writing = write.catchError((Object _) {});
    try {
      await write;
    } on Object {
      if (ref.mounted && identical(state.value, next)) {
        state = AsyncData(_kept ?? const CartState(null));
      }
      rethrow;
    }
  }
}

/// [text] with Arabic-Indic and Persian digits as Western ones (AP §4.7),
/// every other character kept.
String withWesternDigits(String text) => String.fromCharCodes(
  text.runes.map(
    (c) => c >= 0x0660 && c <= 0x0669
        ? c - 0x0660 + 0x30
        : c >= 0x06F0 && c <= 0x06F9
        ? c - 0x06F0 + 0x30
        : c,
  ),
);

/// The longest code the quote takes (the server's `promoCodeInput`).
const maxCodeLength = 40;

/// A line's quantity is 1 to 20 (CU §9.4, fixed).
const maxQuantity = 20;

final cartProvider = AsyncNotifierProvider<CartController, CartState>(
  CartController.new,
);
