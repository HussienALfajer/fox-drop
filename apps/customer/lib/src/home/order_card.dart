import 'dart:async';
import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/rail.dart';
import '../drawn_at.dart';
import '../fox/fox.dart';
import '../fox/in_sight.dart';
import '../fox/loop.dart';
import '../fox/order_fox.dart';
import '../orders/order_live.dart';
import '../orders/order_screen.dart';
import 'opening.dart';
import 'parts.dart';
import 'spring.dart';

/// What the fox does while an order runs, from its status.
OrderStage orderStageOf(String status) => switch (status) {
  'accepted' => OrderStage.cooking,
  'ready' => OrderStage.ready,
  'pickedUp' || 'picked_up' => OrderStage.riding,
  'arrived' => OrderStage.atDoor,
  _ => OrderStage.waiting,
};

/// What the home says of a running order: on its card, on the thin bar and in
/// the list of several.
class OrderWords {
  OrderWords(this.l10n, this.order);

  final AppLocalizations l10n;
  final CustomerOrder order;

  /// «طلبك من {المطعم}», or that it is a free re-delivery (CU §11.2).
  String get whose => switch (order.redeliveryOf) {
    final of? => l10n.redeliveryOf(of.number),
    null => l10n.customerOrderFrom(order.restaurant.nameAr),
  };

  /// The state in the words of the order's own screen (CU §11.2).
  String get title => titleTexts(l10n, order).$1;

  /// «المبلغ نقداً», or null when nothing is to be paid (CU §11.6).
  String? get due => switch (amountDue(order)) {
    final due? => fromLeft(l10n.formatMoney(due, order.currency)),
    null => null,
  };

  /// The promised time, from the restaurant's acceptance until the door.
  String? get time => switch (order.promisedAt) {
    final at? when order.status.name != 'arrived' => l10n.formatTime(at),
    _ => null,
  };

  /// What stands large beside the fox, with the words over it: the estimate's
  /// range until the restaurant accepts, then the promised time (CU §8.4), and
  /// at the door what to have ready.
  (String?, String) get when {
    if (order.status.name == 'arrived') {
      return switch (due) {
        final due? => (l10n.customerPrepareCash, due),
        null => (null, l10n.customerNothingDue),
      };
    }
    if (time case final time?) return (l10n.customerArrivesAboutLabel, time);
    final (from, to) = (order.estimate.fromMin, order.estimate.toMin);
    return (
      l10n.customerArrivesWithinLabel,
      l10n
          .customerEstimate(from, to)
          .replaceFirst('$from–$to', fromLeft('$from–$to')),
    );
  }

  /// How many of the five steps of CU §11.1 it has reached.
  int get step => (stepOf(order.status.name)?.index ?? 0) + 1;

  /// All of it, for a screen reader.
  String get spoken {
    final (label, value) = when;
    return [
      whose,
      title,
      l10n.customerOrderStep(step, OrderStep.values.length),
      [?label, value].join(' '),
      if (order.status.name != 'arrived')
        if (due case final due?) '${l10n.customerCashDue} $due',
      l10n.customerTrackOrder,
    ].join(l10n.listSeparator);
  }
}

/// The running orders at the top of the home (CU §6.1): one card as wide as
/// the page, or several side by side, the newest first.
class OrderCards extends StatelessWidget {
  const OrderCards({super.key, required this.orders});

  final List<CustomerOrder> orders;

  static const _padding = EdgeInsets.fromLTRB(
    FoxSpace.lg,
    FoxSpace.xs,
    FoxSpace.lg,
    FoxSpace.md,
  );

  static double _width(BuildContext context, int orders) => orders > 1
      ? OrderCard.besideWidth
      : MediaQuery.sizeOf(context).width - _padding.horizontal;

  /// How high they stand, whatever the orders' states: nothing under them
  /// moves when one changes.
  static double heightOf(BuildContext context, int orders) =>
      _padding.vertical + OrderCard.heightOf(context, _width(context, orders));

  @override
  Widget build(BuildContext context) {
    final width = _width(context, orders.length);
    final height = OrderCard.heightOf(context, width);
    final cards = [
      for (final order in orders)
        SizedBox(
          key: ValueKey(order.id),
          width: width,
          height: height,
          child: OrderCard(order: order),
        ),
    ];
    if (cards.length == 1) {
      return Padding(padding: _padding, child: cards.single);
    }
    return SingleChildScrollView(
      key: const Key('order-cards'),
      scrollDirection: Axis.horizontal,
      physics: const RailPhysics(step: OrderCard.besideWidth + FoxSpace.md),
      padding: _padding,
      child: Row(spacing: FoxSpace.md, children: cards),
    );
  }
}

