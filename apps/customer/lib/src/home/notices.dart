import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../account/account_state.dart';
import '../account/office_sheet.dart';
import '../api.dart';
import '../auth.dart';
import '../browsing/browsing.dart';
import '../browsing/refresh.dart';
import '../emergency_stop.dart';
import '../fox/fox_scene.dart';
import '../platform.dart';
import 'parts.dart';
import '../terms.dart';

/// What the home has to say (CU §6.2), the strongest first.
sealed class HomeNotice {
  const HomeNotice();

  /// The fox over it; null leaves the fox of the hour.
  FoxScene? get scene => null;
}

/// The city's emergency stop, in the words of the operations (CU §4.7).
class StopNotice extends HomeNotice {
  const StopNotice(this.message);

  final String message;

  @override
  FoxScene get scene => FoxScene.emergencyStop;
}

/// The account cannot order (CU §5.5): a block, the city's cash block or the
/// review stop.
sealed class AccountNotice extends HomeNotice {
  const AccountNotice();

  @override
  FoxScene get scene => FoxScene.codeAttemptsSpent;
}

class BlockNotice extends AccountNotice {
  const BlockNotice(this.until, this.reason);

  final DateTime? until;
  final String reason;
}

class DuesNotice extends AccountNotice {
  const DuesNotice(this.amount, this.currency, this.office);

  final String amount;
  final String currency;
  final Office? office;
}

class ReviewNotice extends AccountNotice {
  const ReviewNotice();
}

/// Outside the platform's hours.
class HoursNotice extends HomeNotice {
  const HoursNotice(this.opensAt);

  final DateTime? opensAt;

  @override
  FoxScene get scene => FoxScene.asleep;
}

/// A version of the terms waits.
class TermsNotice extends HomeNotice {
  const TermsNotice();
}

/// The restaurants are the ones kept on the phone (CU §4.5).
class OfflineNotice extends HomeNotice {
  const OfflineNotice();

  @override
  FoxScene get scene => FoxScene.offline;
}

/// The one message of the home (CU §6.2; owner, 2026-12-27): the strongest that
/// holds. The next one shows when it ends.
final homeNoticeProvider = Provider.autoDispose<HomeNotice?>((ref) {
  final stop = ref.watch(stopMessageProvider);
  final account = ref.watch(accountStateProvider).value;
  final hours = ref.watch(platformHoursProvider);
  final terms = ref.watch(termsPendingProvider);
  final offline = ref.watch(
    homeHereProvider.select((home) => home.value?.offline ?? false),
  );
  if (stop != null) return StopNotice(stop);
  if (account?.block case final block?) {
    return BlockNotice(block.until, block.reason);
  }
  if (account?.dues case final dues?) {
    return DuesNotice(dues.amount, dues.currency, account!.office);
  }
  if (account?.reviewStop ?? false) return const ReviewNotice();
  if (!hours.open) return HoursNotice(hours.opensAt);
  if (terms) return const TermsNotice();
  return offline ? const OfflineNotice() : null;
});

/// [notice] across the top of the home, with what can be done about it.
class HomeNoticeStrip extends ConsumerWidget {
  const HomeNoticeStrip({super.key, required this.notice});

  final HomeNotice notice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    FoxStrip bad(String key, String text, List<FoxStripAction> actions) =>
        FoxStrip(
          key: Key(key),
          tone: FoxStripTone.bad,
          glyph: FoxGlyph.alert,
          text: text,
          actions: actions,
        );
    return switch (notice) {
      StopNotice(:final message) => FoxStrip(
        key: const Key('emergency-stop'),
        tone: FoxStripTone.warn,
        glyph: FoxGlyph.alert,
        text: message,
      ),
      BlockNotice(:final until, :final reason) => bad(
        'account-blocked',
        blockText(l10n, until, reason),
        _support(l10n, ref),
      ),
      ReviewNotice() => bad(
        'account-review-stop',
        l10n.customerReviewStop,
        _support(l10n, ref),
      ),
      final DuesNotice dues =>
        bad('account-dues', l10n.customerDuesBlocked(_owed(l10n, dues)), [
          FoxStripAction(
            key: const Key('account-office'),
            label: l10n.customerDuesDetails,
            onPressed: () => unawaited(
              showModalBottomSheet<void>(
                context: context,
                useRootNavigator: true,
                builder: (_) =>
                    OfficeSheet(office: dues.office, owed: _owed(l10n, dues)),
              ),
            ),
          ),
        ]),
      HoursNotice(:final opensAt) => FoxStrip(
        key: const Key('platform-hours'),
        tone: FoxStripTone.info,
        glyph: FoxGlyph.clock,
        text: hoursText(l10n, opensAt, ref.read(serverClockProvider).now()),
      ),
      TermsNotice() => FoxStrip(
        key: const Key('terms-pending'),
        tone: FoxStripTone.info,
        glyph: FoxGlyph.edit,
        text: l10n.customerTermsPending,
        actions: [
          FoxStripAction(
            key: const Key('terms-open'),
            label: l10n.customerTermsOpen,
            onPressed: () => unawaited(context.push<void>('/terms')),
          ),
        ],
      ),
      OfflineNotice() => FoxStrip(
        key: const Key('offline'),
        tone: FoxStripTone.calm,
        glyph: FoxGlyph.alert,
        text: l10n.customerOfflineKept,
        actions: [
          FoxStripAction(
            key: const Key('offline-retry'),
            label: l10n.customerRetry,
            busyLabel: ref.watch(homeRefreshProvider)
                ? l10n.customerRestaurantsLoading
                : null,
            onPressed: () =>
                unawaited(ref.read(homeRefreshProvider.notifier).run()),
          ),
        ],
      ),
    };
  }

  static String _owed(AppLocalizations l10n, DuesNotice dues) =>
      fromLeft(l10n.formatMoney(dues.amount, dues.currency));

  /// The call and the WhatsApp of the support, those that are set (CU §5.5).
  List<FoxStripAction> _support(AppLocalizations l10n, WidgetRef ref) {
    final contact = ref.watch(customerAuth.contact).value;
    final launch = ref.read(customerAuth.launch);
    return [
      if (contact?.phone case final phone?)
        FoxStripAction(
          label: l10n.customerCallSupport,
          onPressed: () => launch(Uri(scheme: 'tel', path: phone)),
        ),
      if (contact?.whatsapp case final whatsapp?)
        FoxStripAction(
          label: l10n.customerWhatsappSupport,
          onPressed: () =>
              launch(Uri.https('wa.me', '/${whatsapp.substring(1)}')),
        ),
    ];
  }
}

/// «نستقبل الطلبات من الساعة 9:00 ص», with the day when it is further than
/// tomorrow's opening.
String hoursText(AppLocalizations l10n, DateTime? opensAt, DateTime now) {
  if (opensAt == null) return l10n.customerHoursClosed;
  final time = l10n.formatTime(opensAt);
  return opensAt.difference(now) < const Duration(days: 1)
      ? l10n.customerHoursFrom(time)
      : l10n.customerHoursFromDay(l10n.weekdayOf(opensAt), time);
}
