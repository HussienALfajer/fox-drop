import 'dart:async';

import 'package:core_api/core_api.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_platform/core_platform.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../account/overdue.dart';
import '../content.dart';
import '../api.dart';
import '../auth.dart';
import '../device.dart';
import '../platform.dart';
import '../status/status.dart';
import '../status/status_sheet.dart';
import '../status/texts.dart' show statusNoticeText;
import '../terms.dart';
import 'alerts.dart';
import 'board.dart';
import 'commands.dart';
import 'prompts.dart';
import 'texts.dart';
import '../receiving/receiving.dart';

/// The server time, once a second, for every countdown on the board.
final tickProvider = StreamProvider.autoDispose<DateTime>((ref) {
  final clock = ref.watch(serverClockProvider);
  return Stream.periodic(const Duration(seconds: 1), (_) => clock.now());
});

/// Keeps the screen on while the board shows, so the ring is heard (owner
/// decision 2026-11-07: the app rings while it is open). Tests replace it.
final keepScreenOnProvider = Provider<void Function(bool on)>(
  (ref) =>
      (on) => unawaited(WakelockPlus.toggle(enable: on)),
);

/// The orders screen (RA §8.2): four columns on a tablet, four tabs on a
/// phone, the stacked prompts of what rings on top, and the offline bar.
/// Unstyled until the design (the design stop).
class BoardScreen extends ConsumerStatefulWidget {
  const BoardScreen({super.key});

  @override
  ConsumerState<BoardScreen> createState() => _BoardScreenState();
}

