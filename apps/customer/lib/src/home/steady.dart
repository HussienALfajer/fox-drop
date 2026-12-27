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
  Widget build(BuildContext context) => _Steady(child: SoftSize(child: child));
}

/// Takes the height of [child] softly, and none without one. With reduced
/// motion at once.
class SoftSize extends StatelessWidget {
  const SoftSize({super.key, required this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final child = this.child ?? const SizedBox(width: double.infinity);
    // No AnimatedSize then: one of no duration changes in its own layout.
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: FoxMotion.swap,
      curve: FoxMotion.out,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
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
