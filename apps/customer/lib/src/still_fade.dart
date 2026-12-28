import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Fades something large by a still picture of it, in place of `Opacity` or
/// `FadeTransition`, which draw it into a layer of its own in every frame
/// (docs/performance/customer-app.md). Nothing in it moves until it is whole.
class StillFade extends StatefulWidget {
  const StillFade({
    super.key,
    required this.opacity,
    this.floats = false,
    required this.child,
  });

  final double opacity;

  /// It may have the shadow of what floats (`FoxColors.float`), which lies
  /// outside it and would be cut off the picture. Its place then has one size.
  final bool floats;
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

  /// The shadow reaches 28 under what floats, and less beside it.
  static const _shadow = 32.0;

  @override
  Widget build(BuildContext context) {
    final child = TickerMode(enabled: !_fades, child: widget.child);
    final picture = SnapshotWidget(
      controller: _still,
      // With a map in it no picture can be taken, and it fades by a layer.
      mode: SnapshotMode.permissive,
      autoresize: true,
      painter: _painter,
      child: widget.floats
          ? Padding(padding: const EdgeInsets.all(_shadow), child: child)
          : child,
    );
    if (!widget.floats) return picture;
    return Stack(
      alignment: Alignment.topLeft,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -_shadow,
          top: -_shadow,
          right: -_shadow,
          bottom: -_shadow,
          child: picture,
        ),
      ],
    );
  }
}

class _FadePainter extends SnapshotPainter {
  _FadePainter(this._opacity);

  double _opacity;

  set opacity(double value) {
    if (value == _opacity) return;
    _opacity = value;
    notifyListeners();
  }

  /// When it is whole, or no picture could be taken.
  @override
  void paint(
    PaintingContext context,
    Offset offset,
    Size size,
    PaintingContextCallback painter,
  ) {
    if (_opacity == 1) return painter(context, offset);
    context.pushOpacity(offset, (_opacity * 255).round(), painter);
  }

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