class _BoardScreenState extends ConsumerState<BoardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: BoardColumn.values.length,
    vsync: this,
  );
  late final void Function(bool) _keepScreenOn = ref.read(keepScreenOnProvider);

  @override
  void initState() {
    super.initState();
    _keepScreenOn(true);
  }

  // The ring is the app's, not this screen's: it rings whatever screen
  // shows, and with none (RA §4.3; `boardAlertsProvider` in `MerchantApp`).
  @override
  void dispose() {
    _keepScreenOn(false);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.watch(boardAlertsProvider);
    // Read before a rejection needs its labels (RA §8.6, §16 #6).
    ref.watch(rejectionReasonsProvider);
    ref.listen(boardNoticesProvider, (previous, notices) {
      final messenger = ScaffoldMessenger.of(context);
      for (final notice in notices) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              noticeText(
                l10n,
                notice,
                ref.read(rejectionReasonsProvider).value,
              ),
            ),
          ),
        );
      }
    });
    // RA §16 #3, #24, #25: the status chimes' notices.
    ref.listen(statusNoticesProvider, (previous, notice) {
      if (notice == null) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(statusNoticeText(l10n, notice))));
    });
    final state = ref.watch(boardProvider).value;
    final board = state?.value;
    final now =
        ref.watch(tickProvider).value ?? ref.read(serverClockProvider).now();
    // RA §8.2: a ringing new order switches to «جديدة».
    ref.listen(boardProvider, (previous, next) {
      final before = previous?.value?.value;
      final after = next.value?.value;
      if (after == null) return;
      final had = {
        for (final o in before?.orders ?? const <BoardOrder>[]) o.id,
      };
      final newOrder = after.orders.any(
        (o) => o.status == OrderStatus.placed && !had.contains(o.id),
      );
      if (newOrder) _tabs.animateTo(BoardColumn.incoming.index);
    });

    String header(BoardColumn column) {
      final orders = board == null
          ? const <BoardOrder>[]
          : columnOrders(board, column);
      final late = orders.where((o) => isLate(o, now)).length;
      final title = columnTitle(l10n, column);
      return late == 0
          ? l10n.merchantColumnCount(title, orders.length)
          : l10n.merchantColumnLate(title, orders.length, late);
    }

    Widget column(BoardColumn column) {
      if (board == null) {
        return const Center(child: CircularProgressIndicator());
      }
      final orders = columnOrders(board, column);
      return RefreshIndicator(
        onRefresh: () async => ref.read(boardFeedProvider)?.refresh(),
        child: orders.isEmpty
            ? ListView(
                children: [ListTile(title: Text(l10n.merchantBoardEmpty))],
              )
            : ListView(
                children: [
                  for (final order in orders)
                    OrderCard(order: order, board: board, now: now),
                ],
              ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // RA §4.1: four columns from 1024 dp, tabs below.
        final wide = constraints.maxWidth >= 1024;
        final body = wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final c in BoardColumn.values)
                    Expanded(
                      child: Column(
                        children: [
                          ListTile(title: Text(header(c))),
                          Expanded(child: column(c)),
                        ],
                      ),
                    ),
                ],
              )
            : TabBarView(
                controller: _tabs,
                children: [for (final c in BoardColumn.values) column(c)],
              );
        return Scaffold(
          // RA §6.1 #3, §9: «القائمة», until the navigation of RA §6.2 (the
          // top bar's actions already fill a phone's width).
          // RA §8.18: «السجل», everyone, beside it (an owner's top bar has
          // no room left).
          floatingActionButton: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // RA §11: «التقارير», owners only (the top bar has no room).
              if (ref.watch(
                merchantSessionProvider.select(
                  (s) =>
                      s.value?.role == MerchantSessionDtoOutputRoleEnum.owner,
                ),
              ))
                FloatingActionButton.small(
                  key: const Key('open-reports'),
                  heroTag: 'open-reports',
                  tooltip: l10n.merchantReports,
                  onPressed: () => context.push('/reports'),
                  child: const Icon(Icons.bar_chart),
                ),
              // RA §6.1, §14.3: a cashier's settings are «هذا الجهاز» (an
              // owner's are under «الإعدادات»); the top bar has no room.
              if (!ref.watch(
                merchantSessionProvider.select(
                  (s) =>
                      s.value?.role == MerchantSessionDtoOutputRoleEnum.owner,
                ),
              ))
                FloatingActionButton.small(
                  key: const Key('open-this-device'),
                  heroTag: 'open-this-device',
                  tooltip: l10n.merchantThisDevice,
                  onPressed: () => context.push('/device'),
                  child: const Icon(Icons.phonelink_ring),
                ),
              FloatingActionButton.small(
                key: const Key('open-history'),
                heroTag: 'open-history',
                tooltip: l10n.merchantHistory,
                onPressed: () => context.push('/history'),
                child: const Icon(Icons.history),
              ),
              FloatingActionButton.small(
                key: const Key('open-menu'),
                heroTag: 'open-menu',
                tooltip: l10n.merchantMenu,
                onPressed: () => context.push('/menu'),
                child: const Icon(Icons.restaurant_menu),
              ),
            ],
          ),
          appBar: AppBar(
            title: Text(l10n.merchantAppName),
            actions: [
              // RA §6.2: the status pill opens the status sheet.
              const StatusPillButton(),
              // RA §6.1 #4, until the navigation of RA §6.2 (the design).
              IconButton(
                key: const Key('open-status-and-hours'),
                tooltip: l10n.merchantStatusAndHours,
                onPressed: () => context.push('/status-and-hours'),
                icon: const Icon(Icons.schedule),
              ),
              // RA §15: «الدعم», until the navigation of RA §6.2.
              IconButton(
                key: const Key('open-support'),
                tooltip: l10n.merchantSupport,
                onPressed: () => context.push('/support'),
                icon: const Icon(Icons.support_agent),
              ),
              // RA §12.2, §14.3, owners only, until the navigation of RA §6.2.
              if (ref.watch(
                merchantSessionProvider.select(
                  (s) =>
                      s.value?.role == MerchantSessionDtoOutputRoleEnum.owner,
                ),
              )) ...[
                // RA §12.2, R10: «الحساب», owners only.
                IconButton(
                  key: const Key('open-account'),
                  tooltip: l10n.merchantAccount,
                  onPressed: () => context.push('/account'),
                  icon: const Icon(Icons.account_balance_wallet),
                ),
                // RA §13, §6.1 row 7: «التقييمات», owners only.
                IconButton(
                  key: const Key('open-ratings'),
                  tooltip: l10n.merchantRatings,
                  onPressed: () => context.push('/ratings'),
                  icon: const Icon(Icons.star_outline),
                ),
                IconButton(
                  key: const Key('open-settings'),
                  tooltip: l10n.merchantSettings,
                  onPressed: () => context.push('/settings'),
                  icon: const Icon(Icons.settings),
                ),
              ],
              IconButton(
                tooltip: l10n.signOut,
                onPressed: () =>
                    ref.read(merchantAuth.session.notifier).signOut(),
                icon: const Icon(Icons.logout),
              ),
            ],
            bottom: wide
                ? null
                : TabBar(
                    controller: _tabs,
                    isScrollable: true,
                    tabs: [
                      for (final c in BoardColumn.values)
                        Tab(key: Key('tab-${c.name}'), text: header(c)),
                    ],
                  ),
          ),
          body: BoardAlertsLayer(
            child: Column(
              children: [
                // RA §4.10, S13: an owner's pending version; orders keep
                // arriving meanwhile.
                if (ref.watch(termsPendingProvider))
                  ListTile(
                    key: const Key('terms-pending'),
                    title: Text(l10n.merchantTermsPendingBanner),
                    trailing: TextButton(
                      onPressed: () => context.push('/terms'),
                      child: Text(l10n.termsTitle),
                    ),
                  ),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// What every board screen shows over its content (RA §4.4, §4.7, §8.17): the
/// offline bar, the emergency stop's banner, and the stacked prompts of what rings, so opening the detail
/// never hides a ringing order. Back does not leave the app while something
/// rings: on Android that would end the screen with the ring still on.
class BoardAlertsLayer extends ConsumerWidget {
  const BoardAlertsLayer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(boardProvider).value;
    final board = state?.value;
    final now =
        ref.watch(tickProvider).value ?? ref.read(serverClockProvider).now();
    final rings = board == null ? const <Ringing>[] : ringing(board);
    return PopScope(
      canPop: rings.isEmpty,
      child: Column(
        children: [
          // The offline bar (RA §4.7) is over every screen (`OfflineFrame`).
          // RA §6.3 item 2, after no connection.
          if (ref.watch(emergencyStopProvider) case final stop?)
            EmergencyStopBanner(check: stop),
          // RA §6.3 items 3 and 6.
          const StatusBanners(),
          // RA §6.3 item 7, owners only.
          const OverdueBanner(),
          // RA §4.5: a check that fails now on this device.
          if (ref.watch(deviceCheckBannerProvider))
            MaterialBanner(
              key: const Key('device-check-banner'),
              content: Text(l10n.merchantDeviceCheckBanner),
              actions: [
                TextButton(
                  onPressed: () => context.push('/device/check'),
                  child: Text(l10n.merchantDeviceCheck),
                ),
              ],
            ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: child),
                if (board != null && rings.isNotEmpty)
                  Positioned.fill(
                    child: RingingPrompt(items: rings, board: board, now: now),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact card (RA §8.2): number and time since placing, the item count
/// and first items, the captain line, the column's timer and its one main
/// button.
class OrderCard extends ConsumerWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.board,
    required this.now,
  });

  final BoardOrder order;
  final Board board;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final late = isLate(order, now);
    final line = captainLine(order);
    final timer = columnTimer(l10n, order, now);
    final count = order.lines.fold<int>(0, (n, line) => n + line.quantity);
    return Card(
      key: Key('card-${order.id}'),
      // RA §8.2: late cards turn red.
      color: late ? Theme.of(context).colorScheme.errorContainer : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            onTap: () => context.push('/orders/${order.id}'),
            title: Text(
              '#${order.number} · '
              '${l10n.merchantSincePlaced(now.difference(order.placedAt).inMinutes)}',
            ),
            subtitle: Text(
              [
                l10n.merchantItemCount(count),
                order.lines
                    .take(2)
                    .map((l) => '${l.quantity} × ${l.name}')
                    .join('، '),
                // RA §8.16: «طلب تجريبي».
                if (order.testOrder) l10n.merchantBadgeTestOrder,
                // AP §9.9.3 (owner decision 2026-11-17): the badge.
                if (order.redeliveryOf case final of?)
                  l10n.redeliveryOf(of.number),
                // RA §8.15: «قبلته العمليات».
                if (order.acceptance?.byOperations ?? false)
                  l10n.merchantBadgeByOperations,
                // RA §8.12: the open item-unavailable report.
                if (order.itemReport != null) ...[
                  l10n.merchantItemReportBadge,
                  l10n.merchantItemReportOperationsCalling,
                ],
                // RA §8.13: an edit not yet acknowledged.
                if (order.edits.isNotEmpty)
                  l10n.merchantOrderEdited(order.number),
                if (line != null) captainLineText(l10n, line, now),
                ?timer,
              ].join('\n'),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.all(8),
            child: MainAction(order: order, board: board),
          ),
        ],
      ),
    );
  }
}

/// The card's one main button (RA §8.2): «قبول — {د} د», «الطلب جاهز» or
/// «تأكيد الاستلام», with «جارٍ الإرسال…» while its command waits.
class MainAction extends ConsumerWidget {
  const MainAction({super.key, required this.order, required this.board});

  final BoardOrder order;
  final Board board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sending = ref.watch(boardCommandsProvider).contains(order.id);
    final commands = ref.read(boardCommandsProvider.notifier);
    final request = openRequest(order);
    final (String label, Future<CommandNotice?> Function())? action =
        request != null
        ? (
            l10n.merchantConfirmPickup,
            () => commands.confirmPickup(order.id, request.id),
          )
        : switch (order.status) {
            OrderStatus.placed => (
              l10n.merchantAccept(
                clampPrep(board.prepTime, board.prepTime.defaultMin),
              ),
              () => commands.accept(
                order.id,
                clampPrep(board.prepTime, board.prepTime.defaultMin),
              ),
            ),
            OrderStatus.accepted => (
              l10n.merchantReady,
              () => commands.ready(order.id),
            ),
            _ => null,
          };
    if (action == null) return const SizedBox.shrink();
    return FilledButton(
      key: Key('action-${order.id}'),
      onPressed: sending
          ? null
          : () async {
              final notice = await action.$2();
              if (notice != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(commandText(l10n, notice))),
                );
              }
            },
      child: Text(sending ? l10n.merchantSending : action.$1),
    );
  }
}
