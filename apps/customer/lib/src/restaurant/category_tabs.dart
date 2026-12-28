import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../home/glide.dart';
import '../home/parts.dart';
import '../home/spring.dart';

/// The menu's categories in one row (CU §9.1): the ground of the chosen one
/// goes to the next, its front edge ahead of its back edge, and the row brings
/// it to its middle.
class CategoryTabs extends StatefulWidget {
  const CategoryTabs({
    super.key,
    required this.categories,
    required this.chosen,
    required this.onPressed,
  });

  final List<MenuCategory> categories;

  /// Which one the page is at.
  final int chosen;
  final ValueChanged<int> onPressed;

  static double heightOf(BuildContext context) =>
      _Sizes.tall(context) + 2 * FoxSpace.xs + FoxStroke.thin;

  @override
  State<CategoryTabs> createState() => _CategoryTabsState();
}

/// Where each name stands, from the row's start.
class _Sizes {
  _Sizes(BuildContext context, List<MenuCategory> categories) {
    var at = FoxSpace.lg;
    for (final category in categories) {
      starts.add(at);
      at += math.max(
        FoxSize.touch,
        textWidth(context, category.name, FoxType.label) + 2 * FoxSpace.lg,
      );
    }
    starts.add(at);
  }

  /// Of each name, and the end of the last.
  final starts = <double>[];

  static const _around = FoxSpace.xs;

  static double tall(BuildContext context) => math.max(
    FoxSize.touch,
    lineHeight(context, FoxType.label) + 4 * FoxSpace.xs,
  );
}

class _CategoryTabsState extends State<CategoryTabs>
    with TickerProviderStateMixin {
  static final _leads = SpringCurve(FoxMotion.lead);
  static final _trails = SpringCurve(FoxMotion.trail);

  final _rail = ScrollController();
  late final _glide = Glide(_rail, this);
  late final _ground = AnimationController(
    vsync: this,
    duration: _trails.time,
    value: 1,
  );

  /// Where the ground was when it last set off.
  double _wasStart = 0;
  double _wasEnd = 0;
  late _Sizes _sizes;

  @override
  void initState() {
    super.initState();
    _glide;
    _ground;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sizes = _Sizes(context, widget.categories);
  }

  @override
  void didUpdateWidget(CategoryTabs old) {
    super.didUpdateWidget(old);
    final same =
        old.categories.length == widget.categories.length &&
        old.categories.indexed.every(
          (each) => each.$2.name == widget.categories[each.$1].name,
        );
    if (!same) _sizes = _Sizes(context, widget.categories);
    if (same && old.chosen != widget.chosen) _go(old.chosen);
  }

  @override
  void dispose() {
    _ground.dispose();
    _glide.dispose();
    _rail.dispose();
    super.dispose();
  }

  /// The edges of the ground now, on its way to the [index]th name.
  (double, double) _edges(int index) {
    final (start, end) = (_sizes.starts[index], _sizes.starts[index + 1]);
    if (_ground.value == 1) return (start, end);
    final time = _trails.time * _ground.value;
    final lead = _leads.transform(
      math.min(1, time.inMicroseconds / _leads.time.inMicroseconds),
    );
    final trail = _trails.transform(_ground.value);
    final forward = start > _wasStart;
    final from = lerpDouble(_wasStart, start, forward ? trail : lead)!;
    final to = lerpDouble(_wasEnd, end, forward ? lead : trail)!;
    return (from, math.max(to, from + FoxSize.icon));
  }

  void _go(int from) {
    final still = MediaQuery.disableAnimationsOf(context);
    if (!still) {
      final (start, end) = _edges(from);
      _wasStart = start;
      _wasEnd = end;
      unawaited(_ground.forward(from: 0));
    }
    if (!_rail.hasClients) return;
    final (start, end) = (
      _sizes.starts[widget.chosen],
      _sizes.starts[widget.chosen + 1],
    );
    final position = _rail.position;
    final to = ((start + end - position.viewportDimension) / 2).clamp(
      0.0,
      position.maxScrollExtent,
    );
    still ? _glide.jump(to) : _glide.to(to);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final tall = _Sizes.tall(context);
    final time = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : FoxMotion.fade;
    return Semantics(
      key: const Key('menu-categories'),
      label: AppLocalizations.of(context).customerMenuCategories,
      container: true,
      explicitChildNodes: true,
      child: Container(
        height: CategoryTabs.heightOf(context),
        decoration: BoxDecoration(
          color: colors.canvas,
          border: Border(
            bottom: BorderSide(color: colors.divider, width: FoxStroke.thin),
          ),
        ),
        child: Listener(
          onPointerDown: (_) => _glide.stop(),
          child: SingleChildScrollView(
            controller: _rail,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: _Sizes._around),
            child: CustomPaint(
              painter: _Ground(
                moves: _ground,
                edges: () => _edges(widget.chosen),
                color: colors.pick,
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
                child: Row(
                  children: [
                    for (final (i, category) in widget.categories.indexed)
                      FoxPress(
                        key: Key('menu-category-${category.id}'),
                        label: category.name,
                        selected: i == widget.chosen,
                        onPressed: () => widget.onPressed(i),
                        child: SizedBox(
                          width: _sizes.starts[i + 1] - _sizes.starts[i],
                          height: tall,
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: time,
                              style: FoxType.label.copyWith(
                                color: i == widget.chosen
                                    ? colors.onPick
                                    : colors.text,
                              ),
                              child: Text(category.name, maxLines: 1),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ground extends CustomPainter {
  _Ground({
    required Listenable moves,
    required this.edges,
    required this.color,
    required this.rtl,
  }) : super(repaint: moves);

  final (double, double) Function() edges;
  final Color color;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final (start, end) = edges();
    const around = FoxSpace.xs;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          rtl ? size.width - end : start,
          around,
          rtl ? size.width - start : end,
          size.height - around,
        ),
        const Radius.circular(FoxRadius.full),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_Ground old) => true;
}

/// Holds [child] at [top] from the page's top once the page has gone up past
/// it; what comes after goes under it.
class SliverHeld extends SingleChildRenderObjectWidget {
  const SliverHeld({super.key, required this.top, required Widget super.child});

  final double top;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderHeld(top);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderHeld).top = top;
}

class _RenderHeld extends RenderSliverSingleBoxAdapter {
  _RenderHeld(this._top);

  double _top;
  set top(double value) {
    if (value == _top) return;
    _top = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    child!.layout(constraints.asBoxConstraints(), parentUsesSize: true);
    final tall = child!.size.height;
    // How far from the page's top it would be painted.
    final at =
        constraints.viewportMainAxisExtent - constraints.remainingPaintExtent;
    final room = math.max(0.0, constraints.remainingPaintExtent);
    final down = math.min(math.max(0.0, _top - at), room);
    final painted = math.min(tall, room - down);
    geometry = SliverGeometry(
      scrollExtent: tall,
      paintOrigin: down,
      paintExtent: painted,
      layoutExtent: math.min(
        painted,
        (tall - constraints.scrollOffset).clamp(0, room),
      ),
      maxPaintExtent: tall,
      maxScrollObstructionExtent: _top + tall,
      hasVisualOverflow: painted < tall,
    );
    setChildParentData(child!, constraints, geometry!);
  }

  @override
  double childMainAxisPosition(RenderBox child) => 0;

  @override
  void setChildParentData(
    RenderObject child,
    SliverConstraints constraints,
    SliverGeometry geometry,
  ) =>
      (child.parentData! as SliverPhysicalParentData).paintOffset = Offset.zero;
}
