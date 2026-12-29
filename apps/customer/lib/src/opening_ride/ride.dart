import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../scenery/scenery.dart' show townSinks, townWidth;

/// The app's opening scene, «الرحلة إلى بابك» (CU §6.3): what it does and when,
/// with no widget in it. `ride_scene.dart` draws it.
final openingRideProvider = Provider<Ride>((ref) {
  final ride = Ride();
  ref.onDispose(ride.dispose);
  return ride;
});

enum RidePhase {
  /// The logo on the orange, as the system's launch screen left it: until it is
  /// known how the app was started, and for as long as nothing may move.
  still,

  /// He rides through the town, for as long as the first screen is not known.
  rides,

  /// The town becomes the home's, and the logo goes to its place.
  arrives,

  /// The scene fades from over the first screen.
  leaves,

  over,
}

/// Where the logo goes.
enum RideAim {
  /// The mark in the pill of the delivery place.
  place,

  /// The pin on the phone the fox holds, with no place yet.
  pin,

  /// The first screen has no mark.
  none,
}

/// The clock of the scene. Its times and curves are those of the approved
/// drawing.
class Ride extends ChangeNotifier {
  Ride();

  /// It has played, or never will.
  Ride.over() : _phase = RidePhase.over;

  RidePhase _phase = RidePhase.still;
  RidePhase get phase => _phase;

  /// Whether the home leaves out its sky, its town and its grounds: the scene
  /// is under it and shows them.
  final bare = ValueNotifier(false);

  bool get on => _phase != RidePhase.over;

  /// How long it has run, in milliseconds.
  double ms = 0;

  RideAim? aim;

  /// When the arrival began, or null before.
  double? _arrivedAt;
  double _leftAt = 0;
  bool _hurried = false;

  /// Over 1 once a touch cuts the arrival short.
  double _rate = 1;

  /// What the last picture showed.
  RideFrame? frame;

  static const _fades = 180.0;

  /// The ride alone, which makes the scene 3 s long (owner, 2026-12-29); in the
  /// drawing it is 1500. Then the arrival.
  static const stop = 1844.0;
  static const rise = 760.0;

  double get _flies => rise * (aim == RideAim.pin ? 0.5 : 0.3);
  static const _flight = rise * 0.8;
  double get _lands => _flies + _flight;
  double get _arrival => _lands + (aim == RideAim.pin ? 380 : 320);

  /// The scene covers the app, from its first picture.
  void cover() => bare.value = on;

  void begin() {
    if (_phase != RidePhase.still) return;
    _phase = RidePhase.rides;
    notifyListeners();
  }

  /// The first screen is known and nothing plays: it shows, [gently] or at once.
  void show({required bool gently}) => gently ? _leave() : _end();

  @override
  void dispose() {
    bare.dispose();
    super.dispose();
  }

  /// A touch: the scene is gone within 200 ms, or as soon as the first screen
  /// is known.
  void hurry() {
    if (_hurried) return;
    _hurried = true;
    if (_phase == RidePhase.arrives) {
      _rate = math.max(1, (_arrival - _arriving!) / _fades);
    }
  }

  /// [look] says where the logo goes, or null while the first screen is not
  /// known.
  void tick(double passed, RideAim? Function() look) {
    if (_phase == RidePhase.over) return;
    if (_phase == RidePhase.still) return;
    final before = ms;
    ms += passed * _rate;
    switch (_phase) {
      case RidePhase.rides when _hurried || ms >= stop:
        final to = look();
        if (to == null) break;
        if (_hurried || to == RideAim.none) {
          _leave();
        } else {
          aim = to;
          _phase = RidePhase.arrives;
          _arrivedAt = before < stop ? stop : ms;
        }
      case RidePhase.arrives when _arriving! >= _arrival:
        return _end();
      // Another screen came meanwhile, which has no place for the logo.
      case RidePhase.arrives when look() != aim:
        _leave();
      case RidePhase.leaves when ms - _leftAt >= _fades:
        return _end();
      default:
    }
    notifyListeners();
  }

  void _leave() {
    if (!on) return;
    _phase = RidePhase.leaves;
    _leftAt = ms;
    bare.value = false;
    notifyListeners();
  }

  void _end() {
    if (!on) return;
    _phase = RidePhase.over;
    bare.value = false;
    notifyListeners();
  }

  /// How long he has been arriving, or null before.
  double? get _arriving => switch (_arrivedAt) {
    final at? => ms - at,
    null => null,
  };

