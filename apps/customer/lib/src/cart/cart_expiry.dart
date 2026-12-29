import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cart.dart';

/// Ends the cart a day after its last change (CU §10.1) while [child] shows it,
/// though nothing touches it, also when the day passed in the background.
class CartExpiry extends ConsumerStatefulWidget {
  const CartExpiry({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<CartExpiry> createState() => _CartExpiryState();
}

class _CartExpiryState extends ConsumerState<CartExpiry> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _look);
    ref.listenManual(
      cartProvider.select((carts) => carts.value?.cart),
      (_, cart) => _wait(cart),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Reading it ends it when its time has passed.
  void _look() {
    _looked = true;
    unawaited(
      // The phone could not keep the change: it is ended at a later look.
      ref.read(cartProvider.notifier).current().catchError((Object _) => null),
    );
  }

  void _wait(Cart? cart) {
    _timer?.cancel();
    if (cart == null) return;
    final left = ref.read(cartProvider.notifier).left(cart);
    // One that could not be ended comes back with its time passed.
    _timer = Timer(
      !left.isNegative
          ? left + const Duration(seconds: 1)
          : _looked
          ? _again
          : Duration.zero,
      _look,
    );
  }

  bool _looked = false;
  static const _again = Duration(minutes: 1);

  @override
  Widget build(BuildContext context) => widget.child;
}
