import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';

/// The one sign that something is awaited (docs/brand/README.md, «The loading
/// indicator»): the fox mark, faint, fills with its colour from below, fades
/// and fills again.
class FoxLoader extends StatefulWidget {
  const FoxLoader({
    super.key,
    required this.label,
    this.width = FoxSize.icon,
    this.color,
    this.pulled,
  });

  /// What a screen reader says is awaited.
  final String label;

  /// The mark's own width; it is never drawn under 24.
  final double width;

  /// The orange when null; white on an orange ground.
  final Color? color;

  /// How full it is while a list is pulled, from 0 to 1. It goes on by itself
  /// when null.
  final double? pulled;

  @override
  State<FoxLoader> createState() => _FoxLoaderState();
}

class _FoxLoaderState extends State<FoxLoader>
    with SingleTickerProviderStateMixin {
  late final _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _run();
  }

  @override
  void didUpdateWidget(FoxLoader old) {
    super.didUpdateWidget(old);
    if ((old.pulled == null) != (widget.pulled == null)) _run();
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  /// With reduced motion the beat goes up and down, so its strength never
  /// falls at once.
  void _run() {
    if (widget.pulled != null) {
      // Let go, it goes on from the full mark.
      _beat.value = _still ? 1 : _MarkPainter._full;
    } else {
      _beat.repeat(reverse: _still);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width < FoxSize.icon ? FoxSize.icon : widget.width;
    return Semantics(
      container: true,
      label: widget.label,
      // It keeps its size where it is told to fill a width.
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: CustomPaint(
          size: Size(width, width * _height / _width),
          painter: _MarkPainter(
            beat: _beat,
            pulled: widget.pulled,
            still: _still,
            color:
                widget.color ??
                Theme.of(context).extension<FoxColors>()!.action,
          ),
        ),
      ),
    );
  }
}

/// The fox mark beside a name of ours, standing still. It is never read out.
class FoxMark extends StatelessWidget {
  const FoxMark({super.key, this.width = FoxSize.icon});

  /// Never under 24, as the mark always is.
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    return CustomPaint(
      size: Size(width, width * _height / _width),
      painter: _StillMarkPainter(
        // Ivory on a dark ground, as the logo is there.
        theme.brightness == Brightness.dark ? colors.pick : colors.action,
      ),
    );
  }
}

class _StillMarkPainter extends CustomPainter {
  const _StillMarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..scale(size.width / _width)
    ..drawPath(_shape, Paint()..color = color);

  @override
  bool shouldRepaint(_StillMarkPainter old) => old.color != color;
}

class _MarkPainter extends CustomPainter {
  _MarkPainter({
    required this.beat,
    required this.pulled,
    required this.still,
    required this.color,
  }) : super(repaint: beat);

  final Animation<double> beat;
  final double? pulled;
  final bool still;
  final Color color;

  /// How strong the mark is under what fills it.
  static const _faint = 0.3;

  /// The shares of a beat when it is full, and when it begins to fade.
  static const _full = 0.62;
  static const _fades = 0.74;
  static const _rise = Cubic(0.4, 0, 0.3, 1);

