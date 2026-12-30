import 'dart:math' as math;

import 'package:core_auth/core_auth.dart';
import 'package:core_l10n/core_l10n.dart';
import 'package:core_maps/core_maps.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../account/addresses.dart';
import '../account/addresses_screen.dart';
import '../fox/fox_head.dart';
import '../home/parts.dart';
import '../home/place_panel.dart';
import '../location/delivery_point.dart';
import '../location/pin.dart';
import '../location/still_map.dart';
import 'checkout.dart';
import 'quote.dart';

/// Whether the order may go to the point as it is: one from the phone that is
/// worse than [accurateMetres] is set on the map first (CU §7.4).
bool isLoose(DeliveryPointState point) =>
    point is PointChecked &&
    point.addressId == null &&
    (point.accuracyMetres ?? 0) > accurateMetres;

/// Where the order goes (CU §7.3, §10.3 item 1), on its piece of the map: one
/// button, which the panel of places opens out of.
class AddressCard extends ConsumerWidget {
  const AddressCard({
    super.key,
    required this.panel,
    required this.onChosen,
    this.above = false,
  });

  final GlobalKey<PlacePanelOriginState> panel;

  /// Once another place is chosen in the panel.
  final VoidCallback onChosen;

  /// Whether the form of the place goes on under it.
  final bool above;

  static const _tall = 108.0;
  static const _low = 84.0;

  /// Where the pin's tip stands on the map, as a share of it from its top left.
  static const _pin = Offset(0.27, 0.58);

  /// How wide the ring of a loose position is at most, from its middle.
  static const _ring = 48.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(deliveryPointProvider);
    final place = _Place.of(
      l10n,
      state,
      ref.watch(savedAddressesProvider).value ?? const [],
    );
    final quote = ref.watch(quoteProvider);
    final arrival = state is PointChecked ? _arrival(l10n, quote) : null;
    final waits =
        state is PointLocating || state is PointChecked && quote.isLoading;
    final served =
        state is! PointChecked || state.coverage == PointCoverage.served;
    return PlacePanelOrigin(
      key: panel,
      radius: FoxRadius.lg,
      checkout: true,
      onChosen: onChosen,
      builder: (context, open) => _Card(
        place: place,
        state: state,
        arrival: served && !waits ? arrival : null,
        waits: served && waits,
        above: above,
        onPressed: open,
      ),
    );
  }

  static String? _arrival(AppLocalizations l10n, AsyncValue<CartQuote?> read) {
    final quote = read.hasError ? null : read.value?.quote;
    if (quote == null) return null;
    // A restaurant that does not deliver there never arrives.
    const elsewhere = {ProblemCode.notCovered, ProblemCode.outsideZones};
    if (quote.problems.any((problem) => elsewhere.contains(problem.code))) {
      return null;
    }
    return l10n.customerArrivesWithin(
      quote.estimate.fromMin,
      quote.estimate.toMin,
    );
  }
}

/// The words of a place.
class _Place {
  const _Place(this.name, {this.lines = const [], this.receives, this.of});

  factory _Place.of(
    AppLocalizations l10n,
    DeliveryPointState state,
    List<SavedAddress> saved,
  ) {
    switch (state) {
      case PointRestoring() || PointLocating():
        return _Place(l10n.customerPlaceSeeking);
      case PointUnset() || PointUnavailable():
        return _Place(l10n.customerPlaceUnknown);
      case PointChecked():
        final address = saved
            .where((address) => address.id == state.addressId)
            .firstOrNull;
        final zone = state.coverage == PointCoverage.outsideZones
            ? null
            : address?.neighbourhood ?? state.zoneName;
        final name = address == null ? state.addressName : nameOf(address);
        if (name == null) {
          return _Place(
            zone ?? l10n.customerOutsideZoneNow,
            lines: [
              state.accuracyMetres == null
                  ? l10n.customerPlaceFromMap
                  : l10n.customerHere,
            ],
          );
        }
        final join = l10n.customerPlaceJoin;
        return _Place(
          [addressNameText(l10n, name), ?zone].join(join),
          of: name,
          lines: [
            if (zone == null) l10n.customerOutsideZoneNow,
            if (address != null)
              [
                address.street,
                if (address.floor?.isNotEmpty ?? false) address.floor!,
                address.landmark,
              ].join(join),
          ],
          receives: switch ((address?.recipientName, address?.contactPhone)) {
            (final who?, final phone?) => _receives(l10n, who, _spaced(phone)),
            _ => null,
          },
        );
    }
  }

