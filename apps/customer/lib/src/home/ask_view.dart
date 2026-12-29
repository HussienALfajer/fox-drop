import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../browsing/browsing.dart';
import '../checkout/checkout.dart';
import '../fox/fox.dart';
import '../fox/fox_scene.dart';
import '../location/delivery_point.dart';
import '../location/position.dart';
import '../opening_ride/ride_spots.dart';
import '../router.dart';
import '../scenery/scenery.dart';
import '../scenery/scenery_card.dart';
import 'parts.dart';
import 'place.dart';
import 'place_panel.dart';

/// «أين نوصل طلبك؟» and every answer that needs something from the customer
/// (CU §7.1, §7.2): the fox, what it is, one main button and one beside it.
class AskView extends ConsumerStatefulWidget {
  const AskView({super.key, required this.asks, required this.top});

  final HomeAsks asks;

  /// The height taken at the top, where the place stands over the scenery.
  final double top;

  @override
  ConsumerState<AskView> createState() => _AskViewState();
}

class _AskViewState extends ConsumerState<AskView> {
  /// The sky never gives the card more than what is over this.
  static const _sky = 200.0;
  static const _shortSky = 150.0;

  final _setting = PhoneSetting();

  /// One for each question: the one that leaves shows beside the next.
  final _addresses = {
    for (final ask in Ask.values) ask: GlobalKey<PlacePanelOriginState>(),
  };

  DeliveryPointController get _point =>
      ref.read(deliveryPointProvider.notifier);

  /// The router, while a sign-in that began here is awaited.
  GoRouter? _waitsOn;

  @override
  void dispose() {
    _stopWaiting();
    _setting.dispose();
    super.dispose();
  }

  void _here() => unawaited(_point.useCurrentLocation());

  /// The restaurants may take this view's place under the map, when the
  /// phone's position arrives meanwhile: the pin counts all the same.
  Future<void> _map() async {
    final point = _point;
    final chosen = await choosePointOnMap(
      context,
      ref.read(deliveryPointProvider),
    );
    if (chosen != null) await point.usePin(chosen);
  }

  void _openSetting(PositionFailure failure) => unawaited(
    _setting.open(ref.read(positionSourceProvider), failure, _here),
  );

  /// They sign in to choose from their addresses: that is what they meet when
  /// they are back. The router renews what it was asked for when the session
  /// starts, so the answer of the push itself never comes.
  void _signIn() {
    final router = GoRouter.of(context);
    _stopWaiting();
    _waitsOn = router..routerDelegate.addListener(_moved);
    unawaited(router.push<void>(signInFrom('/')));
  }

  void _stopWaiting() {
    _waitsOn?.routerDelegate.removeListener(_moved);
    _waitsOn = null;
  }