  /// How full the mark is, and how strong what fills it.
  (double, double) get _now {
    final t = beat.value;
    return switch (pulled) {
      final pulled? => (pulled.clamp(0, 1), 1),
      _ when still => (1, 0.1 + 0.9 * Curves.easeInOut.transform(t)),
      _ when t < _full => (_rise.transform(t / _full), 1),
      _ when t < _fades => (1, 1),
      _ => (1, 1 - Curves.easeIn.transform((t - _fades) / (1 - _fades))),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final (full, strength) = _now;
    canvas.scale(size.width / _width);
    canvas.drawPath(
      _shape,
      Paint()..color = color.withValues(alpha: color.a * _faint),
    );
    if (full == 0 || strength == 0) return;
    canvas
      ..clipRect(Rect.fromLTRB(0, _height * (1 - full), _width, _height))
      ..drawPath(
        _shape,
        Paint()..color = color.withValues(alpha: color.a * strength),
      );
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.pulled != pulled || old.still != still || old.color != color;
}

/// The frame of [foxMarkShape], which touches the drawing on every side.
const foxMarkSize = Size(_width, _height);

/// The fox mark as one shape, for a drawing that moves it.
Path get foxMarkShape => _shape;

const _width = 1253.0;
const _height = 1661.0;

final _shape = glyphPath(_data);

/// `docs/brand/logo/mark/mark-orange.svg`, moved to its frame's corner and
/// written as absolute commands.
const _data =
    'M 476.6 554.6 C 471.7 563.9 473.5 568.9 477 575.2 C 495 607 563.3 '
    '534.5 563.3 534.5 C 563.3 534.5 497.4 514.7 476.6 554.6 Z M 575.5 380 '
    'C 589.5 362.7 601.1 343.3 609.7 322.3 C 634.7 262.7 628.8 195.3 608.2 '
    '135.2 C 672 146.5 715.4 190.6 742.9 249.4 C 723.5 179 671.4 126.4 '
    '597.2 117.7 L 584.7 116.1 C 584.7 116.1 588.8 128.2 588.8 128.2 C '
    '610.7 189.2 621.2 256.5 601.5 319.5 C 595.3 340.4 586.1 360.5 575.5 '
    '380 Z M 1051.1 161.4 C 993.1 109.6 925.4 69.3 849.9 41.7 C 776.2 14.6 '
    '698.8 0.9 619.8 0.9 C 485.8 0.9 360 40.2 256.2 114.6 C 142.3 196.2 '
    '60.5 317.9 19.6 466.5 C -8.7 572.9 -5.5 681.2 28.6 771.7 C 31.1 778.8 '
    '33.9 787.1 37 795.2 C 71.5 888.1 129.2 996.9 209.3 1120.2 C 221.5 '
    '1111.7 239 1101.5 246.1 1095.4 C 268.9 1075.7 290.9 1058.1 315 1040.1 '
    'L 415.6 965.1 C 441.4 946 465.2 927.1 487.9 904.3 C 515.3 876.8 540.2 '
    '832.6 535.7 794.2 C 432.1 782.9 338.1 768.4 261.6 705.9 C 210.7 664.4 '
    '183.1 619.7 183.1 619.7 C 183.1 619.7 227.1 614.6 260.8 604 C 374.9 '
    '568 476.2 455.6 543.9 358.4 C 618.9 249.1 559 139.3 541.1 88.6 C 541 '
    '88.3 541 88.2 541 88.2 C 541 88.2 710.3 55.4 778.7 235.9 C 823 194.2 '
    '874.7 161.2 932 139.4 C 997.3 259.4 1014 396.1 978.6 529.9 C 944.4 '
    '487.9 916.6 449 877.8 418.1 C 866 409.1 854 400.9 841.7 393.4 C 919.1 '
    '470.1 981 561.8 1015.2 666.4 C 1019.4 679 1023 691.8 1026.2 704.6 C '
    '1054.7 819.4 1044.4 939.1 997.7 1049 C 986.7 1074.9 974.5 1099.9 960.5 '
    '1124.2 C 960.5 1124.2 960.4 1124.5 960.1 1125 C 955.3 1133.6 895.5 '
    '1244.9 821.2 1321.1 C 747.3 1396.8 669.9 1428.5 637.4 1529.2 C 627.1 '
    '1561 637.4 1588.9 645.3 1635.6 C 677.1 1596.6 733.8 1526.9 785.3 '
    '1463.7 C 814.7 1427.7 842.4 1393.8 862.8 1368.9 C 885 1341.9 893.2 '
    '1331.8 897.1 1327.9 L 896.6 1328.3 C 1055.1 1116.6 1162.2 937.3 1214.9 '
    '795.2 C 1217.6 788.2 1220.3 780.5 1223.3 771.7 C 1242.8 713.2 1251.7 '
    '667.3 1252.1 623 C 1249.2 435.6 1179.7 276 1051.1 161.4 Z M 271 618.2 '
    'C 252.7 624 231.9 628.2 216 631 C 227.4 645.4 245.4 666.1 269.2 686.6 '
    'C 239.9 643.8 269.7 619.2 271 618.2 Z M 596.4 772.2 C 597.7 775.9 '
    '649.3 928.4 479.2 1045.6 C 382.1 1112.6 315.2 1175.4 275.3 1217.5 C '
    '300.4 1253.4 327.2 1290.3 355.6 1328.3 L 355.2 1328.1 L 355.2 1328 L '
    '354.8 1327.8 L 355.1 1328.2 C 359.7 1332.8 370 1345.4 399.3 1381.3 C '
    '404.3 1387.5 409.6 1394 415.2 1400.8 C 420 1352.5 447.8 1284.3 530.9 '
    '1193.7 C 721.1 986.3 599.1 776.6 596.4 772.2 Z M 681.8 1086.5 C 681.8 '
    '1086.5 698.6 1234.7 574.9 1322.2 C 505.9 1370.9 476.1 1422.6 463.4 '
    '1460.4 C 473.5 1472.8 483.8 1485.5 494.1 1498.2 C 512.4 1520.8 530.7 '
    '1543.3 547.7 1564.3 C 565.6 1516 594.3 1462.7 640.4 1410.5 C 785.4 '
    '1246 681.8 1086.5 681.8 1086.5 Z M 909.1 196.1 C 931.1 242.8 947.6 '
    '291.5 962.1 341 C 963.2 285 947.2 229.5 922.1 179.8 L 918 171.8 L 910 '
    '175.4 C 870.2 193.5 833.2 219 804.5 252.2 C 832 235.5 859.6 219.3 '
    '888.6 205.5 C 895.4 202.2 902.2 199.1 909.1 196.1 Z';
