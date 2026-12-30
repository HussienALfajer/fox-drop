import 'dart:async';
import 'dart:math' as math;

import 'package:core_api/core_api.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../browsing/browsing.dart' show estimateText;
import '../checkout/codes.dart';
import '../emergency_stop.dart';
import '../notifications/notifications_off_banner.dart';
import '../scenery/scenery.dart';
import 'cancel_order.dart';
import 'cancel_order_sheet.dart';
import 'captain_map.dart';
import 'door_ring.dart';
import 'late_apology_banner.dart';
import 'my_orders.dart';
import 'order_again_section.dart';
import 'order_help_sheet.dart';
import 'order_live.dart';
import 'order_sent.dart';
import 'rate_order_sheet.dart';
import 'report_section.dart';

/// The order screen (CU §11): the status title and subtitle of §11.2, the
/// five-step progress, the time, the captain card from assignment and the
/// summary, kept live over the order's channel, and «مساعدة» with
/// «إلغاء الطلب» while placed (CU §11.4–11.5), and the banners of the
/// emergency stop and the item-unavailable report and the late code (CU
/// §11.6), and the door
/// ping's full-screen ring (CU §11.7), and after it ends the ratings (CU
/// §12.1) and the problem report (CU §12.2), and the map from the pickup
/// (CU §11.3). The other banners come with their slices. Unstyled until the
/// design.
///
/// While the restaurant has not answered, its head is [OrderSentHead].
class OrderScreen extends ConsumerStatefulWidget {
  const OrderScreen({super.key, required this.orderId, this.sent});

  final String orderId;

  /// When it was sent a moment ago.
  final JustSent? sent;