  /// Looked at when the screen on top changes, and when the addresses come.
  void _moved() {
    final router = _waitsOn;
    // Something may be over the question still, such as the terms.
    if (router == null || placeOnTop(router) != '/') return;
    final saved = ref.read(savedAddressesProvider);
    final none = !saved.isLoading && (saved.value?.isEmpty ?? false);
    if (!ref.read(signedInProvider) || none) return _stopWaiting();
    if (!ref.read(hasAddressesProvider)) return;
    _stopWaiting();
    // Its button is there once this frame is built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _addresses[widget.asks.ask]!.currentState?.open();
    });
    setState(() {});
  }

  FoxScene get _scene => switch (widget.asks.ask) {
    Ask.first => FoxScene.locate,
    Ask.denied ||
    Ask.blocked ||
    Ask.serviceOff ||
    Ask.noPosition => FoxScene.locationOff,
    Ask.noAnswer || Ask.noHome => FoxScene.offline,
    Ask.outside when widget.asks.vote == PointVote.sent => FoxScene.zoneVoted,
    Ask.outside => FoxScene.outsideZone,
    Ask.noRestaurants => FoxScene.noRestaurants,
  };

  Widget _hereButton(
    AppLocalizations l10n, {
    String? label,
    FoxGlyph? glyph = FoxGlyph.locate,
    bool main = true,
    AskWay way = AskWay.here,
    VoidCallback? onPressed,
  }) => FoxButton(
    key: const Key('ask-here'),
    kind: main ? FoxButtonKind.main : FoxButtonKind.outline,
    glyph: glyph,
    label: label ?? l10n.customerUseMyLocation,
    busyLabel: widget.asks.busy == way ? l10n.customerPlaceLocating : null,
    onPressed: widget.asks.busy == null ? onPressed ?? _here : null,
  );

  /// It does not wait for the phone, which may take its time to answer.
  Widget _mapButton(AppLocalizations l10n, {bool main = false}) => FoxButton(
    key: const Key('ask-map'),
    kind: main ? FoxButtonKind.main : FoxButtonKind.outline,
    glyph: FoxGlyph.pin,
    label: l10n.customerChooseOnMap,
    busyLabel: widget.asks.busy == AskWay.map
        ? l10n.customerPlaceChecking
        : null,
    onPressed: widget.asks.busy == null || widget.asks.busy == AskWay.here
        ? () => unawaited(_map())
        : null,
  );

  Widget _addressesButton(AppLocalizations l10n, {bool main = false}) =>
      PlacePanelOrigin(
        key: _addresses[widget.asks.ask],
        builder: (context, open) => FoxButton(
          key: const Key('ask-addresses'),
          kind: main ? FoxButtonKind.main : FoxButtonKind.outline,
          glyph: FoxGlyph.pin,
          label: l10n.customerPickAddress,
          onPressed: open,
        ),
      );

  /// The vote, or the thanks for it; what went wrong with it is under it.
  List<Widget> _vote(AppLocalizations l10n, {required bool main}) => [
    if (widget.asks.vote == PointVote.sent)
      _Thanks(l10n.customerVoteThanks)
    else
      FoxButton(
        key: const Key('ask-vote'),
        kind: main ? FoxButtonKind.main : FoxButtonKind.outline,
        label: l10n.customerVote,
        busyLabel: widget.asks.vote == PointVote.sending
            ? l10n.customerVoteSending
            : null,
        onPressed: widget.asks.busy == null
            ? () => unawaited(_point.vote())
            : null,
      ),
    if (widget.asks.vote == PointVote.failed) BadNote(l10n.customerVoteFailed),
  ];

  /// The title, the line and the buttons, as drawn (`own`: the customer has
  /// addresses to choose from).
  (String, String, List<Widget>) _content(AppLocalizations l10n, bool own) {
    Widget other() => own ? _addressesButton(l10n) : _mapButton(l10n);
    return switch (widget.asks.ask) {
      Ask.first => (
        l10n.customerWhereToDeliver,
        l10n.customerWhereToDeliverLine,
        [_hereButton(l10n), other()],
      ),
      Ask.denied => (
        l10n.customerLocationDenied,
        l10n.customerLocationDeniedLine,
        [
          _mapButton(l10n, main: true),
          _hereButton(
            l10n,
            main: false,
            glyph: FoxGlyph.refresh,
            label: l10n.customerRetry,
          ),
          if (own) _addressesButton(l10n),
        ],
      ),
      Ask.blocked => (
        l10n.customerLocationDenied,
        l10n.customerLocationDeniedLine,
        [
          _mapButton(l10n, main: true),
          _hereButton(
            l10n,
            main: false,
            // The sign of «استخدم موقعي الحالي» would promise the position.
            glyph: null,
            label: l10n.customerOpenAppSettings,
            onPressed: () => _openSetting(PositionFailure.blocked),
          ),
          if (own) _addressesButton(l10n),
        ],
      ),
      Ask.serviceOff => (
        l10n.customerLocationServiceOff,
        l10n.customerLocationServiceOffLine,
        [
          _hereButton(
            l10n,
            label: l10n.customerLocationServiceOn,
            onPressed: () => _openSetting(PositionFailure.serviceOff),
          ),
          other(),
        ],
      ),
      Ask.noPosition => (
        l10n.customerLocationFailedTitle,
        l10n.customerLocationFailedLine,
        [
          _hereButton(l10n, glyph: FoxGlyph.refresh, label: l10n.customerRetry),
          other(),
        ],
      ),
      Ask.noAnswer => (
        l10n.customerServerFailed,
        l10n.customerServerFailedLine,
        [
          _hereButton(
            l10n,
            glyph: FoxGlyph.refresh,
            label: l10n.customerRetry,
            way: AskWay.reload,
            onPressed: () => unawaited(_point.retry()),
          ),
        ],
      ),
      Ask.noHome => (
        l10n.customerRestaurantsFailed,
        l10n.customerRestaurantsFailedLine,
        [
          FoxButton(
            key: const Key('ask-reload'),
            glyph: FoxGlyph.refresh,
            label: l10n.customerRetry,
            busyLabel: widget.asks.busy == AskWay.reload
                ? l10n.customerRestaurantsLoading
                : null,
            onPressed: () => ref.invalidate(homeProvider),
          ),
        ],
      ),
      Ask.outside => (
        l10n.customerComingSoon,
        l10n.customerOutsideLine,
        own
            ? [_addressesButton(l10n, main: true), ..._vote(l10n, main: false)]
            : [..._vote(l10n, main: true), _mapButton(l10n)],
      ),
      Ask.noRestaurants => (
        l10n.customerNoRestaurantsHere,
        own
            ? l10n.customerNoRestaurantsTryAddress
            : l10n.customerNoRestaurantsTryPlace,
        [
          if (own)
            _addressesButton(l10n, main: true)
          else
            _mapButton(l10n, main: true),
        ],
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final short = shortPhone(context);
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.1;
    final ask = widget.asks.ask;
    ref.listen(savedAddressesProvider, (_, _) => _moved());
    final (title, line, buttons) = _content(
      l10n,
      ref.watch(hasAddressesProvider),
    );
    // Without the server, a sign-in helps nobody.
    final guest =
        !ref.watch(signedInProvider) &&
        ask != Ask.noAnswer &&
        ask != Ask.noHome;
    return UnderRide(
      color: colors.tintSky,
      child: LayoutBuilder(
        builder: (context, box) => Column(
          children: [
            Expanded(
              child: SignInScenery(
                room: SceneryRoom.place,
                small: short,
                bar: widget.top,
                wideBar: true,
                fox: Fox(scene: _scene),
              ),
            ),
            SceneryCard(
              most: box.maxHeight - (short ? _shortSky : _sky),
              small: short,
              child: Column(
                key: ValueKey(ask),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: short ? FoxSpace.sm : FoxSpace.md,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: FoxSpace.xs,
                    children: [
                      Semantics(
                        header: true,
                        liveRegion: ask != Ask.first,
                        child: EvenTitle(
                          title,
                          style: FoxType.heading.copyWith(color: colors.text),
                        ),
                      ),
                      Text(
                        // On a short phone with large text, what went wrong
                        // with the vote takes the second half's place.
                        short && large && widget.asks.vote == PointVote.failed
                            ? l10n.customerOutsideShort
                            : line,
                        style: FoxType.body.copyWith(color: colors.text2),
                      ),
                    ],
                  ),
                  ...buttons,
                  if (guest)
                    SignInLine(
                      text: ask == Ask.first
                          ? l10n.customerHaveAccount
                          : l10n.customerHaveSavedAddress,
                      onSignIn: _signIn,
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

/// «شكراً، وصلنا صوتك», in the place of the button that sent it.
class _Thanks extends StatelessWidget {
  const _Thanks(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: FoxSize.main),
        padding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.xl,
          vertical: FoxSpace.sm,
        ),
        decoration: BoxDecoration(
          color: colors.okGround,
          borderRadius: BorderRadius.circular(FoxRadius.full),
        ),
        child: Row(
          spacing: FoxSpace.md,
          children: [
            FoxIcon(FoxGlyph.check, color: colors.ok),
            Expanded(
              child: Text(
                text,
                style: FoxType.strong.copyWith(color: colors.ok),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
