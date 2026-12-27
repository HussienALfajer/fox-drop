import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../food/food_art.dart';
import '../home/glide.dart';
import '../home/parts.dart';
import '../home/spring.dart';
import '../media_image.dart';
import 'categories.dart';

/// The ground of the [index]th category, as they follow each other in the row.
Color categoryTint(FoxColors colors, int index) => [
  colors.tintPeach,
  colors.tintSky,
  colors.tintEmber,
  colors.tintButter,
][index % 4];

/// «التصنيفات» (CU §8.1): the active categories in the panel's order after
/// «الكل», which stays in sight. A press filters the home in place; the ring
/// goes to what was pressed, whose food moves.
class CategoryRow extends ConsumerStatefulWidget {
  const CategoryRow({super.key, required this.categories});

  final List<Category> categories;

  /// Over the row on a page that is not filtered.
  static double topOf(BuildContext context) =>
      shortPhone(context) ? FoxSpace.xs : _top;
  static const _top = 14.0;

  @override
  ConsumerState<CategoryRow> createState() => _CategoryRowState();
}

/// The place of [CategoryRow] while it is read, as high as the row with names
/// of one line.
class CategoryRowSkeleton extends StatelessWidget {
  const CategoryRowSkeleton({super.key});

  static const _tiles = 6;

