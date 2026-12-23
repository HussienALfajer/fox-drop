import 'package:core_l10n/core_l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../account/account.dart';
import '../api.dart';
import '../auth.dart';
import '../content.dart';
import '../windows/registration.dart' show onWindows;
import 'board.dart';
import 'board_screen.dart';
import 'commands.dart';
import 'dispute_sheet.dart';
import 'item_report_sheet.dart';
import 'prompts.dart';
import 'texts.dart';
import '../support/order_problem_sheet.dart';

/// The order detail (RA §8.4) from the board's state: header, customer,
/// items, the money line everyone sees, the captain, the pickup and the
/// actions, and the owners' money lines (slice 2.19d). The badges and the
/// timeline come with their server fields. Unstyled until the design.
class OrderScreen extends ConsumerWidget {
  const OrderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final board = ref.watch(boardProvider).value?.value;
    final now =
        ref.watch(tickProvider).value ?? ref.read(serverClockProvider).now();
    final order = board?.orders.where((o) => o.id == orderId).firstOrNull;
    if (board == null || order == null) {
      // The order left the board: delivered, ended, or not this restaurant's.
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.merchantBoardEmpty)),
      );
    }
    final column = columnOf(order);
    final line = captainLine(order);
    final timer = columnTimer(l10n, order, now);
    final captain = order.captain;
    final pickup = order.pickup;
    final disputeOpen =
        pickup.pickedUpAt != null &&
        pickup.disputeUntil != null &&
        now.isBefore(pickup.disputeUntil!);
    final sending = ref.watch(boardCommandsProvider).contains(order.id);
    // Read before a report needs its notes (RA §8.12).
    ref.watch(itemReportNotesProvider);
    Future<void> show(CommandNotice? notice) async {
      if (notice != null && context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(commandText(l10n, notice))));
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text('#${order.number}')),
      body: BoardAlertsLayer(
        child: ListView(
          children: [
            ListTile(
              title: Text(
                [
                  l10n.formatTime(order.placedAt),
                  if (column != null) columnTitle(l10n, column),
                ].join(' · '),
              ),
              subtitle: timer == null ? null : Text(timer),
            ),
            // RA §8.16: «طلب تجريبي».
            if (order.testOrder)
              ListTile(
                key: const Key('test-order'),
                title: Text(l10n.merchantBadgeTestOrder),
              ),
            // AP §9.9.3 (owner decision 2026-11-17): the badge.
            if (order.redeliveryOf case final of?)
              ListTile(
                key: const Key('redelivery-of'),
                title: Text(l10n.redeliveryOf(of.number)),
              ),
            // RA §8.15: «قبلته العمليات».
            if (order.acceptance?.byOperations ?? false)
              ListTile(title: Text(l10n.merchantBadgeByOperations)),
            // RA §8.12: the open item-unavailable report and its items.
            if (order.itemReport case final report?)
              ListTile(
                key: const Key('item-report'),
                title: Text(l10n.merchantItemReportBadge),
                subtitle: Text(
                  [
                    l10n.merchantItemReportOperationsCalling,
                    report.items.map((i) => i.name).join('، '),
                    ?report.note?.label,
                  ].join('\n'),
                ),
              ),
            // RA §8.13: an edit that added nothing stays on the order until
            // «اطلعت على التعديل»; one that added items rings with the same
            // prompt.
            if (order.edits.isNotEmpty) EditPrompt(order: order),
            ListTile(
              title: Text(
                l10n.merchantCustomer(
                  order.customer.firstName ?? '',
                  order.customer.neighbourhood,
                ),
              ),
              subtitle: order.note == null
                  ? null
                  : Text(l10n.merchantCustomerNote(order.note!)),
            ),
            for (final item in order.lines)
              ListTile(
                title: Text('${item.quantity} × ${item.name}'),
                subtitle: item.options.isEmpty && item.note == null
                    ? null
                    : Text(
                        [
                          if (item.options.isNotEmpty)
                            item.options.map((o) => o.name).join('، '),
                          ?item.note,
                        ].join('\n'),
                      ),
                trailing: Text(
                  l10n.formatMoney(item.lineTotal, order.currency),
                ),
              ),
            ListTile(
              title: Text(
                l10n.merchantItemsValue(
                  l10n.formatMoney(order.itemsValue, order.currency),
                ),
              ),
            ),
            // RA §8.4, R10: the owners' lines (the server gives them to
            // owners only).
            if (order.owner case final owner?)
              if (owner.testOrder)
                ListTile(
                  key: const Key('owner-test-order'),
                  title: Text(l10n.merchantOrderTestNoCommission),
                )
              else ...[
                ListTile(
                  key: const Key('owner-commission'),
                  title: Text(
                    l10n.merchantOrderCommission(
                      percentOf(owner.commissionBp ?? 0),
                      l10n.formatMoney(owner.commission ?? '0', order.currency),
                    ),
                  ),
                ),
                ListTile(
                  key: const Key('owner-net'),
                  title: Text(
                    l10n.merchantOrderNet(
                      l10n.formatMoney(
                        owner.merchantNet ?? '0',
                        order.currency,
                      ),
                    ),
                  ),
                ),
              ],
            if (line != null)
              ListTile(
                title: Text(captainLineText(l10n, line, now)),
                subtitle: captain == null
                    ? null
                    : Text(l10n.vehicleName(captain.vehicle.name)),
              ),
            // RA §8.9, RA-10: the number is revealed by the server per tap.
            if (canCallCaptain(order))
              OutlinedButton(
                key: const Key('order-call-captain'),
                onPressed: () async {
                  final launch = ref.read(merchantAuth.launch);
                  final result = await revealCaptainPhone(
                    ref.read(coreApiProvider),
                    order.id,
                  );
                  final phone = result.phone;
                  if (phone == null) return show(result.notice);
                  if (onWindows) {
                    if (!context.mounted) return;
                    await showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        content: Text(l10n.merchantCaptainNumber(phone)),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(l10n.merchantClose),
                          ),
                        ],
                      ),
                    );
                    return;
                  }
                  await launch(Uri(scheme: 'tel', path: phone));
                },
                child: Text(l10n.merchantCallCaptain),
              ),
            if (pickup.pickedUpAt != null)
              ListTile(
                title: Text(l10n.merchantPickedUp),
                subtitle: pickup.readyNotPressed
                    ? Text(l10n.merchantReadyNotPressed)
                    : null,
              ),
            Padding(
              padding: const EdgeInsetsDirectional.all(16),
              child: MainAction(order: order, board: board),
            ),
            if (order.status == OrderStatus.accepted) ...[
              ListTile(
                title: Text(l10n.merchantWhyReady),
                subtitle: Text(l10n.merchantWhyReadyText),
              ),
              // RA §8.7, R7: no extension; the link calls operations.
              TextButton(
                onPressed: () async {
                  final String? phone;
                  try {
                    phone = (await ref.read(merchantAuth.contact.future)).phone;
                  } on Object {
                    return show(const CommandFailed());
                  }
                  if (phone == null) return;
                  await ref.read(merchantAuth.launch)(
                    Uri(scheme: 'tel', path: phone),
                  );
                },
                child: Text(l10n.merchantNeedMoreTime),
              ),
            ],
            // RA §8.12: «صنف غير متوفر — اتصلوا بالزبون», hidden while a
            // pickup request is open (RA §8.10).
            if (canReportItems(order))
              OutlinedButton(
                key: const Key('report-items'),
                onPressed: sending
                    ? null
                    : () async {
                        // A failed read of Content is read again for the
                        // next report; meanwhile the built-in notes.
                        final notes = ref.read(itemReportNotesProvider);
                        if (notes.hasError) {
                          ref.invalidate(merchantContentProvider);
                        }
                        final report = await showItemReportSheet(
                          context,
                          order,
                          notes.value,
                        );
                        if (report == null) return;
                        final notice = await ref
                            .read(boardCommandsProvider.notifier)
                            .reportItems(order.id, report);
                        // RA Appendix C: a note removed from Content.
                        if (notice is ItemReportRefused) {
                          ref.invalidate(merchantContentProvider);
                        }
                        await show(notice);
                      },
                child: Text(l10n.merchantItemReportButton),
              ),
            // RA §8.12: «تراجع — الصنف متوفر» before operations act.
            if (canWithdrawItemReport(order))
              OutlinedButton(
                key: const Key('withdraw-item-report'),
                onPressed: sending
                    ? null
                    : () async => show(
                        await ref
                            .read(boardCommandsProvider.notifier)
                            .withdrawItemReport(order.id),
                      ),
                child: Text(l10n.merchantItemReportWithdraw),
              ),
            // RA §8.19: «مشكلة في الطلب» on every order.
            OutlinedButton(
              key: const Key('order-problem'),
              onPressed: () => showOrderProblem(
                context,
                orderId: order.id,
                orderNumber: order.number,
              ),
              child: Text(l10n.merchantOrderProblem),
            ),
            // RA §8.10 item 8: «المبلغ غير صحيح» after the pickup, within the
            // dispute window.
            if (disputeOpen && pickup.request != null)
              OutlinedButton(
                key: const Key('dispute-after-pickup'),
                onPressed: sending
                    ? null
                    : () async {
                        final received = await showDisputeSheet(
                          context,
                          requestLines(pickup.request!),
                        );
                        if (received == null) return;
                        await show(
                          await ref
                              .read(boardCommandsProvider.notifier)
                              .disputePickup(order.id, null, received),
                        );
                      },
                child: Text(l10n.merchantAmountIncorrect),
              ),
          ],
        ),
      ),
    );
  }
}
