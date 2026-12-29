import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox_scene.dart';
import '../home/opening.dart';
import '../home/parts.dart';
import '../home/place_panel.dart';
import '../item/item_photo.dart' show rowPhotoSide;
import 'category_tabs.dart';
import 'header.dart';
import 'top_bar.dart';

/// The places of the page while it is read (CU §4.5), as high as what comes.
class RestaurantBones extends StatelessWidget {
  const RestaurantBones({super.key});

  static const _loader = 32.0;

  // The parts' heights with a common restaurant.
  static const _band = 98.0;
  static const _shortBand = 90.0;
  static const _rule = 18.0;
  static const _ruleGap = 6.0;
  static const _pills = [155.0, 122.0];
  static const _tabs = [74.0, 110.0, 80.0];
  static const _price = 70.0;
  static const _rows = 4;

  @override
  Widget build(BuildContext context) {
    final cover = coverHeight(context);
    final logo = logoSize(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Stack(
      children: [
        FoxSkeleton(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Stack(
              children: [
                FoxBone(height: cover, radius: 0),
                Padding(
                  padding: EdgeInsets.only(top: cover - coverOverlap),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.canvas,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(FoxRadius.xl),
                      ),
                    ),
                    child: _page(context),
                  ),
                ),
                PositionedDirectional(
                  top:
                      cover -
                      coverOverlap +
                      headSpace(context).top -
                      logo.over -
                      logoRing,
                  start: FoxSpace.lg - logoRing,
                  child: Container(
                    key: const Key('bone-logo'),
                    padding: const EdgeInsets.all(logoRing),
                    decoration: BoxDecoration(
                      color: colors.canvas,
                      shape: BoxShape.circle,
                    ),
                    child: TravelsTo(
                      under: PageBar.heightOf(context),
                      child: FoxBone(
                        width: logo.side,
                        height: logo.side,
                        radius: FoxRadius.full,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: cover - coverOverlap,
          child: Center(
            child: FoxLoader(
              label: AppLocalizations.of(context).customerMenuLoading,
              width: _loader,
            ),
          ),
        ),
      ],
    );
  }

  Widget _page(BuildContext context) {
    final logo = logoSize(context);
    final space = headSpace(context);
    final short = shortPhone(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            FoxSpace.lg,
            space.top,
            FoxSpace.lg,
            FoxSpace.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: space.gap,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: FoxSpace.md,
                children: [
                  // The rest of the logo is over the cover.
                  SizedBox(width: logo.side, height: logo.side - logo.over),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: FoxSpace.sm,
                      children: [
                        _Part(
                          0.7,
                          height:
                              lineHeight(
                                context,
                                short ? FoxType.heading : FoxType.title,
                              ) -
                              FoxSpace.sm,
                        ),
                        _Part(0.45, height: lineHeight(context, FoxType.label)),
                      ],
                    ),
                  ),
                ],
              ),
              FoxBone(height: short ? _shortBand : _band, radius: FoxRadius.lg),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: _ruleGap,
                children: [
                  _Part(0.45, height: _rule),
                  _Part(0.68, height: _rule),
                ],
              ),
              SizedBox(height: FoxSize.touch, child: _round(_pills)),
            ],
          ),
        ),
        SizedBox(
          key: const Key('bone-tabs'),
          height: CategoryTabs.heightOf(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
            child: Center(child: _round(_tabs)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: FoxSpace.lg),
          child: Column(children: List.filled(_rows, const _RowBone())),
        ),
      ],
    );
  }

  static Widget _round(List<double> widths) => Row(
    spacing: FoxSpace.sm,
    children: [
      for (final width in widths)
        FoxBone(width: width, height: headPill, radius: FoxRadius.full),
    ],
  );
}

/// A bone over a part of the width.
class _Part extends StatelessWidget {
  const _Part(this.part, {required this.height});

  final double part;
  final double height;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: part,
    alignment: AlignmentDirectional.centerStart,
    child: FoxBone(height: height),
  );
}

class _RowBone extends StatelessWidget {
  const _RowBone();

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: FoxSpace.lg),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: FoxSpace.md,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _gap,
            children: [
              _Part(0.55, height: FoxSpace.xl),
              _Part(0.9, height: RestaurantBones._rule),
              FoxBone(
                width: RestaurantBones._price,
                height: RestaurantBones._rule,
              ),
            ],
          ),
        ),
        FoxBone(
          width: rowPhotoSide,
          height: rowPhotoSide,
          radius: FoxRadius.md,
        ),
      ],
    ),
  );
}

/// What stands in place of the page, under its bar.
enum InsteadOfPage {
  /// It did not come, and nothing is kept.
  failed,

  /// Customers do not see it any more.
  gone,

  /// No delivery place is chosen.
  noPlace,

  /// The chosen place is outside every zone.
  outside,

  /// No restaurant delivers to the chosen place.
  noRestaurants,
}

/// The fox says why there is no page, with the way on.
class RestaurantInstead extends StatelessWidget {
  const RestaurantInstead({
    super.key,
    required this.why,
    required this.onRetry,
    required this.onBrowse,
  });

  final InsteadOfPage why;
  final VoidCallback onRetry;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(top: PageBar.heightOf(context)),
      child: switch (why) {
        InsteadOfPage.failed => EmptyView(
          scene: FoxScene.offline,
          title: l10n.customerMenuFailed,
          line: l10n.customerMenuFailedLine,
          action: l10n.customerRetry,
          glyph: FoxGlyph.refresh,
          onAction: onRetry,
        ),
        InsteadOfPage.gone => EmptyView(
          scene: FoxScene.gone,
          title: l10n.customerRestaurantUnavailable,
          line: l10n.customerRestaurantGoneLine,
          action: l10n.customerBrowseRestaurants,
          onAction: onBrowse,
        ),
        InsteadOfPage.noPlace => const PlaceInstead(outside: false),
        InsteadOfPage.outside => const PlaceInstead(outside: true),
        InsteadOfPage.noRestaurants => EmptyView(
          scene: FoxScene.noRestaurants,
          title: l10n.customerNoRestaurantsHere,
          line: l10n.customerNoRestaurantsTryPlace,
          button: _placeButton(l10n.customerChangeAddress),
        ),
      },
    );
  }
}

Widget _placeButton(String label) => PlacePanelOrigin(
  builder: (context, open) =>
      FoxButton(glyph: FoxGlyph.pin, label: label, onPressed: open),
);

/// In place of a menu that cannot be read: no place is chosen, or it is
/// [outside] every zone. The menu comes by itself once there is one.
class PlaceInstead extends StatelessWidget {
  const PlaceInstead({super.key, required this.outside});

  final bool outside;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return outside
        ? EmptyView(
            scene: FoxScene.outsideZone,
            title: l10n.customerOutsideZoneNow,
            line: l10n.customerOutsideShort,
            button: _placeButton(l10n.customerChangeAddress),
          )
        : EmptyView(
            scene: FoxScene.locate,
            title: l10n.customerWhereToDeliver,
            line: l10n.customerRestaurantNoPlaceLine,
            button: _placeButton(l10n.customerSetPlace),
          );
  }
}
