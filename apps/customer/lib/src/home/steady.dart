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

/// Takes the height of [child] softly. Without one it closes over what was
/// there, which is seen until its place is gone. With reduced motion at once.
class SoftSize extends StatefulWidget {
  const SoftSize({super.key, required this.child});

  final Widget? child;

  @override
  State<SoftSize> createState() => _SoftSizeState();
}

class _SoftSizeState extends State<SoftSize> {
  /// What is on its way out.
  Widget? _gone;

  @override
  void didUpdateWidget(SoftSize old) {
    super.didUpdateWidget(old);
    if (widget.child != null) {
      _gone = null;
    } else {
      _gone = old.child ?? _gone;
    }
  }

  void _closed() {
    if (_gone != null) setState(() => _gone = null);
  }

  @override
  Widget build(BuildContext context) {
    const nothing = SizedBox(width: double.infinity);
    // No AnimatedSize then: one of no duration changes in its own layout.
    if (MediaQuery.disableAnimationsOf(context)) return widget.child ?? nothing;
    final goes = widget.child == null;
    return ClipRect(
      // Its child is as high as nothing then, and would be drawn whole.
      clipBehavior: goes ? Clip.hardEdge : Clip.none,
      child: AnimatedSize(
        duration: FoxMotion.swap,
        curve: FoxMotion.out,
        alignment: Alignment.topCenter,
        onEnd: _closed,
        child: IgnorePointer(
          ignoring: goes,
          child: ExcludeSemantics(
            excluding: goes,
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: goes ? 0 : 1,
              // As wide as the page: a row that scrolls starts at its start.
              child: SizedBox(
                width: double.infinity,
                child: widget.child ?? _gone,
              ),
            ),
          ),
        ),
      ),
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
