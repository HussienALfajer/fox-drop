import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../fox/fox_scene.dart';
import '../home/parts.dart';
import 'notifications.dart';
import 'push.dart';

/// «الإشعارات» (CU §13, §14): the account's pushes of the last 30 days,
/// newest first; a tap opens its target. What shows here is no longer new to
/// the home's bell. The list is unstyled until its design.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // The home's bell may hold an older answer.
    final held = ref.exists(notificationsProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (held && mounted) ref.invalidate(notificationsProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notifications = ref.watch(notificationsProvider);
    ref.listen(notificationsProvider, (_, next) {
      if (next case AsyncData(:final value)) {
        unawaited(ref.read(notificationsSeenProvider.notifier).look(value));
      }
    });
    Future<void> reload() => ref.refresh(notificationsProvider.future);
    final list = switch (notifications) {
      AsyncData(value: final list) => RefreshIndicator(
        onRefresh: reload,
        child: list.isEmpty
            ? EmptyView(
                scene: FoxScene.noNotifications,
                title: l10n.customerNotificationsEmpty,
                line: l10n.customerNotificationsEmptyLine,
                action: l10n.customerBrowseRestaurants,
                onAction: () => context.go('/'),
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  for (final n in list)
                    ListTile(
                      key: Key('notification-${n.id}'),
                      title: Text(n.body),
                      subtitle: Text(
                        '${l10n.formatDate(n.at)} ${l10n.formatTime(n.at)}',
                      ),
                      onTap: switch (pushTargetPath(n.data.toMap())) {
                        final path? => () => context.push(path),
                        null => null,
                      },
                    ),
                ],
              ),
      ),
      AsyncError() => Center(
        child: TextButton(
          onPressed: () => ref.invalidate(notificationsProvider),
          child: Text(l10n.customerTryAgain),
        ),
      ),
      _ => Center(child: FoxLoader(label: l10n.customerNotificationsTitle)),
    };
    return Scaffold(
      backgroundColor: Theme.of(context).extension<FoxColors>()!.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            PageTop(title: l10n.customerNotificationsTitle),
            Expanded(child: list),
          ],
        ),
      ),
    );
  }
}
