import 'dart:async';
import 'dart:convert';

import 'package:core_auth/core_auth.dart';
import 'package:core_storage/core_storage.dart';
import 'package:customer/src/cart/cart.dart';
import 'package:customer/src/device.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

/// A phone that is slow to keep the cart, or cannot.
class _SlowStore extends MemoryDeviceStore {
  Completer<void>? gate;
  bool full = false;

  Future<void> _turn(String key) async {
    if (key != 'cart') return;
    await gate?.future;
    if (full) throw StateError('no room');
  }

  @override
  Future<void> write(String key, String value) async {
    await _turn(key);
    await super.write(key, value);
  }

  @override
  Future<void> delete(String key) async {
    await _turn(key);
    await super.delete(key);
  }
}

void main() {
  late _SlowStore store;
  late ProviderContainer container;
  late CartController carts;
  final line = cartLine();

  setUp(() async {
    store = _SlowStore();
    container = appContainer(
      overrides: [deviceStoreProvider.overrideWithValue(store)],
    );
    carts = container.read(cartProvider.notifier);
    await container.read(cartProvider.future);
  });
  tearDown(() => container.dispose());

  int? shown() => container
      .read(cartProvider)
      .value
      ?.cart
      ?.lines
      .fold<int>(0, (sum, line) => sum + line.quantity);
  int? kept() => switch (store.values['cart']) {
    final stored? => Cart.fromJson(
      jsonDecode(stored) as Map<String, dynamic>,
    ).lines.fold<int>(0, (sum, line) => sum + line.quantity),
    null => null,
  };
  Future<void> add() => carts.add(shamId, 'مطعم الشام', line);

  // CU §9.3 (U40): quick presses all count.
  test('«+» right after the trash starts from nothing', () async {
    await add();
    final gate = store.gate = Completer();
    final both = [carts.takeOne(line.key), add()];
    await pumpEventQueue();
    expect(shown(), 1);
    gate.complete();
    await Future.wait(both);
    expect((shown(), kept()), (1, 1));
  });

  test('the trash right after «+» leaves what was there', () async {
    await add();
    final gate = store.gate = Completer();
    final both = [add(), carts.takeOne(line.key), carts.takeOne(line.key)];
    await pumpEventQueue();
    expect(shown(), isNull);
    gate.complete();
    await Future.wait(both);
    expect((shown(), kept()), (null, null));
  });

  test('two that the phone cannot keep are both taken back', () async {
    final gate = store.gate = Completer();
    store.full = true;
    final both = [
      for (var i = 0; i < 2; i++) expectLater(add(), throwsStateError),
    ];
    await pumpEventQueue();
    gate.complete();
    await Future.wait(both);
    expect((shown(), kept()), (null, null));
  });

  test('the last one that cannot be taken off stays', () async {
    await add();
    store.full = true;
    await expectLater(carts.takeOne(line.key), throwsStateError);
    expect((shown(), kept()), (1, 1));
  });

  // CU §10.1: «تراجع».
  group('a line that was removed', () {
    final other = cartLine(note: 'بدون ثوم', quantity: 3);
    List<String> keys() => [
      for (final each in container.read(cartProvider).value!.cart!.lines)
        each.key,
    ];

    test('comes back to its place', () async {
      await add();
      await carts.add(shamId, 'مطعم الشام', other);
      final before = container.read(cartProvider).value!.cart!;
      await carts.removeKey(line.key);
      await carts.giveBack(before, 0);
      expect(keys(), [line.key, other.key]);
      expect(kept(), 4);
    });

    test('joins the same line that was added again meanwhile', () async {
      await add();
      final before = container.read(cartProvider).value!.cart!;
      await carts.removeKey(line.key);
      await add();
      await carts.giveBack(before, 0);
      expect(keys(), [line.key]);
      expect(kept(), 2);
    });

    test('brings back the cart it emptied, with its code', () async {
      await add();
      await carts.setCode('FOX20');
      final before = container.read(cartProvider).value!.cart!;
      await carts.removeKey(line.key);
      expect(container.read(cartProvider).value!.cart, isNull);
      await carts.giveBack(before, 0);
      final now = container.read(cartProvider).value!.cart!;
      expect((now.restaurantId, now.code), (shamId, 'FOX20'));
    });

    test('stays out of the cart of another restaurant', () async {
      await add();
      final before = container.read(cartProvider).value!.cart!;
      await carts.startNew(nourId, 'مطعم النور', other);
      await carts.giveBack(before, 0);
      expect(keys(), [other.key]);
    });
  });
}