  final String name;
  final List<String> lines;

  /// Who receives it and their number, when that is another person.
  final (String, String)? receives;

  static (String, String) _receives(
    AppLocalizations l10n,
    String who,
    String number,
  ) {
    final line = l10n.customerRecipientLine(who, number);
    return (line.substring(0, line.indexOf(number)).trimRight(), number);
  }

  /// What a saved one is called.
  final AddressName? of;

  /// `+963 944 000 111`.
  static String _spaced(String e164) {
    final reading = foxReadPhone(e164, contactCountries.first);
    final code = foxCallingCode(reading.country);
    if (code == null || reading.e164 == null) return fromLeft(e164);
    return fromLeft('+$code ${reading.grouped}');
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.place,
    required this.state,
    required this.arrival,
    required this.waits,
    required this.above,
    required this.onPressed,
  });

  final _Place place;
  final DeliveryPointState state;
  final String? arrival;
  final bool waits;
  final bool above;
  final VoidCallback onPressed;

  static const _estimateAt = 10.0;
  static const _estimateGap = 6.0;
  static const _boneWidth = 84.0;
  static const _boneHeight = 14.0;
  static const _loader = 28.0;
  static const _large = 1.2;

  /// The icon stands beside the place's name, under «التوصيل إلى».
  static const _iconDrop = 20.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final short = shortPhone(context);
    // In a large text the word stands under the place and not beside it.
    final large = MediaQuery.textScalerOf(context).scale(1) > _large;
    final change = Text(
      l10n.customerPlaceChange,
      style: FoxType.label.copyWith(
        color: colors.text,
        decoration: TextDecoration.underline,
      ),
    );
    const corner = Radius.circular(FoxRadius.lg);
    final corners = BorderRadius.vertical(
      top: corner,
      bottom: above ? Radius.zero : corner,
    );
    return FoxPress(
      key: const Key('address-card'),
      radius: FoxRadius.lg,
      label: [
        l10n.customerDeliverTo,
        place.name,
        ...place.lines,
        if (place.receives case (final who, final number)) '$who $number',
        ?arrival,
        l10n.customerPlaceChange,
      ].join(l10n.customerPlaceJoin),
      onPressed: onPressed,
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: corners,
          border: Border.all(color: colors.line, width: FoxStroke.thin),
        ),
        decoration: BoxDecoration(color: colors.surface, borderRadius: corners),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, box) => _map(
                context,
                Size(
                  box.maxWidth,
                  short ? AddressCard._low : AddressCard._tall,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                FoxSpace.lg,
                short ? FoxSpace.sm : FoxSpace.md,
                FoxSpace.lg,
                short ? FoxSpace.md : FoxSpace.lg,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: FoxSpace.md,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: _iconDrop),
                      child: FoxIcon(
                        addressGlyph(place.of),
                        color: colors.text,
                      ),
                    ),
                    Expanded(
                      child: large
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: FoxSpace.xs,
                              children: [_words(l10n, colors), change],
                            )
                          : _words(l10n, colors),
                    ),
                    if (!large) Align(child: change),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _words(AppLocalizations l10n, FoxColors colors) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        l10n.customerDeliverTo,
        style: FoxType.caption.copyWith(color: colors.text2),
      ),
      Text(place.name, style: FoxType.strong.copyWith(color: colors.text)),
      for (final line in place.lines)
        Text(
          line,
          style: FoxType.label.copyWith(
            color: colors.text2,
            fontWeight: FoxType.book,
          ),
        ),
      if (place.receives case (final who, final number))
        Padding(
          padding: const EdgeInsets.only(top: FoxSpace.xs),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _estimateGap,
            children: [
              FoxIcon(FoxGlyph.user, size: FoxSize.iconSm, color: colors.text),
              Expanded(
                child: DefaultTextStyle.merge(
                  style: FoxType.label.copyWith(
                    color: colors.text,
                    fontWeight: FoxType.medium,
                  ),
                  // The number goes to the next line whole.
                  child: Wrap(
                    spacing: FoxSpace.xs,
                    children: [Text(who), Text(number)],
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );

  Widget _map(BuildContext context, Size size) {
    final seeks = state is PointRestoring || state is PointLocating;
    final loose = isLoose(state);
    final shown = shownPlace(state);
    final checked = shown is PointChecked ? shown : null;
    final accuracy = loose ? checked!.accuracyMetres! : null;
    MapFrame at(double zoom) => MapFrame.at(
      checked?.point ?? cityCentre,
      size: size,
      at: AddressCard._pin,
      zoom: zoom,
    );
    var frame = at(stillZoom);
    if (accuracy != null) {
      // Far enough to see all that the position may be.
      final ring = frame.length(accuracy);
      if (ring > AddressCard._ring) {
        frame = at(stillZoom - math.log(ring / AddressCard._ring) / math.ln2);
      }
    }
    final arrival = this.arrival;
    return PlaceMap(
      frame: frame,
      pin: seeks ? null : checked?.point,
      pinHeight: shortPhone(context) ? PlaceMap.lowPin : PlaceMap.tallPin,
      accuracyMetres: accuracy,
      dim: !seeks && checked == null,
      child: Stack(
        children: [
          if (seeks)
            Center(
              child: FoxLoader(
                label: AppLocalizations.of(context).customerPlaceLocating,
                width: _loader,
              ),
            ),
          if (arrival != null || waits)
            PositionedDirectional(
              top: _estimateAt,
              start: _estimateAt,
              child: MapPill(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: _estimateGap,
                  children: [
                    const FoxIcon(FoxGlyph.clock, size: FoxSize.iconSm),
                    if (arrival == null)
                      const FoxSkeleton(
                        child: FoxBone(width: _boneWidth, height: _boneHeight),
                      )
                    else
                      Text(arrival),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// What keeps the order from the place as it is, over its card: a position that
/// is not exact enough, or none.
class AddressTell extends StatelessWidget {
  const AddressTell({
    super.key,
    required this.point,
    required this.onRetry,
    required this.onChange,
    required this.onAdjust,
  });

  final DeliveryPointState point;
  final VoidCallback onRetry;
  final VoidCallback onChange;

  /// Sets the pin of a loose position on the map.
  final VoidCallback onAdjust;

  static const _gap = 10.0;

  static Widget _word(String word, Color color, VoidCallback onPressed) =>
      FoxPress(
        label: word,
        radius: FoxRadius.sm,
        onPressed: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: FoxSize.touch,
            minHeight: FoxSize.touch,
          ),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              word,
              style: FoxType.label.copyWith(
                color: color,
                decoration: TextDecoration.underline,
                decorationColor: color,
              ),
            ),
          ),
        ),
      );

  /// Whether there is something to say about [point].
  static bool says(DeliveryPointState point) =>
      isLoose(point) || point is PointUnavailable || point is PointUnset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final point = this.point;
    final loose = isLoose(point);
    final (title, line) = loose
        ? (
            l10n.customerAccuracy(
              l10n.formatDistance(
                (point as PointChecked).accuracyMetres!.round(),
              ),
            ),
            l10n.customerAccuracyWhat,
          )
        : point is PointUnavailable && point.failure == null
        ? (l10n.customerServerFailed, l10n.customerServerFailedLine)
        : (l10n.customerPlaceLost, l10n.customerPlaceLostWhat);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.md,
          vertical: _gap,
        ),
        decoration: BoxDecoration(
          color: colors.warnGround,
          borderRadius: BorderRadius.circular(FoxRadius.lg),
        ),
        child: Row(
          spacing: _gap,
          children: [
            SizedBox.square(
              dimension: FoxSize.touch,
              child: FoxHead(
                loose ? FoxFace.smile : FoxFace.sorry,
                size: FoxSize.touch,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: FoxType.strong.copyWith(color: colors.warn),
                  ),
                  Text(
                    line,
                    style: FoxType.label.copyWith(
                      color: colors.warn,
                      fontWeight: FoxType.book,
                    ),
                  ),
                  if (loose)
                    _word(l10n.customerAdjustPin, colors.warn, onAdjust)
                  else
                    Wrap(
                      spacing: FoxSpace.xl,
                      children: [
                        _word(l10n.customerRetry, colors.warn, onRetry),
                        _word(
                          l10n.customerChangeAddress,
                          colors.warn,
                          onChange,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
