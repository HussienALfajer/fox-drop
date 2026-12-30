import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Shows a picture of [child], taken once, for as long as it is [still]: under
/// a scale that changes in every frame its letters are not drawn anew at each
/// size. Nothing in it moves meanwhile.
///
/// Taking the picture costs two or three frames of the A56 (about 19 ms on the
/// raster thread, which Flutter counts in no frame), so it is not for what
/// changes while it moves, such as a page that opens and loads.
class StillPicture extends SingleChildRenderObjectWidget {
  const StillPicture({super.key, required this.still, super.child});

  final bool still;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStill(still, MediaQuery.devicePixelRatioOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderStill)
        ..ratio = MediaQuery.devicePixelRatioOf(context)
        ..still = still;
}

class _RenderStill extends RenderProxyBox {
  _RenderStill(this._still, this.ratio);

  double ratio;

  bool _still;
  set still(bool value) {
    if (value == _still) return;
    _still = value;
    markNeedsCompositedLayerUpdate();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  OffsetLayer updateCompositedLayer({
    required covariant _StillLayer? oldLayer,
  }) => (oldLayer ?? _StillLayer())..show(_still ? (size, ratio) : null);
}

/// A layer, and not a `SnapshotWidget`: that one paints its child again to take
/// the picture, in the frame that is the longest already.
class _StillLayer extends OffsetLayer {
  /// The size of the picture and its pixels for each point; null while what is
  /// in it is shown itself.
  (Size, double)? _as;
  ui.Picture? _picture;

  void show((Size, double)? as) {
    if ((as == null) == (_as == null)) return;
    _as = as;
    _drop();
    markNeedsAddToScene();
  }

  void _drop() {
    _picture?.dispose();
    _picture = null;
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  ui.Picture _take(Size size, double ratio) {
    final inside = ui.SceneBuilder()
      ..pushTransform(Matrix4.diagonal3Values(ratio, ratio, 1).storage);
    addChildrenToScene(inside);
    inside.pop();
    final scene = inside.build();
    final image = scene.toImageSync(
      (size.width * ratio).ceil(),
      (size.height * ratio).ceil(),
    );
    scene.dispose();
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawImageRect(
      image,
      Offset.zero & (size * ratio),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
    image.dispose();
    return recorder.endRecording();
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    final as = _as;
    if (as == null) return super.addToScene(builder);
    final picture = _picture ??= _take(as.$1, as.$2);
    engineLayer = builder.pushOffset(
      offset.dx,
      offset.dy,
      oldLayer: engineLayer as ui.OffsetEngineLayer?,
    );
    builder
      ..addPicture(Offset.zero, picture)
      ..pop();
  }
}