  @override
  Widget build(BuildContext context) {
    final sizes = _Sizes(context);
    final name = MediaQuery.textScalerOf(
      context,
    ).scale(FoxType.label.fontSize! * FoxType.label.height!);
    return FoxSkeleton(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(
          FoxSpace.lg,
          _Sizes.top,
          FoxSpace.lg,
          FoxSpace.sm,
        ),
        child: Row(
          spacing: _Sizes.gap,
          children: [
            for (var i = 0; i < _tiles; i++)
              SizedBox(
                width: sizes.item,
                child: Column(
                  children: [
                    FoxBone(
                      width: sizes.width,
                      height: sizes.height,
                      radius: sizes.radius,
                    ),
                    SizedBox(height: sizes.under),
                    SizedBox(height: name),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The row's measures on this phone with its text.
class _Sizes {
  _Sizes(BuildContext context)
    : short = shortPhone(context),
      large = MediaQuery.textScalerOf(context).scale(1) > 1.1;

  final bool short;
  final bool large;

  static const gap = FoxSpace.md;
  static const top = 6.0;

  double get item => short && !large ? FoxSize.tile : FoxSize.tileLg;
  double get width => short ? 52 : FoxSize.tileLg;
  double get height => short ? FoxSize.touch : FoxSize.tileLg;
  double get art => short ? 40 : 54;
  double get radius => short ? FoxRadius.md : FoxRadius.lg;

  /// Between a tile and its name.
  double get under => short ? FoxStroke.thick : FoxSpace.xs;

  /// «الكل» with the ground that covers what goes under it.
  double get all => FoxSpace.lg + item + FoxSpace.sm;

  /// Where the [index]th tile begins, from the row's start; -1 for «الكل».
  double startOf(int index) =>
      FoxSpace.lg + (item + gap) * (index + 1) + (item - width) / 2;
}

class _CategoryRowState extends ConsumerState<CategoryRow>
    with TickerProviderStateMixin {
  static final _leads = SpringCurve(FoxMotion.lead);
  static final _trails = SpringCurve(FoxMotion.trail);

  final _rail = ScrollController();
  final _plays = <String?, int>{};
  late final _ring = AnimationController(
    vsync: this,
    duration: _trails.time,
    value: 1,
  );

  late final _glide = Glide(_rail, this);

  /// Where the ring was when it last set off, from the row's start.
  double _wasStart = 0;
  double _wasEnd = 0;

  @override
  void initState() {
    super.initState();
    _glide;
    _ring;
  }

  @override
  void dispose() {
    _ring.dispose();
    _glide.dispose();
    _rail.dispose();
    super.dispose();
  }

  int _indexOf(String? id) =>
      widget.categories.indexWhere((category) => category.id == id);

  double get _offset =>
      _rail.hasClients && _rail.position.hasPixels ? _rail.offset : 0;

  /// The ring's edges now, on its way to the [index]th tile.
  (double, double) _edges(_Sizes sizes, int index) {
    final start = sizes.startOf(index) - (index < 0 ? 0 : _offset);
    final end = start + sizes.width;
    if (_ring.value == 1) return (start, end);
    final time = _trails.time * _ring.value;
    final lead = _leads.transform(
      math.min(1, time.inMicroseconds / _leads.time.inMicroseconds),
    );
    final trail = _trails.transform(_ring.value);
    // The edge on the side it goes to is ahead.
    final forward = start > _wasStart;
    final from = lerpDouble(_wasStart, start, forward ? trail : lead)!;
    final to = lerpDouble(_wasEnd, end, forward ? lead : trail)!;
    return (from, math.max(to, from + FoxSize.icon));
  }

  void _changed(String? before, String? now) {
    final sizes = _Sizes(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final (start, end) = _edges(sizes, _indexOf(before));
    setState(() => _plays[now] = (_plays[now] ?? 0) + 1);
    if (!still) {
      _wasStart = start;
      _wasEnd = end;
      unawaited(_ring.forward(from: 0));
    }
    if (!_rail.hasClients) return;
    final index = _indexOf(now);
    final room = _rail.position.viewportDimension;
    final to = index < 0
        ? 0.0
        : (sizes.startOf(index) + sizes.width / 2 - room / 2).clamp(
            0.0,
            _rail.position.maxScrollExtent,
          );
    if (still) {
      _glide.jump(to);
    } else {
      _glide.to(to);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final sizes = _Sizes(context);
    final chosen = ref.watch(chosenCategoryProvider);
    ref.listen<String?>(chosenCategoryProvider, _changed);
    final index = _indexOf(chosen);
    void choose(String? id) =>
        ref.read(chosenCategoryProvider.notifier).choose(id);
    return Semantics(
      key: const Key('categories'),
      label: l10n.customerCategories,
      container: true,
      explicitChildNodes: true,
      child: Container(
        color: colors.canvas,
        // Always there, so that what is inside is never built anew.
        foregroundDecoration: BoxDecoration(
          border: chosen == null
              ? null
              : Border(
                  bottom: BorderSide(
                    color: colors.divider,
                    width: FoxStroke.thin,
                  ),
                ),
        ),
        child: Stack(
          children: [
            Listener(
              onPointerDown: (_) => _glide.stop(),
              child: SingleChildScrollView(
                controller: _rail,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsetsDirectional.fromSTEB(
                  FoxSpace.lg + sizes.item + _Sizes.gap,
                  _Sizes.top,
                  FoxSpace.lg,
                  FoxSpace.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: _Sizes.gap,
                  children: [
                    for (final (i, category) in widget.categories.indexed)
                      _Tile(
                        key: Key('category-${category.id}'),
                        sizes: sizes,
                        name: category.name,
                        chosen: category.id == chosen,
                        ground: categoryTint(colors, i),
                        onPressed: () => choose(category.id),
                        child: SizedBox.square(
                          dimension: sizes.art,
                          child: FoodArt(
                            code: category.drawing,
                            plays: _plays[category.id] ?? 0,
                            picture: switch (category.imageKey) {
                              final key? => ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  FoxRadius.md,
                                ),
                                child: MediaImage(
                                  imageKey: key,
                                  width: _picture,
                                  height: _picture,
                                  label: category.name,
                                ),
                              ),
                              null => const Center(child: _Mark()),
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // The others go under its ground.
            PositionedDirectional(
              top: 0,
              bottom: 0,
              start: 0,
              width: sizes.all,
              child: ColoredBox(
                color: colors.canvas,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: FoxSpace.lg,
                    top: _Sizes.top,
                    end: FoxSpace.sm,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: _Tile(
                      key: const Key('category-all'),
                      sizes: sizes,
                      name: l10n.customerCategoryAll,
                      chosen: chosen == null,
                      ground: colors.surface,
                      edge: colors.line,
                      onPressed: () => choose(null),
                      child: Padding(
                        padding: EdgeInsets.all(
                          sizes.short ? FoxSpace.xs : FoxSpace.sm,
                        ),
                        child: FoodMix(plays: _plays[null] ?? 0),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _RingPainter(
                    repaint: Listenable.merge([_ring, _rail]),
                    edges: () => _edges(sizes, index),
                    // At rest on a category it goes under «الكل» with it.
                    under: () => index >= 0 && _ring.value == 1 ? sizes.all : 0,
                    height: sizes.height,
                    radius: sizes.radius,
                    color: colors.pick,
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The side of a picture from the panel, in the foods' own frame.
  static const _picture = 120.0;
}

/// A category with neither a drawing nor a picture.
class _Mark extends StatelessWidget {
  const _Mark();

  @override
  Widget build(BuildContext context) =>
      const Opacity(opacity: 0.5, child: FoxMark(width: FoxSize.touch));
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.sizes,
    required this.name,
    required this.chosen,
    required this.ground,
    this.edge,
    required this.onPressed,
    required this.child,
  });

  final _Sizes sizes;
  final String name;
  final bool chosen;
  final Color ground;
  final Color? edge;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return FoxPress(
      label: name,
      selected: chosen,
      radius: sizes.radius,
      onPressed: onPressed,
      child: SizedBox(
        width: sizes.item,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: sizes.width,
              height: sizes.height,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ground,
                borderRadius: BorderRadius.circular(sizes.radius),
                border: switch (edge) {
                  final edge? => Border.all(color: edge, width: FoxStroke.thin),
                  null => null,
                },
              ),
              child: child,
            ),
            SizedBox(height: sizes.under),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: FoxType.label.copyWith(
                color: colors.text,
                fontWeight: chosen ? FoxType.bold : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The ring around the chosen tile, whose two edges move apart.
class _RingPainter extends CustomPainter {
  _RingPainter({
    required Listenable repaint,
    required this.edges,
    required this.under,
    required this.height,
    required this.radius,
    required this.color,
    required this.rtl,
  }) : super(repaint: repaint);

  final (double, double) Function() edges;

  /// How much of the row's start covers it.
  final double Function() under;
  final double height;
  final double radius;
  final Color color;
  final bool rtl;

  /// Around the tile, its own line with it.
  static const _out = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    canvas.clipRect(Rect.fromLTRB(under(), 0, size.width, size.height));
    final (start, end) = edges();
    const line = FoxStroke.thick;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          start - _out,
          _Sizes.top - _out,
          end + _out,
          _Sizes.top + height + _out,
        ).deflate(line / 2),
        Radius.circular(radius + line),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = line,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => true;
}
