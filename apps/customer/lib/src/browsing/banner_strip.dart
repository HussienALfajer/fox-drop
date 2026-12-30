import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../home/opening.dart';
import '../home/parts.dart';
import '../home/spring.dart';
import '../media_image.dart';
import 'browsing.dart';
import 'categories.dart';
import 'rail.dart';

/// The banners' size (AP §9.11.2, owner decision 2026-11-18): 1200×500.
const bannerAspect = 1200 / 500;

/// «البانرات» on the home (CU §8.1): the panel's pictures in its order, one
/// after another without end. They turn by themselves, and wait under a finger
/// and for a while after it, behind another screen, out of sight, with reduced
/// motion and with a screen reader.
class BannerStrip extends ConsumerStatefulWidget {
  const BannerStrip({super.key, required this.banners});

  final List<HomeBanner> banners;

  @override
  ConsumerState<BannerStrip> createState() => _BannerStripState();
}

class _BannerStripState extends ConsumerState<BannerStrip> {
  static const _width = 322.0;
  static const _shortWidth = 240.0;
  static const _gap = FoxSpace.md;

  static const _turn = Duration(milliseconds: 4500);
  static const _afterTouch = Duration(seconds: 8);

  final _rail = ScrollController();
  final _curve = SpringCurve(FoxMotion.sheet);
  Timer? _next;
  int _fingers = 0;

  /// What asks whether it is seen, so that only this builds again when another
  /// page comes over it or goes.
  final _place = GlobalKey();

  double get _step =>
      (shortPhone(context) ? _shortWidth : _width).roundToDouble() + _gap;

  bool get _still =>
      MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _goOn();
  }

  @override
  void didUpdateWidget(BannerStrip old) {
    super.didUpdateWidget(old);
    _goOn();
  }

  /// Turns, unless it may not now, or already waits to.
  void _goOn() {
    if (_still || widget.banners.length < 2) {
      _next?.cancel();
    } else if (!(_next?.isActive ?? false)) {
      _wait(_turn);
    }
  }

  @override
  void dispose() {
    _next?.cancel();
    _rail.dispose();
    super.dispose();
  }

  void _wait(Duration time) {
    _next?.cancel();
    if (_still || _fingers > 0 || widget.banners.length < 2) return;
    _next = Timer(time, () {
      if (_seen) {
        unawaited(
          _rail.animateTo(
            ((_rail.offset / _step).round() + 1) * _step,
            duration: _curve.time,
            curve: _curve,
          ),
        );
      }
      _wait(_turn);
    });
  }

  /// Whether the customer has it in front of them.
  bool get _seen {
    final life = WidgetsBinding.instance.lifecycleState;
    if (life != null && life != AppLifecycleState.resumed) return false;
    final place = _place.currentContext;
    if (place == null || !_rail.hasClients) return false;
    if (!TickerMode.valuesOf(place).enabled) return false;
    if (!(ModalRoute.of(place)?.isCurrent ?? true)) return false;
    final box = context.findRenderObject()! as RenderBox;
    final middle = box.localToGlobal(box.size.center(Offset.zero)).dy;
    return middle > 0 && middle < MediaQuery.sizeOf(context).height;
  }

  void _hold(int fingers) {
    // The strip may go from under a finger.
    if (!mounted) return;
    _fingers += fingers;
    if (_fingers > 0) {
      _next?.cancel();
    } else {
      _wait(_afterTouch);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final banners = widget.banners;
    final short = shortPhone(context);
    final width = short ? _shortWidth : _width;
    // A screen reader goes through each once.
    final endless =
        banners.length > 1 && !MediaQuery.accessibleNavigationOf(context);
    return Semantics(
      label: l10n.customerBanners,
      container: true,
      explicitChildNodes: true,
      child: Column(
        key: const Key('banners'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Listener(
            key: _place,
            onPointerDown: (_) => _hold(1),
            onPointerUp: (_) => _hold(-1),
            onPointerCancel: (_) => _hold(-1),
            child: SizedBox(
              height: width / bannerAspect,
              child: ListView.builder(
                controller: _rail,
                scrollDirection: Axis.horizontal,
                physics: RailPhysics(step: _step),
                padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
                itemExtent: _step,
                itemCount: endless ? null : banners.length,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsetsDirectional.only(end: _gap),
                  child: _Banner(
                    // The first round alone has the banners' own keys.
                    key: Key(
                      i < banners.length
                          ? 'banner-${banners[i].id}'
                          : 'banner-${banners[i % banners.length].id}-$i',
                    ),
                    banner: banners[i % banners.length],
                    tint: i % banners.length,
                    width: width,
                  ),
                ),
              ),
            ),
          ),
          if (banners.length > 1 && !short)
            _Pips(rail: _rail, step: _step, count: banners.length),
        ],
      ),
    );
  }
}

class _Banner extends ConsumerWidget {
  const _Banner({
    super.key,
    required this.banner,
    required this.tint,
    required this.width,
  });

  final HomeBanner banner;
  final int tint;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final path = bannerPath(banner);
    final ground = [
      colors.tintPeach,
      colors.tintSky,
      colors.tintButter,
    ][tint % 3];
    return OpenFrom(
      radius: FoxRadius.lg,
      ground: ground,
      builder: (context, open) => FoxPress(
        label: banner.title,
        radius: FoxRadius.lg,
        onPressed: () => path == null
            // The chosen category stays chosen: a banner never takes it off.
            ? ref.read(chosenCategoryProvider.notifier).show(banner.categoryId!)
            : unawaited(open(path)),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: ground,
            borderRadius: BorderRadius.circular(FoxRadius.lg),
          ),
          child: MediaImage(
            imageKey: banner.imageKey,
            width: width,
            height: width / bannerAspect,
            label: banner.title,
            missing: Padding(
              padding: const EdgeInsets.all(FoxSpace.lg),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  banner.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: (shortPhone(context) ? FoxType.name : FoxType.heading)
                      .copyWith(color: colors.text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Which of the banners is at the start.
class _Pips extends StatelessWidget {
  const _Pips({required this.rail, required this.step, required this.count});

  final ScrollController rail;
  final double step;
  final int count;

  static const _dot = 6.0;
  static const _long = 18.0;
  static const _over = 10.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final still = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: _over),
      child: ListenableBuilder(
        listenable: rail,
        builder: (context, _) {
          final at = rail.hasClients && rail.position.hasPixels
              ? (rail.offset / step).round() % count
              : 0;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: _dot,
            children: [
              for (var i = 0; i < count; i++)
                AnimatedContainer(
                  duration: still ? Duration.zero : FoxMotion.swap,
                  curve: FoxMotion.out,
                  width: i == at ? _long : _dot,
                  height: _dot,
                  decoration: BoxDecoration(
                    color: i == at
                        ? colors.pick
                        : colors.outline.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(FoxRadius.full),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
