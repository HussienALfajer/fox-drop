import 'package:core_ui/core_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A part of the home that comes, goes or grows by itself: an order that is
/// placed or ends. In sight it does so softly; once the page is scrolled past
/// it, what the customer looks at under it stays where it is.
class SteadySliver extends StatelessWidget {
  const SteadySliver({super.key, required this.child});

  /// Null while there is nothing in its place.
  final Widget? child;

  @override
  Widget build(BuildContext context) => _Steady(
    child: AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : FoxMotion.swap,
      curve: FoxMotion.out,
      alignment: Alignment.topCenter,
      child: child ?? const SizedBox(width: double.infinity),
    ),
  );
}

class _Steady extends SliverToBoxAdapter {
  const _Steady({required super.child});

  @override
  RenderSliverToBoxAdapter createRenderObject(BuildContext context) =>
      _RenderSteady();
}

class _RenderSteady extends RenderSliverToBoxAdapter {
  double? _extent;

  @override
  void performLayout() {
    super.performLayout();
    final was = _extent;
    final now = _extent = child?.size.height ?? 0;
    if (was == null || was == now) return;
    // How much of it is over the page's top or under what holds there.
    final passed = constraints.scrollOffset + constraints.overlap;
    if (passed > 0 && passed >= was) {
      geometry = SliverGeometry(scrollOffsetCorrection: now - was);
    }
  }
}
