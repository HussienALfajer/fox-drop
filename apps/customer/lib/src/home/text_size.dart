import 'package:flutter/widgets.dart';

final _sizes = <Object, Size>{};
bool _hears = false;

/// The size of [text] laid out in [style] over the one of [context]. It is kept:
/// what moves with the page asks for it in every frame, and laying text out is
/// slow (docs/performance/customer-app.md, problem 6).
Size textSize(
  BuildContext context,
  String text,
  TextStyle style, {
  double width = double.infinity,
  int lines = 1,
  TextDirection? direction,
}) {
  if (!_hears) {
    _hears = true;
    // A font that comes later changes every size.
    PaintingBinding.instance.systemFonts.addListener(_sizes.clear);
  }
  final whole = DefaultTextStyle.of(context).style.merge(style);
  final way = direction ?? Directionality.of(context);
  final scaler = MediaQuery.textScalerOf(context);
  final key = (text, whole, width, lines, way, scaler);
  if (_sizes[key] case final kept?) return kept;
  if (_sizes.length >= 500) _sizes.clear();
  final painter = TextPainter(
    text: TextSpan(text: text, style: whole),
    textDirection: way,
    textScaler: scaler,
    maxLines: lines,
  )..layout(maxWidth: width);
  final size = _sizes[key] = painter.size;
  painter.dispose();
  return size;
}
