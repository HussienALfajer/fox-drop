import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Tells what moves without end whether any of it is in sight: not scrolled off
/// the screen, and the app not in the background. Under another screen its
/// tickers are stopped already.
class InSight extends StatefulWidget {
  const InSight({super.key, required this.builder});

  final Widget Function(BuildContext context, bool inSight) builder;

  @override
  State<InSight> createState() => _InSightState();
}

class _InSightState extends State<InSight> {
  late final AppLifecycleListener _app;
  final _scrolls = <ScrollableState>[];
  bool _hidden = false;
  bool _inSight = true;
  bool _looking = false;

  @override
  void initState() {
    super.initState();
    _app = AppLifecycleListener(
      onHide: () => setState(() => _hidden = true),
      onShow: () => setState(() => _hidden = false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _followScrolls();
    _look();
  }

  @override
  void didUpdateWidget(InSight old) {
    super.didUpdateWidget(old);
    _look();
  }

  @override
  void dispose() {
    for (final scroll in _scrolls) {
      scroll.position.removeListener(_look);
    }
    _app.dispose();
    super.dispose();
  }

  /// It listens to every list it is in, one inside another.
  void _followScrolls() {
    for (final scroll in _scrolls) {
      scroll.position.removeListener(_look);
    }
    _scrolls.clear();
    for (
      var scroll = Scrollable.maybeOf(context);
      scroll != null;
      scroll = Scrollable.maybeOf(scroll.context)
    ) {
      _scrolls.add(scroll);
      scroll.position.addListener(_look);
    }
  }

  /// Looks, once this frame has its layout, whether any of it is in sight.
  void _look() {
    if (_looking || _scrolls.isEmpty) return;
    _looking = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _looking = false;
      if (!mounted) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final inSight = _scrolls.every((scroll) {
        final port = scroll.context.findRenderObject();
        if (port is! RenderBox || !port.hasSize) return true;
        return MatrixUtils.transformRect(
          box.getTransformTo(port),
          Offset.zero & box.size,
        ).overlaps(Offset.zero & port.size);
      });
      if (inSight != _inSight) setState(() => _inSight = inSight);
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    // Tickers are off under another screen.
    !_hidden && _inSight && TickerMode.valuesOf(context).enabled,
  );
}
