import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../drawn_at.dart';
import '../fox/fox.dart';
import '../fox/fox_scene.dart';
import '../opening_ride/ride.dart';
import '../opening_ride/ride_spots.dart';

/// The system's bars over the sky and the card: their icons go against the
/// theme's own light.
///
/// [under] is what is at the bottom of the screen, the card when null.
SystemUiOverlayStyle sceneryBars(ThemeData theme, {Color? under}) {
  final colors = theme.extension<FoxColors>()!;
  final icons = theme.brightness == Brightness.dark
      ? Brightness.light
      : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: colors.tintSky.withValues(alpha: 0),
    statusBarIconBrightness: icons,
    statusBarBrightness: theme.brightness,
    systemNavigationBarColor: under ?? colors.surface,
    systemNavigationBarIconBrightness: icons,
  );
}

/// How much room the drawing may take: beside the keyboard, with it closed, at
/// the end, when he stands alone, or over a question of the home.
enum SceneryRoom {
  keyboard(fox: 250, sun: 236, smallFox: 190, smallSun: 170),
  open(fox: 300, sun: 290, smallFox: 240, smallSun: 210),

  /// Over a question about the place, on the home.
  place(fox: 310, sun: 290, smallFox: 230, smallSun: 216),
  end(fox: 340, sun: 290, smallFox: 240, smallSun: 210),

  /// At the head of an order that was sent.
  sent(fox: 330, sun: 310, smallFox: 270, smallSun: 250);

  const SceneryRoom({
    required double fox,
    required double sun,
    required double smallFox,
    required double smallSun,
  }) : _fox = fox,
       _sun = sun,
       _smallFox = smallFox,
       _smallSun = smallSun;

  final double _fox;
  final double _sun;
  final double _smallFox;
  final double _smallSun;

  double fox({required bool small}) => small ? _smallFox : _fox;
  double sun({required bool small}) => small ? _smallSun : _sun;
}

/// The sky, the sun, the town and the fox over the card. He takes the height
/// the card and the keyboard leave, and never stands under what is at the top.
class SignInScenery extends StatelessWidget {
  const SignInScenery({
    super.key,
    required this.room,
    required this.small,
    required this.bar,
    required this.wideBar,
    required this.fox,
  });

  final SceneryRoom room;

  /// A short phone: less sky, and nothing in it.
  final bool small;

  /// The height the top of the screen takes, with the system's own bar.
  final double bar;

  /// Something stands in the middle of the top, not in its corner alone.
  final bool wideBar;
  final Widget fox;

  /// How large he is in a scenery of [height].
  static double foxSize(
    BuildContext context, {
    required double most,
    required double height,
    required double width,
    required double bar,
    required bool wideBar,
  }) {
    final under = height - bar;
    // Beside the closing button he may stand as high as it does.
    const corner = 2 * (FoxSpace.lg + FoxSize.touch + FoxSpace.sm);
    final beside = math.min(
      height - MediaQuery.paddingOf(context).top - FoxSpace.sm,
      width - corner,
    );
    return math.min(
      most,
      math.max(0.0, wideBar ? under : math.max(under, beside)),
    );
  }

  /// Under the edge of the ground he stands on, which the card covers.
  static const foxSinks = FoxSpace.sm;

