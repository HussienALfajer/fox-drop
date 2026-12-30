import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:core_maps/core_maps.dart';

import '../location/still_map.dart';

/// What the customer says of a pin far from the phone.
enum FarPin { send, change }

/// «هل أنت متأكد من العنوان؟» (CU §7.5), with both points on the map; null when
/// it was only closed.
Future<FarPin?> askFarPin(
  BuildContext context, {
  required GeoPoint pin,
  required GeoPoint phone,
  required double metres,
}) {
  final l10n = AppLocalizations.of(context);
  final distance = l10n.formatDistance(metres.round());
  return showFoxSheet<FarPin>(
    context,
    title: l10n.customerFarPinTitle,
    closeLabel: l10n.signInClose,
    fill: false,
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: _FarMap(pin: pin, phone: phone, distance: distance),
        ),
        const SizedBox(height: FoxSpace.md),
        Text(
          l10n.customerFarPinBody(distance),
          style: FoxType.body.copyWith(
            color: Theme.of(sheet).extension<FoxColors>()!.text2,
          ),
        ),
        const SizedBox(height: FoxSpace.lg),
        FoxButton(
          label: l10n.customerFarPinSend,
          onPressed: () => Navigator.of(sheet).pop(FarPin.send),
        ),
        const SizedBox(height: FoxSpace.sm),
        FoxButton(
          kind: FoxButtonKind.outline,
          label: l10n.customerChangeAddress,
          onPressed: () => Navigator.of(sheet).pop(FarPin.change),
        ),
      ],
    ),
  );
}

class _FarMap extends StatelessWidget {
  const _FarMap({
    required this.pin,
    required this.phone,
    required this.distance,
  });

  final GeoPoint pin;
  final GeoPoint phone;
  final String distance;

  static const _height = 140.0;

  /// Kept free around both points: for the pin, which stands on its own, and
  /// for the phone's dot. The dot north of the pin is the first from the top.
  static const _side = 56.0;
  static const _pinRoom = PlaceMap.tallPin + FoxSpace.xs;
  static const _dotRoom = 22.0;

  /// The least between the points that has room for the distance on their line.
  static const _apart = 150.0;
  static const _beside = 32.0;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(FoxRadius.md),
    child: LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, _height);
        final frame = MapFrame.both(
          pin,
          phone,
          size: size,
          free: Rect.fromLTRB(
            _side,
            phone.latitude > pin.latitude ? _dotRoom : _pinRoom,
            size.width - _side,
            _height - _dotRoom,
          ),
          closest: stillZoom,
        );
        final (a, b) = (frame.place(pin), frame.place(phone));
        final middle = (a + b) / 2;
        final on = (a.dx - b.dx).abs() >= _apart;
        return PlaceMap(
          frame: frame,
          pin: pin,
          phone: phone,
          child: Stack(
            children: [
              Positioned(
                left: on ? middle.dx : middle.dx + _beside,
                top: middle.dy,
                child: FractionalTranslation(
                  translation: Offset(on ? -0.5 : 0, -0.5),
                  child: MapPill(child: Text(distance)),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