  /// How far the home's own fox is still under his ground, from 1 to 0; null
  /// while the rider is on the screen.
  double? get figure {
    if (!bare.value) return 0;
    final arriving = _arriving;
    if (arriving == null) return null;
    final t = _part(arriving, rise * _gone, rise * 0.58);
    return t == 0 ? null : math.pow(1 - t, 3).toDouble();
  }

  /// The share of the arrival after which the rider is out of the screen.
  static const _gone = 0.74;

  /// The pill of the place: it opens on its way up, and gives under the logo.
  ({double strength, double scale}) get pill {
    if (!bare.value) return (strength: 1, scale: 1);
    final arriving = _arriving;
    if (arriving == null) return (strength: 0, scale: 1);
    final opens = _part(arriving, rise * 0.42, 380);
    final gives = _part(arriving, _lands, 320);
    return (
      strength: math.min(1, opens * 4),
      scale: opens < 1
          ? 1 - 0.4 * math.exp(-6 * opens) * math.cos(8 * opens)
          : 1 + 0.055 * math.sin(gives * 2 * math.pi) * (1 - gives),
    );
  }

  /// How strong the ground is that covers the drawn pin until the logo comes.
  double get patch => switch (_arriving) {
    _ when !bare.value || aim != RideAim.pin => 0,
    final arriving? => 1 - _part(arriving, _lands, 120),
    null => 1,
  };
}

/// What the phone and the home under the scene give it, in logical pixels.
class RideStand {
  const RideStand({
    required this.size,
    required this.middle,
    required this.colors,
    required this.night,
    this.sky,
    this.mark,
  });

  final Size size;

  /// The height of the middle of the phone's glass, where the system's launch
  /// screen has the logo.
  final double middle;
  final FoxColors colors;
  final bool night;

  /// The bottom of the home's sky, in the home's own place.
  final double? sky;

  /// The mark or the pin the logo goes to, there too.
  final Rect? mark;
}

/// The logo as one picture shows it.
class RideMark {
  const RideMark({
    required this.rect,
    required this.inner,
    required this.body,
    this.rim = 0,
    this.strength = 1,
    this.wide = 1,
    this.high = 1,
  });

  final Rect rect;

  /// The colours of the fox in it, and of what is around him.
  final Color inner;
  final Color body;

  /// How strong its light edge is, which it needs over the fox's jacket.
  final double rim;
  final double strength;

  /// It gives a little as it lands.
  final double wide;
  final double high;
}

/// The town as one picture shows it: [shift] is how much of it has gone by, in
/// its own measure.
typedef RideTown = ({double scale, double shift, double strength});

/// One picture of the scene.
class RideFrame {
  const RideFrame({
    required this.strength,
    required this.unit,
    required this.sky,
    required this.ink,
    required this.groundColor,
    required this.nameColor,
    required this.pingColor,
    required this.towns,
    required this.road,
    required this.ground,
    required this.drop,
    required this.mark,
    required this.ping,
    required this.rider,
    required this.lean,
    required this.wind,
    required this.puffs,
    required this.figure,
    required this.letters,
  });

  /// Under 1 as the scene fades.
  final double strength;

  /// The size of the drawing's own pixel.
  final double unit;
  final Color sky;
  final Color ink;
  final Color groundColor;
  final Color nameColor;
  final Color pingColor;
  final List<RideTown> towns;

  /// Where the town stands, and where the page's ground begins.
  final double road;
  final double ground;

  /// How far the home is under its place.
  final double drop;
  final RideMark mark;

  /// How far the ring of the landing has gone.
  final double? ping;

  /// The square of his drawing, or null while he is out of the screen, and how
  /// much he leans, in degrees.
  final Rect? rider;
  final double lean;

  /// How far each line of wind has gone, and each puff of dust.
  final List<double?> wind;
  final List<double?> puffs;

  /// As [Ride.figure].
  final double? figure;

  /// How strong each letter of the name is and how far under its place.
  final List<({double strength, double under})> letters;
}

const _orange = Color(0xffff6e31);
const _ivory = Color(0xfffffaed);

/// The town's ink on the orange.
const _orangeInk = Color(0xff8a2b00);

/// The drawing's phone, and the heights of the road and of the logo over it.
const _drawn = Size(390, 844);
const _road = 600.0;
const _sun = 188.0;

/// The logo's width on the launch screen, on every phone
/// (`drawable/launch_mark.xml`, `LaunchImage`), and its share as it rides over
/// him.
const rideMarkWidth = 113.6;
const _sunPart = 0.82;

/// How much larger the town is while he rides through it, how much of it goes
/// by, and where he stands.
const _near = 1.75;
const _passes = 491.0 * Ride.stop / 1500;
const _stands = 70.0;
const _riderSize = 250.0;

