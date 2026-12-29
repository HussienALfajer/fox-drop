import '../browsing/browsing.dart';
import '../cart/cart.dart';
import '../fox/fox_head.dart';

/// What the cart is on its way to.
enum GoalKind { minimum, free, reached }

/// What is left to it, by what the restaurant's page knows; the quote decides
/// (CU §10.2).
class Goal {
  const Goal({
    required this.kind,
    required this.left,
    required this.currency,
    required this.share,
  });

  final GoalKind kind;

  /// In minor units; 0 once reached.
  final String left;
  final String currency;

  /// How much of it the cart is worth, from 0 to 1, for drawing only.
  final double share;

  /// Past this share of the free delivery it is near.
  static const _near = 0.75;

  FoxFace get face => switch (kind) {
    GoalKind.minimum => FoxFace.smile,
    GoalKind.free => share > _near ? FoxFace.wink : FoxFace.happy,
    GoalKind.reached => FoxFace.celebrate,
  };
}

/// What [cart] is on its way to on [page]: the minimum order, then the free
/// delivery. Null when there is nothing to say, or when it cannot be told:
/// another restaurant's cart, or amounts in two currencies.
Goal? goalOf(Cart cart, RestaurantPage page) {
  if (cart.restaurantId != page.id) return null;
  final currency = cart.lines.first.currency;
  if (cart.lines.any((line) => line.currency != currency)) return null;
  final worth = cart.lines.fold(
    BigInt.zero,
    (sum, line) => sum + BigInt.parse(line.lineTotal),
  );

  Goal to(GoalKind kind, BigInt limit) => Goal(
    kind: kind,
    left: '${limit - worth}',
    currency: currency,
    share: worth / limit,
  );

  if (page.minimumOrder case final minimum?) {
    if (minimum.currency != currency) return null;
    final limit = BigInt.parse(minimum.amount);
    if (worth < limit) return to(GoalKind.minimum, limit);
  }
  final free = page.freeDeliveryFrom;
  if (free == null || (page.deliveryFee?.free ?? false)) return null;
  if (free.currency != currency) return null;
  final limit = BigInt.parse(free.amount);
  if (worth < limit) return to(GoalKind.free, limit);
  return Goal(kind: GoalKind.reached, left: '0', currency: currency, share: 1);
}