  @override
  ConsumerState<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends ConsumerState<OrderScreen> {
  /// Kept: the router gives the page anew without it.
  JustSent? _sent;
  final _scroll = ScrollController();

  /// The page under its head: one of it, read or not.
  final _sky = GlobalKey();
  final _head = GlobalKey();

  /// Of the list once the head has gone: a customer who reads what is ordered
  /// stays there.
  ScrollController? _plain;

  /// Whether the sky is scrolled away.
  final _past = ValueNotifier(false);

  /// How far the customer has read under the head.
  double _read = 0;
  double _headHeight = 0;

  /// The captain's map: whether it is open over the page, and where the page
  /// was before.
  final _map = GlobalKey();
  bool _wide = false;
  double _beforeMap = 0;
  static const _mapHeight = 300.0;

  void _openMap(bool wide) {
    if (wide) _beforeMap = _plain!.offset;
    setState(() => _wide = wide);
    // Once the map has its new height.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final map = _map.currentContext;
      if (!mounted || map == null) return;
      wide
          ? unawaited(Scrollable.ensureVisible(map))
          : _plain!.jumpTo(_beforeMap);
    });
  }

  void _measure() {
    final bar = OrderSentHead.barOf(context);
    _past.value = _scroll.offset > OrderSentHead.skyOf(context) - bar;
    // Far down, the head is no longer there to be measured.
    _headHeight = _head.currentContext?.size?.height ?? _headHeight;
    _read = math.max(0, _scroll.offset + bar - _headHeight);
  }

  String get orderId => widget.orderId;

  @override
  void initState() {
    super.initState();
    _sent = widget.sent;
    _scroll.addListener(_measure);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _plain?.dispose();
    _past.dispose();
    super.dispose();
  }

  /// The page under its head [head], which is the sky: the way back stands over
  /// it, on a bar of its own once the sky is scrolled away.
  Widget _underSky(OrderSentHead head, List<Widget> children) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final bar = OrderSentHead.barOf(context);
    return AnnotatedRegion(
      key: _sky,
      value: sceneryBars(theme, under: colors.canvas),
      child: Scaffold(
        backgroundColor: colors.canvas,
        body: Stack(
          children: [
            RefreshIndicator(
              edgeOffset: bar,
              onRefresh: () => ref.read(orderFeedProvider(orderId)).refresh(),
              child: ListView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  KeyedSubtree(key: _head, child: head),
                  ...children,
                ],
              ),
            ),
            PositionedDirectional(
              top: 0,
              start: 0,
              end: 0,
              height: bar,
              child: ValueListenableBuilder(
                valueListenable: _past,
                builder: (context, past, back) => ColoredBox(
                  color: colors.canvas.withValues(alpha: past ? 1 : 0),
                  child: back,
                ),
                child: Align(
                  alignment: AlignmentDirectional.bottomStart,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: FoxSpace.lg,
                      vertical: FoxSpace.sm,
                    ),
                    child: FoxRoundButton(
                      key: const Key('page-back'),
                      glyph: FoxGlyph.chevronRight,
                      label: AppLocalizations.of(context).customerBack,
                      onPressed: () =>
                          context.canPop() ? context.pop() : context.go('/'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(orderProvider(orderId)).value;
    final order = state?.value;
    // One that is accepted meanwhile waits for its receipt to land.
    final head = switch ((order, _sent)) {
      (final order?, _) when order.status.name == 'placed' => OrderSentHead(
        restaurant: order.restaurant.nameAr,
        fromMin: order.estimate.fromMin,
        toMin: order.estimate.toMin,
      ),
      (final order, final sent?) when order == null || receiptFlies(context) =>
        OrderSentHead(
          restaurant: sent.restaurant,
          fromMin: sent.fromMin,
          toMin: sent.toMin,
        ),
      _ => null,
    };
    if (order == null && head != null) {
      return _underSky(head, [
        Padding(
          padding: const EdgeInsets.all(FoxSpace.lg),
          child: Center(
            child: state?.failed ?? false
                ? Column(
                    children: [
                      Text(
                        l10n.customerOrderUnread,
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.read(orderFeedProvider(orderId)).refresh(),
                        child: Text(l10n.customerRetry),
                      ),
                    ],
                  )
                : FoxLoader(label: l10n.customerOrderLoading),
          ),
        ),
      ]);
    }
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: state?.failed ?? false
              ? TextButton(
                  onPressed: () =>
                      ref.read(orderFeedProvider(orderId)).refresh(),
                  child: Text(l10n.customerTryAgain),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    final (title, subtitle) = titleTexts(l10n, order);
    final step = stepOf(order.status.name);
    final captain = order.captain;
    final ended = endedStatuses.contains(order.status.name);
    final followed = followedStatuses.contains(order.status.name);
    // The map goes with the order's end, also while it is open.
    if (!followed) _wide = false;
    // The list takes it from what is in it.
    final bottom = MediaQuery.paddingOf(context).bottom;
    String total() => [
      l10n.formatMoney(order.money.total, order.currency),
      for (final e in order.equivalents) l10n.formatMoney(e.amount, e.currency),
    ].join(' / ');

    Future<void> cancel() async {
      final outcome = await showCancelOrder(context, order.id);
      // CU §11.4: the restaurant accepted first.
      if (outcome == CancelOutcome.tooLate && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.customerCancelTooLate)));
      }
    }

    Future<void> help() async {
      final choice = await showOrderHelp(context, order);
      if (!context.mounted) return;
      switch (choice) {
        case HelpChoice.faq:
          await context.push('/faq');
        case HelpChoice.cancel:
          await cancel();
        case null:
          break;
      }
    }

    final helps = TextButton(
      key: const Key('order-help'),
      onPressed: help,
      child: Text(l10n.customerHelp),
    );
    final parts = <Widget>[
      // CU §11.9: a rejected or unanswered order.
      OrderAgainSection(order: order),
      // CU §11.9 (slice 2.22b): the compensation code given with the
      // cancellation, also in «أكوادي».
      if (order.cancellation?.compensation case final code?)
        ListTile(
          key: const Key('cancel-compensation'),
          title: Text(
            l10n.customerCompensationCode(
              personalCodeValueText(
                l10n,
                amount: code.amount,
                percentBp: code.percentBp,
                maxDiscount: code.maxDiscount,
              ),
              code.code,
            ),
          ),
          subtitle: Text(
            l10n.customerCodeExpires(l10n.formatDate(code.validTo)),
          ),
          trailing: TextButton(
            key: const Key('cancel-compensation-codes'),
            onPressed: () => context.push('/codes'),
            child: Text(l10n.customerMyCodesTitle),
          ),
        ),
      // CU §11.6 (slice 2.22c): the late code the order earned 45
      // minutes past its promised time, also in «أكوادي».
      if (order.lateCode case final code?)
        ListTile(
          key: const Key('late-code'),
          title: Text(
            l10n.customerLateCode(
              personalCodeValueText(
                l10n,
                amount: code.amount,
                percentBp: code.percentBp,
                maxDiscount: code.maxDiscount,
              ),
              code.code,
            ),
          ),
          subtitle: Text(
            l10n.customerCodeExpires(l10n.formatDate(code.validTo)),
          ),
          trailing: TextButton(
            key: const Key('late-code-codes'),
            onPressed: () => context.push('/codes'),
            child: Text(l10n.customerMyCodesTitle),
          ),
        ),
      // CU §11.2, AP §9.9.3: a free re-delivery of an earlier order.
      if (order.redeliveryOf case final of?)
        ListTile(
          key: const Key('redelivery-of'),
          title: Text(l10n.redeliveryOf(of.number)),
        ),
      // CU §11.6: the emergency stop's delay notice.
      if (!ended) EmergencyDelayNotice(orderId: orderId),
      // CU §11.6: the restaurant reported an item unavailable (RA
      // §8.12); gone once the report is resolved or withdrawn.
      if (!ended && order.itemReport != null)
        ListTile(
          key: const Key('item-report-banner'),
          title: Text(l10n.customerItemReportBanner),
        ),
      // CU §11.6: FOX DROP edited the order, with the new total.
      if (!ended && order.edited)
        ListTile(
          key: const Key('order-edited-banner'),
          title: Text(l10n.customerOrderEditedBanner(total())),
        ),
      // CU §11.6: the apology once the order is late.
      LateApologyBanner(order: order),
      // CU §4.4: notifications refused at the first order.
      if (!ended) const NotificationsOffBanner(),
      // The head of a sent order has its own.
      if (step != null && head == null)
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              for (final s in OrderStep.values)
                Chip(
                  key: Key('step-${s.name}'),
                  // Done, current, or still ahead (CU §11.1); a
                  // delivered order has every step done.
                  avatar: Icon(
                    s.index < step.index || step == OrderStep.delivered
                        ? Icons.check_circle
                        : s == step
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),
                  label: Text(stepText(l10n, s)),
                ),
            ],
          ),
        ),
      if (!ended && head == null)
        ListTile(
          title: Text(
            order.promisedAt == null
                ? l10n.customerArrivesWithin(
                    estimateText(
                      l10n,
                      order.estimate.fromMin,
                      order.estimate.toMin,
                    ),
                  )
                : l10n.customerArrivesAbout(l10n.formatTime(order.promisedAt!)),
          ),
        ),
      if (captain != null && !ended)
        ListTile(
          key: const Key('captain-card'),
          title: Text(captain.firstName),
          subtitle: Text(l10n.vehicleName(captain.vehicle.name)),
          // CU §11.3: the number comes on the tap (U12).
          trailing: captain.canCall
              ? TextButton(
                  key: const Key('order-call-captain'),
                  onPressed: () =>
                      unawaited(callCaptain(ref, context, order.id)),
                  child: Text(l10n.customerCallCaptain),
                )
              : null,
        ),
      // CU §11.3 (slice 2.29b): from the pickup until the order ends.
      if (followed)
        LayoutBuilder(
          builder: (context, _) => CaptainMap(
            key: _map,
            orderId: order.id,
            rides: captain?.vehicle.name == 'motorbike',
            height: _wide
                ? Scrollable.of(context).position.viewportDimension
                : _mapHeight,
            wide: _wide,
            onWide: _openMap,
            covered: EdgeInsets.only(bottom: _wide ? bottom : 0),
          ),
        ),
      // CU §11.7: at the door, the amount due large, with equivalents.
      if (order.status.name == 'arrived')
        ListTile(
          title: Text(
            total(),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
      ListTile(title: Text(order.restaurant.nameAr)),
      for (final line in order.lines)
        ListTile(
          title: Text('${line.quantity} × ${line.name}'),
          subtitle:
              line.options.isEmpty &&
                  line.note == null &&
                  !line.added &&
                  line.quantityBefore == null
              ? null
              : Text(
                  [
                    if (line.options.isNotEmpty)
                      line.options.map((o) => o.name).join('، '),
                    ?line.note,
                    // CU §11.6: the edit's marks.
                    if (line.added) l10n.customerLineAdded,
                    if (line.quantityBefore case final before?)
                      l10n.orderEditQuantity(line.name, before, line.quantity),
                  ].join('\n'),
                ),
          trailing: Text(l10n.formatMoney(line.lineTotal, order.currency)),
        ),
      // CU §11.6: the lines FOX DROP removed, struck through.
      for (final line in order.removedLines)
        ListTile(
          title: Text(
            '${line.quantity} × ${line.name}',
            style: const TextStyle(decoration: TextDecoration.lineThrough),
          ),
          subtitle: Text(l10n.customerLineRemoved),
        ),
      ListTile(
        key: const Key('order-address'),
        title: Text(order.address.street),
        subtitle: Text(order.address.landmark),
      ),
      // CU §12.3: the money lines.
      ListTile(
        key: const Key('order-items-value'),
        title: Text(l10n.customerItemsValue),
        trailing: Text(
          l10n.formatMoney(order.money.itemsValue, order.currency),
        ),
      ),
      ListTile(
        key: const Key('order-delivery-fee'),
        title: Text(l10n.customerDeliveryFee),
        trailing: Text(
          order.money.deliveryFree
              ? l10n.customerFree
              : l10n.formatMoney(order.money.deliveryFee, order.currency),
        ),
      ),
      // «الخصم» with the code (CU §10.3 item 7, §10.4).
      if (order.promoCode case final code?)
        ListTile(
          key: const Key('order-discount'),
          title: Text(l10n.customerDiscountWithCode(code)),
          trailing: Text(
            l10n.formatMoney(order.money.discount, order.currency),
          ),
        )
      else if (BigInt.parse(order.money.discount) != BigInt.zero)
        ListTile(
          key: const Key('order-discount'),
          title: Text(l10n.customerDiscount),
          trailing: Text(
            l10n.formatMoney(order.money.discount, order.currency),
          ),
        ),
      // CU §12.3: the rounding, when not 0.
      if (BigInt.parse(order.money.rounding) != BigInt.zero)
        ListTile(
          key: const Key('order-rounding'),
          title: Text(l10n.customerRounding),
          trailing: Text(
            l10n.formatMoney(order.money.rounding, order.currency),
          ),
        ),
      ListTile(title: Text(l10n.customerTotal), trailing: Text(total())),
      // CU §12.3: the pay-in currency and what the captain recorded
      // (Q23, CU §11.8).
      ListTile(
        key: const Key('order-pay-in'),
        title: Text(l10n.customerPayIn),
        trailing: Text(
          order.payIn == null
              ? l10n.customerPayInUnset
              : l10n.currencySymbol(order.payIn!),
        ),
      ),
      if (order.delivery case final delivery?) ...[
        if (delivery.received.isNotEmpty)
          ListTile(
            key: const Key('order-received'),
            title: Text(
              l10n.customerCaptainReceived(
                delivery.received
                    .map((m) => l10n.formatMoney(m.amount, m.currency))
                    .join(' + '),
              ),
            ),
          ),
        if (delivery.change.isNotEmpty)
          ListTile(
            key: const Key('order-change'),
            title: Text(
              l10n.customerChangeGiven(
                delivery.change
                    .map((m) => l10n.formatMoney(m.amount, m.currency))
                    .join(' + '),
              ),
            ),
          ),
      ],
      // CU §12.3: the captain's first name once the order ended.
      if (captain != null && ended)
        ListTile(
          key: const Key('order-captain'),
          title: Text(l10n.customerCaptainFirstName(captain.firstName)),
        ),
      // CU §12.3: the short timeline.
      if (order.timeline.isNotEmpty) ...[
        ListTile(title: Text(l10n.customerTimelineTitle)),
        for (final step in order.timeline)
          ListTile(
            key: Key('timeline-${step.step.name}'),
            dense: true,
            title: Text(timelineStepText(l10n, step.step.name)),
            trailing: Text(
              '${l10n.formatDate(step.at)} ${l10n.formatTime(step.at)}',
            ),
          ),
      ],
      // CU §12.3 «اطلب مرة أخرى».
      OrderAgainButton(order: order),
      // CU §12.1: the ratings sent, «قيّم طلبك» and the sheet once.
      RatingSection(order: order),
      // CU §12.2, §12.3: the report, its window or «تواصل مع الدعم»,
      // and the links to the order's re-deliveries.
      ReportSection(order: order),
      // CU §11.1: «إلغاء الطلب», while placed only (§11.4).
      if (cancelHelpAt(
            order.status.name,
            redelivery: order.redeliveryOf != null,
          ) ==
          CancelHelp.cancel)
        TextButton(
          key: const Key('order-cancel'),
          onPressed: cancel,
          child: Text(l10n.customerCancelOrder),
        ),
    ];
    // CU §11.7: the door ping rings full screen over the order.
    return DoorRingGate(
      order: order,
      child: head != null
          ? _underSky(head, [
              ListTile(
                title: Text(l10n.customerOrderNumber(order.number)),
                trailing: helps,
              ),
              ...parts,
            ])
          : Scaffold(
              appBar: AppBar(
                title: Text(l10n.customerOrderNumber(order.number)),
                actions: [if (!ended) helps],
              ),
              body: RefreshIndicator(
                onRefresh: () => ref.read(orderFeedProvider(orderId)).refresh(),
                child: ListView(
                  controller: _plain ??= ScrollController(
                    initialScrollOffset: _read,
                  ),
                  physics: _wide ? const NeverScrollableScrollPhysics() : null,
                  children: [
                    ListTile(
                      key: const Key('order-status'),
                      title: Text(title),
                      subtitle: subtitle == null ? null : Text(subtitle),
                    ),
                    ...parts,
                  ],
                ),
              ),
            ),
    );
  }
}

/// A personal code's value as its push says it (CU §14 #16): «25 ₺», «20%
/// بحد أقصى 50 ₺», or the late code's «15%» without a maximum (CU §11.6).
String personalCodeValueText(
  AppLocalizations l10n, {
  required CustomerActiveOrdersDtoOutputOrdersInnerLateCodeAmount? amount,
  required int? percentBp,
  required CustomerActiveOrdersDtoOutputOrdersInnerLateCodeMaxDiscount?
  maxDiscount,
}) {
  if (amount != null) return l10n.formatMoney(amount.amount, amount.currency);
  final percent = percentText(percentBp ?? 0);
  if (maxDiscount == null) return l10n.customerPersonalPercent(percent);
  return l10n.customerCompensationPercent(
    percent,
    l10n.formatMoney(maxDiscount.amount, maxDiscount.currency),
  );
}

/// CU §11.2 and §11.9 as strings.
(String, String?) titleTexts(AppLocalizations l10n, CustomerOrder order) {
  return switch (titleOf(order)) {
    AwaitingRestaurant(:final restaurant) => (
      l10n.customerStatusPlaced,
      l10n.customerOrderSent(restaurant),
    ),
    Preparing(:final promisedAt, :final captain, :final captainThere) => (
      l10n.customerStatusAccepted,
      captain != null
          ? (captainThere
                ? l10n.customerCaptainAtRestaurant(captain)
                : l10n.customerCaptainToRestaurant(captain))
          : promisedAt == null
          ? null
          : l10n.customerArrivesAbout(l10n.formatTime(promisedAt)),
    ),
    ReadyForCaptain(:final captainThere) => (
      l10n.customerStatusReady,
      captainThere
          ? l10n.customerCaptainCollecting
          : l10n.customerAwaitingCaptain,
    ),
    OnTheWay(:final captain, :final dueNow) => (
      l10n.customerStatusPickedUp,
      dueNow == null
          ? l10n.customerCaptainPickedUp(captain)
          : l10n.customerAmountDueNow(l10n.formatMoney(dueNow, order.currency)),
    ),
    AtDoor(:final dueNow) => (
      l10n.customerStatusArrived,
      dueNow == null
          ? l10n.customerPrepareAmount(
              l10n.formatMoney(order.money.total, order.currency),
            )
          : l10n.customerAmountDueNow(l10n.formatMoney(dueNow, order.currency)),
    ),
    Delivered(:final paidNothing) => (
      l10n.customerStatusDelivered,
      paidNothing ? l10n.customerPaidNothing : l10n.customerEnjoy,
    ),
    NoRestaurantResponse() => (l10n.customerNoRestaurantResponse, null),
    Rejected(:final text) => (l10n.customerRejected, text),
    CancelledByYou() => (l10n.customerCancelledByYou, null),
    Cancelled(:final text) => (l10n.customerCancelled, text),
    Failed(:final text) => (l10n.customerDeliveryFailed, text),
  };
}

String stepText(AppLocalizations l10n, OrderStep step) => switch (step) {
  OrderStep.confirm => l10n.customerStepConfirm,
  OrderStep.preparing => l10n.customerStepPreparing,
  OrderStep.onTheWay => l10n.customerStepOnTheWay,
  OrderStep.atDoor => l10n.customerStepAtDoor,
  OrderStep.delivered => l10n.customerStepDelivered,
};

/// A status as the active-order bar names it (CU §6, Appendix B).
String statusText(AppLocalizations l10n, String status) => switch (status) {
  'placed' => l10n.customerStatusPlaced,
  'accepted' => l10n.customerStatusAccepted,
  'ready' => l10n.customerStatusReady,
  'pickedUp' || 'picked_up' => l10n.customerStatusPickedUp,
  'arrived' => l10n.customerStatusArrived,
  _ => l10n.customerStatusDelivered,
};