double _part(double ms, double from, double length) =>
    ((ms - from) / length).clamp(0, 1);
double _mix(double from, double to, double t) => from + (to - from) * t;
double _cut(double t) => t.clamp(0, 1);
double _inOut(double t) =>
    t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;
double _out(double t) => 1 - math.pow(1 - t, 3).toDouble();
double _sine(double t) => 0.5 - math.cos(math.pi * t) / 2;

/// The picture of [ride] now, over [at].
RideFrame rideFrame(Ride ride, RideStand at) {
  final Size(:width, :height) = at.size;
  final colors = at.colors;
  final unit = math.min(width / _drawn.width, height / _drawn.height);
  double toX(double x) => width / 2 + (x - _drawn.width / 2) * unit;
  double toY(double y) => height / 2 + (y - _drawn.height / 2) * unit;

  /// What is beside the drawing on a wide screen, on each side.
  final beside = (width / unit - _drawn.width) / 2;

  const rise = Ride.rise;
  final arriving = ride._arriving;
  final toPin = ride.aim == RideAim.pin;
  final ms = ride.ms;
  // The ride alone, which goes on as it is for as long as it must.
  final rode = ride._arrivedAt ?? ms;
  final t = arriving == null ? 0.0 : _part(arriving, 0, rise);
  final u = _inOut(t);
  final land = at.sky ?? height;

  // The road comes up from under the screen, then goes up to the home's.
  final comes = 520 * unit * (1 - _out(_part(ms, 0, 420)));
  final road = _mix(toY(_road) + comes, land + townSinks, u);
  final under = arriving == null ? height : (height - land) * (1 - u);

  // The town slows down to where the home's own begins; when he had to ride on
  // it is elsewhere, and the home's takes its place on the way.
  const speed = 0.6 * _passes / Ride.stop;
  const slows = speed * rise / 3;
  final longer = math.max(0.0, rode - Ride.stop);
  final p = _part(rode, 0, Ride.stop);
  final shift =
      -slows -
      _passes * (1 - (0.6 * p + 0.4 * _out(p))) +
      speed * longer +
      slows * _out(t);
  final scale = _mix(_near * unit, 1, u);
  final off = speed * longer % townWidth;
  final trade = _part(t, 0, 0.4);

  final sky = Curves.easeInOut.transform(_part(ms, 780, 560));

  // He comes from the end, stands in the middle while the town goes by, and
  // leaves by the start.
  final from = 400 + beside;
  final away = 400 + beside * 1.44;
  final double riderX;
  var small = 1.0;
  if (arriving == null) {
    riderX = from + (_stands - from) * _out(_part(ms, 180, 720));
  } else {
    final g = _cut(t / 0.86);
    riderX =
        _stands +
        (g < 0.3 ? 12 * math.sin(math.pi * g / 0.3) : 0) -
        away * math.pow(_cut((g - 0.12) / 0.88), 2);
    small = 1 - 0.4 * u;
  }
  final rocks = ms > 180
      ? -1.8 + 1.8 * math.cos((ms - 180) / 1000 * 2 * math.pi * 3.4)
      : 0.0;
  // He gets smaller toward where his wheels stand.
  final wheels = Offset(toX(riderX + 125), road - 8 * unit * small);
  final side = _riderSize * unit * small;
  final box = Rect.fromLTWH(
    wheels.dx - side / 2,
    wheels.dy - side * 237 / _riderSize + rocks * unit * small,
    side,
    side,
  );
  final leans = arriving == null ? 0.0 : _part(arriving, 0, rise * 0.55);
  final lean = leans < 0.4
      ? 6 * Curves.easeInOut.transform(leans / 0.4)
      : 6 - 5 * Curves.easeInOut.transform((leans - 0.4) / 0.6);

  final (:mark, :ping) = _markOf(
    ride,
    at,
    sun: Offset(width / 2, toY(_sun)),
    unit: unit,
    toPin: toPin,
  );

  return RideFrame(
    strength: ride.phase == RidePhase.leaves
        ? 1 - _part(ms, ride._leftAt, Ride._fades)
        : 1,
    unit: unit,
    sky: Color.lerp(_orange, colors.tintSky, sky)!,
    ink: Color.lerp(_orangeInk, colors.pick, sky)!,
    groundColor: colors.canvas,
    nameColor: at.night ? _ivory : _orange,
    pingColor: at.night ? _ivory : _orange,
    towns: [
      if (off == 0)
        (scale: scale, shift: shift, strength: 1)
      else ...[
        if (trade < 1) (scale: scale, shift: shift, strength: 1 - trade),
        if (trade > 0) (scale: scale, shift: shift - off, strength: trade),
      ],
    ],
    road: road,
    // The page covers its edge, but not at the corners of a page that has come:
    // the sky is behind those.
    ground: math.max(road - 2 * unit, land + FoxRadius.xl - under),
    // The first screen is in its place at once when the scene fades over it.
    drop: ride.bare.value ? under : 0,
    mark: mark,
    ping: ping,
    rider: ms < 180 || box.right <= 0 ? null : box,
    lean: lean,
    wind: [
      for (var line = 0; line < 3; line++)
        _wind(ms - (260 + line * 90), arriving, rise),
    ],
    puffs: [
      for (var puff = 0; puff < 3; puff++)
        switch ((arriving ?? 0) - 30 - puff * 45) {
          final since when since > 0 && since < 420 => since / 420,
          _ => null,
        },
    ],
    figure: ride.figure,
    letters: [
      for (var letter = 0; letter < 7; letter++)
        _letter(
          _part(ms, 620 + letter * 45, 380),
          arriving == null ? 1 : 1 - _part(arriving, 0, 140),
        ),
    ],
  );
}

