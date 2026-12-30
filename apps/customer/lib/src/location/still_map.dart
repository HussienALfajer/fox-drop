import 'dart:math' as math;

import 'package:core_maps/core_maps.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../home/parts.dart';

/// The map that does not move (`packages/core_maps`); tests draw a fake.
final stillMapProvider = Provider<StillMapBuilder>(
  (ref) => maplibreStillMap(mapStyleUrl(apiBaseUrl(), debug: kDebugMode)),
);

/// How close the piece of the map over an address is: a few streets.
const stillZoom = 16.0;

/// A piece of the map with a pin on it, and the credit its data asks for.
class PlaceMap extends ConsumerWidget {
  const PlaceMap({
    super.key,
    required this.frame,
    this.pin,
    this.pinHeight = tallPin,
    this.accuracyMetres,
    this.phone,
    this.dim = false,
    this.child,
  });

  final MapFrame frame;
  final GeoPoint? pin;
  final double pinHeight;

  /// How far from [pin] the phone may be, as a ring around it.
  final double? accuracyMetres;

  /// Where the phone is, with a line from [pin].
  final GeoPoint? phone;

  /// Whether it shows no place in particular.
  final bool dim;

  /// Over all of it.
  final Widget? child;

  static const tallPin = 50.0;
  static const lowPin = 42.0;

  /// The tiles have one look, a light one: by night what is light in them takes
  /// the ground's colour, and what is dark the text's.
  static ColorFilter _night(Color ground, Color ink) {
    List<double> row(double g, double i) => [
      0.2126 * (g - i),
      0.7152 * (g - i),
      0.0722 * (g - i),
      0,
      i * 255,
    ];
    return ColorFilter.matrix([
      ...row(ground.r, ink.r),
      ...row(ground.g, ink.g),
      ...row(ground.b, ink.b),
      ...const [0, 0, 0, 1, 0],
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final at = pin == null ? null : frame.place(pin!);
    return SizedBox.fromSize(
      size: frame.size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ref.watch(stillMapProvider)(
            frame: frame,
            ground: colors.sunken,
            filter: theme.brightness == Brightness.dark
                ? _night(colors.canvas, colors.text)
                : null,
          ),
          if (dim) ColoredBox(color: colors.surface.withValues(alpha: 0.5)),
          CustomPaint(
            painter: _MarksPainter(
              pin: at,
              pinHeight: pinHeight,
              ring: switch (accuracyMetres) {
                final metres? => frame.length(metres),
                null => null,
              },
              phone: phone == null ? null : frame.place(phone!),
              colors: colors,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.bottomStart,
            child: Container(
              margin: const EdgeInsets.symmetric(
                horizontal: FoxSpace.sm,
                vertical: FoxSpace.xs,
              ),
              padding: const EdgeInsets.symmetric(horizontal: FoxSpace.xs),
              decoration: BoxDecoration(
                color: colors.surface.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(FoxSpace.xs),
              ),
              child: Text(
                fromLeft('© OpenStreetMap'),
                style: FoxType.caption.copyWith(color: colors.text),
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

/// A few words on a piece of the map.
class MapPill extends StatelessWidget {
  const MapPill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      constraints: const BoxConstraints(minHeight: FoxSize.chip),
      padding: const EdgeInsets.symmetric(horizontal: FoxSpace.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(FoxRadius.full),
        border: Border.all(color: colors.line, width: FoxStroke.thin),
      ),
      child: DefaultTextStyle(
        style: FoxType.label.copyWith(
          color: colors.text,
          fontWeight: FoxType.bold,
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: child),
      ),
    );
  }
}

class _MarksPainter extends CustomPainter {
  const _MarksPainter({
    required this.pin,
    required this.pinHeight,
    required this.ring,
    required this.phone,
    required this.colors,
  });

  final Offset? pin;
  final double pinHeight;
  final double? ring;
  final Offset? phone;
  final FoxColors colors;

  static const _shadowWidth = 12.0;
  static const _shadowHeight = 5.0;
  static const _line = 2.5;
  static const _dot = 2.0;
  static const _gap = 7.0;
  static const _phone = 6.0;
  static const _phoneEdge = 4.0;
  static const _phoneAround = 17.0;

  @override
  void paint(Canvas canvas, Size size) {
    final pin = this.pin;
    if (pin == null) return;
    canvas.clipRect(Offset.zero & size);
    if (ring case final ring?) {
      canvas
        ..drawCircle(
          pin,
          ring,
          Paint()..color = colors.warn.withValues(alpha: 0.16),
        )
        ..drawCircle(
          pin,
          ring,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = FoxStroke.icon
            ..color = colors.warn,
        );
    }
    if (phone case final phone?) {
      _dots(canvas, pin, phone);
      canvas
        ..drawCircle(
          phone,
          _phoneAround,
          Paint()..color = colors.pick.withValues(alpha: 0.2),
        )
        ..drawCircle(
          phone,
          _phone + _phoneEdge,
          Paint()..color = colors.surface,
        )
        ..drawCircle(phone, _phone, Paint()..color = colors.pick);
    }
    canvas.drawOval(
      Rect.fromCenter(center: pin, width: _shadowWidth, height: _shadowHeight),
      Paint()..color = colors.text.withValues(alpha: 0.28),
    );
    final scale = pinHeight / foxMarkSize.height;
    canvas
      ..save()
      ..translate(pin.dx - foxMarkSize.width * scale / 2, pin.dy - pinHeight)
      ..scale(scale)
      // The fox is ivory by night too, as on the app's icon.
      ..drawPath(_pinShape, Paint()..color = FoxColors.day.canvas)
      ..drawPath(foxMarkShape, Paint()..color = colors.action)
      ..restore();
  }

  void _dots(Canvas canvas, Offset from, Offset to) {
    final way = to - from;
    final length = way.distance;
    if (length == 0) return;
    final paint = Paint()
      ..color = colors.text
      ..strokeWidth = _line
      ..strokeCap = StrokeCap.round;
    for (var at = 0.0; at < length; at += _dot + _gap) {
      canvas.drawLine(
        from + way * (at / length),
        from + way * (math.min(at + _dot, length) / length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_MarksPainter old) =>
      old.pin != pin ||
      old.pinHeight != pinHeight ||
      old.ring != ring ||
      old.phone != phone ||
      old.colors != colors;
}

/// The mark's outline, filled, in the frame of [foxMarkShape].
final _pinShape = glyphPath(
  'M 1051.1 161.4 C 993.1 109.6 925.4 69.3 849.9 41.7 C 776.2 14.6 698.8 0.9 '
  '619.8 0.9 C 485.8 0.9 360 40.2 256.2 114.6 C 142.3 196.2 60.5 317.9 19.6 '
  '466.5 C -8.7 572.9 -5.5 681.2 28.6 771.7 C 31.1 778.8 33.9 787.1 37 795.2 '
  'C 71.5 888.1 129.2 996.9 209.3 1120.2 L 275.3 1217.5 L 355.2 1328.1 '
  'L 415.2 1400.8 L 547.7 1564.3 L 626 1661 L 645.3 1635.6 '
  'C 677.1 1596.6 733.8 1526.9 785.3 1463.7 C 814.7 1427.7 842.4 1393.8 862.8 '
  '1368.9 C 885 1341.9 893.2 1331.8 897.1 1327.9 C 1055.1 1116.6 1162.2 937.3 '
  '1214.9 795.2 C 1217.6 788.2 1220.3 780.5 1223.3 771.7 C 1242.8 713.2 1251.7 '
  '667.3 1252.1 623 C 1249.2 435.6 1179.7 276 1051.1 161.4 Z',
);
