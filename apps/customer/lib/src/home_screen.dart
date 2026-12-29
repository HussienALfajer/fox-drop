import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'browsing/home_sections.dart';
import 'browsing/refresh.dart';
import 'home/ask_view.dart';
import 'home/parts.dart';
import 'home/place.dart';
import 'home/place_pill.dart';
import 'home/pull.dart';
import 'home/stage.dart';
import 'location/delivery_point.dart';
import 'opening_ride/ride_spots.dart';
import 'scenery/scenery.dart';

/// «الرئيسية» (CU §7.1, §7.2, §8.1): what the app needs to know about the
/// place first, then the restaurants that deliver to it, under the place's
/// name. What floats over it, the order's bar and the cart, is the tabs'
/// (`home/dock.dart`).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  /// The sky under the phone's own bar, over the restaurants.
  static const _sky = 96.0;
  static const _shortSky = 70.0;

  late final _stage = HomeStage(this);

  @override
  void initState() {
    super.initState();
    _stage.pull.onRefresh = () => ref.read(homeRefreshProvider.notifier).run();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stage.pull.still = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _stage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shows = ref.watch(homeShowsProvider);
    final point = ref.watch(deliveryPointProvider);
    final place = shownPlace(point);
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final above = MediaQuery.paddingOf(context).top;
    final asks = shows is! HomeOpens;
    final named =
        place is PointChecked && !(shows is HomeAsks && !shows.ask.hasPlace);
    final top = above + FoxSpace.xs;
    final pill = place is PointChecked
        ? PlacePill.heightOf(context, place)
        : 0.0;
    final sky = math.max(
      above + (shortPhone(context) ? _shortSky : _sky),
      top + pill + FoxSpace.sm,
    );

    final page = switch (shows) {
      HomeWaits() => ColoredBox(
        color: colors.tintSky,
        child: const SizedBox.expand(),
      ),
      final HomeAsks asks => AskView(
        asks: asks,
        top: named ? top + pill : above,
      ),
      HomeOpens() => HomeSections(stage: _stage, sky: sky),
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: sceneryBars(theme, under: asks ? null : colors.canvas),
      // The phone's own bar, pressed on an iPhone, goes to the top of this one.
      child: PrimaryScrollController(
        controller: _stage.scroll,
        child: Scaffold(
          backgroundColor: colors.canvas.withValues(alpha: 0),
          body: Stack(
            fit: StackFit.expand,
            children: [
              UnderRide(color: asks ? colors.surface : colors.canvas),
              if (!asks)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: sky + FoxRadius.xl,
                  child: StageSky(stage: _stage, height: sky),
                ),
              // One place in the stack for each, so none is built anew when the
              // question gives way to the restaurants.
              KeyedSubtree(key: const ValueKey('page'), child: page),
              if (named)
                ListenableBuilder(
                  key: const ValueKey('place'),
                  listenable: _stage,
                  builder: (context, child) => PositionedDirectional(
                    top: top + (asks ? 0 : _stage.shift),
                    start: FoxSpace.lg,
                    child: child!,
                  ),
                  child: PlacePill(
                    place: place,
                    // A question says so on its own button.
                    checking: !asks && point is PointLocating,
                  ),
                ),
              if (!asks) ...[
                StageMask(stage: _stage, height: sky),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: StageMessage(stage: _stage),
                ),
                ListenableBuilder(
                  listenable: _stage,
                  builder: (context, child) => Positioned(
                    top: above + _stage.lowered,
                    left: 0,
                    right: 0,
                    child: child!,
                  ),
                  child: Center(
                    child: PullMark(
                      pull: _stage.pull,
                      label: AppLocalizations.of(
                        context,
                      ).customerRestaurantsLoading,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