  /// Below this he is a speck: only the town stays.
  static const _least = 56.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final night = theme.brightness == Brightness.dark;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: room.fox(small: small)),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : FoxMotion.close,
      curve: FoxMotion.out,
      child: fox,
      builder: (context, most, fox) => LayoutBuilder(
        builder: (context, box) {
          final size = foxSize(
            context,
            most: most,
            height: box.maxHeight,
            width: box.maxWidth,
            bar: bar,
            wideBar: wideBar,
          );
          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              RideSpot(
                at: RideSpots.sky,
                child: CustomPaint(
                  painter: _Land(
                    ride: RideScope.maybeOf(context),
                    colors: colors,
                    night: night,
                    bare: small,
                    top: MediaQuery.paddingOf(context).top,
                    sun: math.min(size, room.sun(small: small)),
                    lift: size * 0.12,
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                bottom: -foxSinks,
                child: Center(
                  heightFactor: 1,
                  child: SizedBox.square(
                    dimension: size,
                    // smooth: all or nothing, which takes no layer.
                    child: Opacity(
                      opacity: size < _least ? 0 : 1,
                      child: RidePin(child: fox!),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The sky and the town over the home's content, with him at their end
/// («الرئيسية», CU §8.1): the fox of the hour, or of what the home has to say.
class HomeSky extends StatelessWidget {
  const HomeSky({super.key, required this.scene, required this.small});

  final FoxScene scene;

  /// A short phone: a smaller fox.
  final bool small;

  static const _fox = 112.0;
  static const _smallFox = 78.0;
  static const _side = 14.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final size = small ? _smallFox : _fox;
    return UnderRide(
      color: colors.tintSky,
      child: LayoutBuilder(
        builder: (context, box) {
          final left = Directionality.of(context) == TextDirection.rtl
              ? _side
              : box.maxWidth - _side - size;
          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              RideSpot(
                at: RideSpots.sky,
                child: CustomPaint(
                  painter: _Land(
                    ride: RideScope.maybeOf(context),
                    colors: colors,
                    night: theme.brightness == Brightness.dark,
                    bare: true,
                    top: 0,
                    sun: size * 0.94,
                    sunAt: left + size / 2,
                    lift: size * 0.1 - townSinks,
                  ),
                ),
              ),
              Positioned(
                left: left,
                // The page covers the edge of the ground he stands on.
                bottom: -townSinks,
                width: size,
                height: size,
                child: RideFigure(
                  child: DrawnAt(
                    part: Fox.partAt(size),
                    child: Fox(scene: scene),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The fox of the hour, by the city's clock whatever the phone's is.
FoxScene foxOfTheHour(DateTime now) =>
    switch (now.toUtc().add(cityUtcOffset).hour) {
      >= 5 && < 11 => FoxScene.morning,
      >= 11 && < 16 => FoxScene.noon,
      >= 16 && < 19 => FoxScene.evening,
      _ => FoxScene.night,
    };

/// How long until the city's hour changes.
Duration untilNextHour(DateTime now) =>
    const Duration(hours: 1) -
    Duration(
      minutes: now.minute,
      seconds: now.second,
      milliseconds: now.millisecond,
    );

/// The town in one [color], from its own corner.
void paintTown(Canvas canvas, Color color) => _Land._paintTown(canvas, color);

/// The town is drawn this high, and repeats after this width.
const townWidth = 780.0;
const townHeight = 150.0;

/// Its ground is a little under the edge of the card.
const townSinks = 6.0;

/// All that stands still: a sun behind him by day or a moon by night, clouds
/// or stars, and a small flat-roofed town in one colour at three strengths.
class _Land extends CustomPainter {
  _Land({
    required this.ride,
    required this.colors,
    required this.night,
    required this.bare,
    required this.top,
    required this.sun,
    required this.lift,
    this.sunAt,
  }) : super(repaint: ride);

  /// While the opening scene is under the home it has the sky and the town, and
  /// the sun comes up with the fox.
  final Ride? ride;
  final FoxColors colors;
  final bool night;
  final bool bare;
  final double top;
  final double sun;
  final double lift;

  /// Where the sun's middle is from the left; the middle of the sky when null.
  final double? sunAt;

  static const _far = 0.08;
  static const _near = 0.13;
  static const _window = 0.16;
  static const _shade = 0.2;

  /// Houses as (start, width, roof, strength).
  static const _houses = [
    (0.0, 96.0, 70.0, _far),
    (120.0, 70.0, 44.0, _far),
    (210.0, 120.0, 78.0, _far),
    (360.0, 84.0, 38.0, _far),
    (470.0, 130.0, 66.0, _far),
    (640.0, 90.0, 50.0, _far),
    (40.0, 74.0, 92.0, _near),
    (176.0, 92.0, 98.0, _near),
    (300.0, 60.0, 84.0, _near),
    (424.0, 96.0, 100.0, _near),
    (560.0, 84.0, 88.0, _near),
    (700.0, 60.0, 98.0, _near),
  ];

  /// The water tanks on the roofs, as (start, top, width).
  static const _tanks = [(56.0, 82.0, 22.0), (470.0, 90.0, 26.0)];
  static const _tankHeight = 10.0;
  static const _windowWidth = 9.0;
  static const _windowHeight = 13.0;
  static const _windows = [
    Offset(54, 104),
    Offset(74, 104),
    Offset(314, 98),
    Offset(334, 98),
    Offset(438, 112),
    Offset(460, 112),
    Offset(716, 112),
  ];

  /// The shops' awnings, as (start, top, width).
  static const _awnings = [(172.0, 98.0, 100.0), (556.0, 88.0, 92.0)];

  /// The trees, as (middle, height of the crown's middle, its half width).
  static const _trees = [
    (140.0, 118.0, 11.0),
    (282.0, 112.0, 13.0),
    (398.0, 120.0, 10.0),
    (540.0, 114.0, 12.0),
    (674.0, 116.0, 11.0),
  ];

  /// The stars, as (share of the width, under the top, half width).
  static const _stars = [
    (0.087, 90.0, 2.5),
    (0.18, 176.0, 1.5),
    (0.303, 58.0, 1.5),
    (0.846, 116.0, 2.0),
    (0.928, 202.0, 1.5),
    (0.769, 68.0, 1.5),
    (0.056, 240.0, 1.5),
  ];

  /// The clouds, as (share of the width, under the top, width).
  static const _clouds = [(0.036, 116.0, 70.0), (0.815, 78.0, 50.0)];
  static const _cloudHeight = 22.0;

  /// Under this height from the ground a cloud or a star would show through
  /// the houses.
  static const _roofs = townHeight - 44;

  @override
  void paint(Canvas canvas, Size size) {
    final under = ride?.figure ?? (ride == null ? 0.0 : null);
    if (under == null) return;
    if (!bare) {
      night
          ? _paintStars(canvas, size, 1 - under)
          : _paintClouds(canvas, size, 1 - under);
    }
    canvas.drawCircle(
      Offset(
        sunAt ?? size.width / 2,
        size.height - lift - sun / 2 + under * RideFigure.under * sun,
      ),
      sun / 2,
      Paint()
        ..color = night
            ? Color.lerp(colors.tintSky, colors.text, 0.82)!
            : colors.tintButter,
    );
    if (ride?.bare.value ?? false) return;
    canvas
      ..save()
      ..translate(0, size.height + townSinks - townHeight);
    for (var at = 0.0; at < size.width; at += townWidth) {
      paintTown(canvas, colors.pick);
      canvas.translate(townWidth, 0);
    }
    canvas.restore();
  }

  void _paintStars(Canvas canvas, Size size, double strength) {
    final paint = Paint()
      ..color = colors.text.withValues(alpha: 0.7 * strength);
    for (final (x, y, radius) in _stars) {
      if (top + y > size.height - _roofs) continue;
      canvas.drawCircle(Offset(x * size.width, top + y), radius, paint);
    }
  }

  void _paintClouds(Canvas canvas, Size size, double strength) {
    final paint = Paint()
      ..color = colors.surface.withValues(alpha: 0.75 * strength);
    for (final (x, y, width) in _clouds) {
      if (top + y > size.height - _roofs) continue;
      final long = Offset(x * size.width, top + y) & Size(width, _cloudHeight);
      final puff = Rect.fromCircle(
        center: Offset(long.left + width * 0.44, long.top + 14 - width * 0.2),
        radius: width * 0.2,
      );
      // One path, so where the two meet is no darker.
      canvas.drawPath(
        Path()
          ..addRRect(
            RRect.fromRectAndRadius(
              long,
              const Radius.circular(FoxRadius.full),
            ),
          )
          ..addOval(puff),
        paint,
      );
    }
  }

  static void _paintTown(Canvas canvas, Color color) {
    Paint ink(double strength) =>
        Paint()..color = color.withValues(alpha: color.a * strength);
    for (final (x, width, roof, strength) in _houses) {
      canvas.drawRect(
        Rect.fromLTRB(x, roof, x + width, townHeight),
        ink(strength),
      );
    }
    const round = Radius.circular(FoxStroke.thick);
    for (final (x, y, width) in _tanks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset(x, y) & Size(width, _tankHeight), round),
        ink(_near),
      );
    }
    for (final at in _windows) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          at & const Size(_windowWidth, _windowHeight),
          round,
        ),
        ink(_window),
      );
    }
    for (final (x, y, width) in _awnings) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x + width, y)
          ..lineTo(x + width - 6, y + 14)
          ..lineTo(x + 6, y + 14)
          ..close(),
        ink(_shade),
      );
    }
    for (final (x, y, half) in _trees) {
      canvas
        ..drawRect(Rect.fromLTRB(x - 2, y, x + 2, townHeight), ink(_shade))
        ..drawOval(
          Rect.fromCenter(
            center: Offset(x, y),
            width: half * 2,
            height: half * 3.8,
          ),
          ink(_shade),
        );
    }
  }

  @override
  bool shouldRepaint(_Land old) =>
      old.ride != ride ||
      old.colors != colors ||
      old.night != night ||
      old.bare != bare ||
      old.top != top ||
      old.sun != sun ||
      old.lift != lift ||
      old.sunAt != sunAt;
}
