import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Fades something large by a still picture of it, in place of `Opacity` or
/// `FadeTransition`, which draw it into a layer of its own in every frame
/// (docs/performance/customer-app.md). Nothing in it moves until it is whole.
class StillFade extends StatefulWidget {
  const StillFade({super.key, required this.opacity, required this.child});

  final double opacity;
  final Widget child;

  @override
  State<StillFade> createState() => _StillFadeState();
}

class _StillFadeState extends State<StillFade> {
  late final _still = SnapshotController(allowSnapshotting: _fades);
  late final _painter = _FadePainter(widget.opacity);

  bool get _fades => widget.opacity < 1;

  @override
  void didUpdateWidget(StillFade old) {
    super.didUpdateWidget(old);
    _painter.opacity = widget.opacity;
    _still.allowSnapshotting = _fades;
  }

  @override
  void dispose() {
    _still.dispose();
    _painter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SnapshotWidget(
    controller: _still,
    // A map cannot be in the picture; the rest of it still is.
    mode: SnapshotMode.permissive,
    painter: _painter,
    child: TickerMode(enabled: !_fades, child: widget.child),
  );
}

class _FadePainter extends SnapshotPainter {
  _FadePainter(this._opacity);

  double _opacity;

  set opacity(double value) {
    if (value == _opacity) return;
    _opacity = value;
    notifyListeners();
  }

  /// Only when no picture could be taken.
  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) => context.pushOpacity(offset, (_opacity * 255).round(), painter);

  @override
  void paintSnapshot(
    PaintingContext context,
    Offset offset,
    Size size,
    ui.Image image,
    Size sourceSize,
    double pixelRatio,
  ) => context.canvas.drawImageRect(
    image,
    Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
    offset & size,
    Paint()
      ..color = Color.fromRGBO(0, 0, 0, _opacity)
      ..filterQuality = FilterQuality.low,
  );

  @override
  bool shouldRepaint(_FadePainter old) => false;
}
