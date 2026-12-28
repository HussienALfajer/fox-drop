import 'dart:async';

import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../home/spring.dart';

/// A part of a page that gives way to another when [value] changes: the old one
/// fades, then the new one shows. Quick changes end on the last.
class SliverTrade<T> extends StatefulWidget {
  const SliverTrade({
    super.key,
    required this.value,
    required this.builder,
    this.onTrade,
  });

  final T value;
  final Widget Function(BuildContext context, T value) builder;

  /// The old part has just gone, and the new one does not show yet.
  final VoidCallback? onTrade;

  @override
  State<SliverTrade<T>> createState() => _SliverTradeState<T>();
}

class _SliverTradeState<T> extends State<SliverTrade<T>>
    with SingleTickerProviderStateMixin {
  /// The share of the time in which the old part goes.
  static const _goes = 0.4;

  late T _shown = widget.value;
  late final _time = AnimationController(
    vsync: this,
    duration: FoxMotion.swap,
    value: 1,
  )..addListener(_pass);

  void _pass() {
    if (_shown == widget.value) return;
    if (_time.value >= _goes) _take();
  }

  void _take() {
    setState(() => _shown = widget.value);
    widget.onTrade?.call();
  }

  @override
  void didUpdateWidget(SliverTrade<T> old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _shown = widget.value;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onTrade?.call();
      });
      return;
    }
    // One that shows only in part goes from where it is.
    final from = _time.value < _goes ? _time.value : _goes * (1 - _strength);
    unawaited(_time.forward(from: from));
  }

  double get _strength => _time.value < _goes
      ? 1 - _time.value / _goes
      : share(_time.value, _goes, 1 - _goes);

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canvas = Theme.of(context).extension<FoxColors>()!.canvas;
    return AnimatedBuilder(
      animation: _time,
      child: widget.builder(context, _shown),
      // The page's colour over the part looks as the part fading does, without
      // a layer of its own in every frame.
      builder: (context, child) => DecoratedSliver(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          color: _strength < 1 ? canvas.withValues(alpha: 1 - _strength) : null,
        ),
        sliver: child,
      ),
    );
  }
}
