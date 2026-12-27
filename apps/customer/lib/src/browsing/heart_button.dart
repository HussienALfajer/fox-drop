import 'dart:async';

import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth.dart';
import '../home/parts.dart';
import '../home/spring.dart';
import '../router.dart';
import 'favourites.dart';

/// A press on a heart that shows [shown] (CU §9.6). A guest is sent to sign in,
/// then back where they were; the heart is theirs to press again. It answers
/// whether the heart is now as the customer wanted it.
Future<bool> _press(
  BuildContext context,
  WidgetRef ref,
  String restaurantId,
  String restaurantName, {
  required bool shown,
}) async {
  if (ref.read(customerAuth.session).value is! SignedIn) {
    final here = GoRouterState.of(context).uri.toString();
    await context.push(signInFrom(here, restaurant: restaurantName));
    return false;
  }
  final l10n = AppLocalizations.of(context);
  final colors = Theme.of(context).extension<FoxColors>()!;
  final messenger = ScaffoldMessenger.of(context);
  final done = await ref
      .read(heartsProvider.notifier)
      .toggle(restaurantId, favourite: shown);
  if (!done) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: colors.surface.withValues(alpha: 0),
          elevation: 0,
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.symmetric(
            horizontal: FoxSpace.lg,
            vertical: FoxSpace.sm,
          ),
          content: BadNote(l10n.customerFavouriteFailed, floats: true),
        ),
      );
  }
  return done;
}

/// The heart on the designed cards and rows: it fills at once, and empties if
/// the server does not take it.
class FoxHeart extends ConsumerStatefulWidget {
  const FoxHeart({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
    required this.favourite,
    this.ground = false,
  });

  final String restaurantId;

  /// For its words, and the title of the sign-in a guest is sent to.
  final String restaurantName;

  /// What the server answered with the card.
  final bool favourite;

  /// Over a photo it stands on a ground of its own.
  final bool ground;

  @override
  ConsumerState<FoxHeart> createState() => _FoxHeartState();
}

class _FoxHeartState extends ConsumerState<FoxHeart>
    with SingleTickerProviderStateMixin {
  /// The full heart covers the line of the empty one.
  static const _over = 1.06;

  static final _fills = SpringCurve(FoxMotion.settle);
  static final _empties = SpringCurve(FoxMotion.lead);

  bool get _shown => ref
      .read(heartsProvider.notifier)
      .shown(widget.restaurantId, widget.favourite);

  late bool _was = _shown;
  late final _full = AnimationController(vsync: this, value: _was ? 1 : 0);

  @override
  void dispose() {
    _full.dispose();
    super.dispose();
  }

  void _show(bool full) {
    if (full == _was) return;
    _was = full;
    if (MediaQuery.disableAnimationsOf(context)) {
      _full.value = full ? 1 : 0;
      return;
    }
    final curve = full ? _fills : _empties;
    unawaited(
      _full.animateTo(full ? 1 : 0, duration: curve.time, curve: curve),
    );
  }

  Future<void> _pressed() async {
    final l10n = AppLocalizations.of(context);
    final view = View.of(context);
    final shown = _shown;
    final done = await _press(
      context,
      ref,
      widget.restaurantId,
      widget.restaurantName,
      shown: shown,
    );
    if (!done) return;
    await SemanticsService.sendAnnouncement(
      view,
      shown ? l10n.customerFavouriteRemoved : l10n.customerFavouriteAdded,
      TextDirection.rtl,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    ref.watch(heartsProvider);
    final shown = _shown;
    _show(shown);
    final name = widget.restaurantName;
    return FoxPress(
      label: shown
          ? l10n.customerRemoveFavouriteOf(name)
          : l10n.customerAddFavouriteOf(name),
      selected: shown,
      onPressed: () => unawaited(_pressed()),
      child: Container(
        width: FoxSize.touch,
        height: FoxSize.touch,
        alignment: Alignment.center,
        decoration: widget.ground
            ? BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: colors.line, width: FoxStroke.thin),
              )
            : null,
        child: Stack(
          children: [
            FadeTransition(
              opacity: ReverseAnimation(_full),
              child: FoxIcon(FoxGlyph.heart, color: colors.text),
            ),
            AnimatedBuilder(
              animation: _full,
              builder: (context, child) => Opacity(
                opacity: (_full.value * 6).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: _full.value * _over,
                  child: child,
                ),
              ),
              child: const FoxIcon(FoxGlyph.heartFull),
            ),
          ],
        ),
      ),
    );
  }
}

/// The heart where the design has not come yet: the search, the favourites, a
/// banner's list and the restaurant's page.
class HeartButton extends ConsumerWidget {
  const HeartButton({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
    required this.favourite,
  });

  final String restaurantId;

  /// For the title of the sign-in a guest is sent to.
  final String restaurantName;

  /// What the server answered with the card or the page.
  final bool favourite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    ref.watch(heartsProvider);
    final shown = ref
        .read(heartsProvider.notifier)
        .shown(restaurantId, favourite);
    return IconButton(
      key: Key('heart-$restaurantId'),
      tooltip: shown ? l10n.customerRemoveFavourite : l10n.customerAddFavourite,
      icon: Icon(shown ? Icons.favorite : Icons.favorite_border),
      onPressed: () => unawaited(
        _press(context, ref, restaurantId, restaurantName, shown: shown),
      ),
    );
  }
}