/// «المشهد»: a running order, alive. The fox does what its stage is, beside
/// when it arrives, over its state, its steps and what to pay. Its page grows
/// out of it.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order});

  final CustomerOrder order;

  /// A card's width beside others.
  static const besideWidth = 300.0;

  static const _gap = 10.0;
  static const _steps = 6.0;

  /// The states a running order may be in, for the room their words need.
  static const _statuses = [
    'placed',
    'accepted',
    'ready',
    'pickedUp',
    'arrived',
  ];

  /// With large text the amount stands under its words.
  static bool _large(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > 1.1;

  static double _band(BuildContext context) => shortPhone(context) ? 100 : 136;

  static double _titleHeight(BuildContext context, double width) {
    final l10n = AppLocalizations.of(context);
    return [
      for (final status in _statuses)
        textHeight(
          context,
          statusText(l10n, status),
          FoxType.name,
          width: width - 2 * FoxSpace.lg,
          lines: 2,
        ),
    ].reduce(math.max);
  }

  static double _lastHeight(BuildContext context) {
    double line(TextStyle style) => textHeight(context, '0', style);
    return math.max(
      FoxSize.touch,
      _large(context)
          ? line(FoxType.caption) + line(FoxType.strong) + FoxSpace.sm
          : line(FoxType.strong) + FoxSpace.sm,
    );
  }

  static double heightOf(BuildContext context, double width) =>
      2 * FoxStroke.thin +
      _band(context) +
      _gap +
      textHeight(context, '0', FoxType.caption) +
      _titleHeight(context, width - 2 * FoxStroke.thin) +
      _gap +
      _steps +
      _gap +
      FoxStroke.thin +
      _lastHeight(context) +
      FoxSpace.xs;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final words = OrderWords(AppLocalizations.of(context), order);
    return OpenFrom(
      radius: FoxRadius.lg,
      ground: colors.surface,
      builder: (context, open) => FoxPress(
        key: Key('order-card-${order.id}'),
        label: words.spoken,
        radius: FoxRadius.lg,
        onPressed: () => unawaited(open('/orders/${order.id}')),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(FoxRadius.lg),
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(FoxRadius.lg),
            border: Border.all(color: colors.line, width: FoxStroke.thin),
          ),
          padding: const EdgeInsets.all(FoxStroke.thin),
          child: LayoutBuilder(
            builder: (context, box) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: _band(context),
                  child: _Scene(words: words),
                ),
                const SizedBox(height: _gap),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: FoxSpace.lg,
                    ),
                    child: _State(
                      words: words,
                      titleHeight: _titleHeight(context, box.maxWidth),
                      large: _large(context),
                    ),
                  ),
                ),
                const SizedBox(height: FoxSpace.xs),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The fox before the sun, on his ground, and when the order arrives.
class _Scene extends StatelessWidget {
  const _Scene({required this.words});

  final OrderWords words;