double? _wind(double since, double? arriving, double rise) {
  if (since < 0 || (arriving ?? 0) > rise * 0.55) return null;
  final part = since % 270 / 250;
  return part < 1 ? part : null;
}

({double strength, double under}) _letter(double t, double stays) => (
  strength: math.min(1, t * 4) * stays,
  under: t == 1 ? 0 : 26 * math.exp(-5 * t) * math.cos(8 * t),
);

/// The logo rises from the launch screen's place to be the sun of the ride,
/// then goes over a low bend to its place in the home.
({RideMark mark, double? ping}) _markOf(
  Ride ride,
  RideStand at, {
  required Offset sun,
  required double unit,
  required bool toPin,
}) {
  const whole = foxMarkSize;
  Rect sized(Offset middle, double width) => Rect.fromCenter(
    center: middle,
    width: width,
    height: width * whole.height / whole.width,
  );
  final up = _sine(_part(ride.ms, 40, 460));
  final sunWidth = rideMarkWidth * _sunPart * unit;
  final arriving = ride._arriving;
  final to = at.mark;
  final rim = toPin && arriving != null ? _part(arriving, 0, 110) : 0.0;
  if (arriving == null || arriving < ride._flies || to == null) {
    return (
      mark: RideMark(
        rect: sized(
          Offset.lerp(Offset(at.size.width / 2, at.middle), sun, up)!,
          _mix(rideMarkWidth, sunWidth, up),
        ),
        inner: _ivory,
        body: _orange,
        rim: rim,
      ),
      ping: null,
    );
  }
  final t = _part(arriving, ride._flies, Ride._flight);
  final since = arriving - ride._lands;
  final end = to.center;
  final double x;
  final double y;
  if (toPin) {
    x =
        _mix(sun.dx, end.dx - 8 * unit, _inOut(_cut(t / 0.55))) +
        8 * unit * _sine(_cut((t - 0.7) / 0.3));
    y = _mix(sun.dy, end.dy, _inOut(_cut((t - 0.3) / 0.7)));
  } else {
    x = _mix(sun.dx, end.dx, _inOut(_cut(t / 0.66)));
    y =
        _mix(sun.dy, end.dy, _inOut(_cut((t - 0.16) / 0.84))) +
        20 * unit * math.sin(math.pi * _cut(t / 0.5));
  }
  final width =
      sunWidth *
      math.pow(to.width / sunWidth, _inOut(_cut(t / (toPin ? 0.6 : 0.8))));
  final settles = toPin ? 0.0 : _part(since, 0, 70);
  final gives = toPin || since < 0 ? 1.0 : _part(since, 0, 320);
  final squash = 0.16 * math.sin(gives * 2 * math.pi) * (1 - gives);
  return (
    mark: RideMark(
      rect: sized(Offset(x, y), width),
      inner: Color.lerp(_ivory, at.colors.surface, settles)!,
      body: Color.lerp(
        _orange,
        at.night ? at.colors.pick : at.colors.action,
        settles,
      )!,
      rim: rim * (1 - _part(since, 0, 120)),
      strength: toPin ? 1 - _part(since, 0, 140) : 1,
      wide: 1 + squash,
      high: 1 - squash,
    ),
    ping: since >= 0 && since < 380 ? since / 380 : null,
  );
}