  static const _ground = 16.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final night = theme.brightness == Brightness.dark;
    final short = shortPhone(context);
    // The drawings keep room around them, so he goes a little under the band.
    final (fox, foxEnd, foxUnder, sun, top) = short
        ? (100.0, 14.0, 4.0, 92.0, FoxSpace.md)
        : (136.0, 10.0, 5.0, 118.0, FoxSpace.xl + FoxSpace.xs);
    final stage = orderStageOf(words.order.status.name);
    final (label, value) = words.when;
    return ColoredBox(
      color: colors.tintPeach,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          PositionedDirectional(
            end: FoxSpace.xl,
            top: FoxSpace.md,
            width: sun,
            height: sun,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: night
                    ? colors.text2.withValues(alpha: 0.28)
                    : colors.tintButter,
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _ground,
            child: ColoredBox(color: colors.tintEmber),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: _Road.under,
            height: _Road.thick,
            // smooth: a line of four points.
            child: AnimatedOpacity(
              opacity: stage != OrderStage.riding ? 0 : (night ? 0.45 : 0.8),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : FoxMotion.swap,
              child: _Road(
                goes: stage == OrderStage.riding,
                color: night ? colors.text : colors.surface,
              ),
            ),
          ),
          PositionedDirectional(
            end: foxEnd,
            bottom: -foxUnder,
            width: fox,
            height: fox,
            // Some of his layers grow a little as they move.
            child: DrawnAt(
              part: Fox.partAt(fox * 1.12),
              child: OrderFox(stage),
            ),
          ),
          PositionedDirectional(
            start: FoxSpace.lg,
            end: foxEnd + fox + FoxSpace.sm,
            top: top,
            bottom: _ground,
            // A long amount, or large text, is smaller and not cut.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.topStart,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (label != null)
                    Text(
                      label,
                      style: FoxType.label.copyWith(color: colors.text),
                    ),
                  ChangingText(
                    value,
                    style: (label == null ? FoxType.heading : FoxType.title)
                        .copyWith(color: colors.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The road under his wheels: its dashes go by for as long as he rides.
class _Road extends StatefulWidget {
  const _Road({required this.goes, required this.color});

  final bool goes;
  final Color color;

  static const thick = 4.0;

  /// The ground left under it.
  static const under = 6.0;

  @override
  State<_Road> createState() => _RoadState();
}

class _RoadState extends State<_Road> {
  /// The time a dash takes to the next one's place.
  final _way = EndlessLoop(const Duration(milliseconds: 420));

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return InSight(
      builder: (context, inSight) {
        if (widget.goes && inSight && !still) {
          _way.run();
        } else {
          _way.stop();
        }
        return CustomPaint(
          painter: _Dashes(_way, widget.color),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}

class _Dashes extends CustomPainter {
  _Dashes(this.way, this.color) : super(repaint: way);

  final ValueListenable<double> way;
  final Color color;

  static const _dash = 18.0;
  static const _step = 40.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas.clipRect(Offset.zero & size);
    // He rides to the left, so the road goes by to the right.
    for (var x = (way.value - 1) * _step; x < size.width; x += _step) {
      canvas.drawRect(Rect.fromLTWH(x, 0, _dash, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.color != color;
}

/// The order's state, its steps, what to pay and the way to its page.
class _State extends StatelessWidget {
  const _State({
    required this.words,
    required this.titleHeight,
    required this.large,
  });

  final OrderWords words;
  final double titleHeight;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final l10n = words.l10n;
    final amount = FoxType.strong.copyWith(color: colors.text);
    // At the door it stands large in the scene.
    final due = words.order.status.name == 'arrived' ? null : words.due;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          words.whose,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: FoxType.caption.copyWith(color: colors.text2),
        ),
        SizedBox(
          height: titleHeight,
          child: ChangingText(
            words.title,
            lines: 2,
            style: FoxType.name.copyWith(color: colors.text),
          ),
        ),
        const SizedBox(height: OrderCard._gap),
        OrderSteps(reached: words.step),
        const SizedBox(height: OrderCard._gap),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: colors.divider, width: FoxStroke.thin),
              ),
            ),
            child: Row(
              spacing: FoxSpace.sm,
              children: [
                Expanded(
                  child: due == null
                      ? const SizedBox.shrink()
                      : large
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.customerCashDue,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: FoxType.caption.copyWith(
                                color: colors.text2,
                              ),
                            ),
                            Text(due, maxLines: 1, style: amount),
                          ],
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text.rich(
                            TextSpan(
                              text: '${l10n.customerCashDue} ',
                              style: FoxType.label.copyWith(
                                color: colors.text2,
                              ),
                              children: [TextSpan(text: due, style: amount)],
                            ),
                            maxLines: 1,
                          ),
                        ),
                ),
                Text(
                  l10n.customerTrackOrder,
                  style: FoxType.label.copyWith(
                    color: colors.text,
                    fontWeight: FoxType.bold,
                  ),
                ),
                FoxIcon(
                  FoxGlyph.chevronLeft,
                  size: FoxSize.iconSm,
                  color: colors.text,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The five steps of CU §11.1, filled from the start.
class OrderSteps extends StatelessWidget {
  const OrderSteps({super.key, required this.reached});

  final int reached;

  static const _between = 5.0;
  static const _filled = 1.0;
  static final _curve = SpringCurve(FoxMotion.sheet);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final still = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      height: OrderCard._steps,
      child: Row(
        spacing: _between,
        children: [
          for (var step = 1; step <= OrderStep.values.length; step++)
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(FoxRadius.full),
                child: ColoredBox(
                  color: colors.divider,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: step <= reached ? _filled : 0),
                    duration: still ? Duration.zero : _curve.time,
                    curve: _curve,
                    builder: (context, part, _) => FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: part.clamp(0, 1),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.action,
                          borderRadius: BorderRadius.circular(FoxRadius.full),
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
