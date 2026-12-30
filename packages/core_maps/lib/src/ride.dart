import 'dart:math';

import 'geo_point.dart';

/// Where the captain is at one moment, as the customer may see it (CU §11.3).
class RideSight {
  const RideSight({
    required this.point,
    required this.heading,
    required this.bend,
    required this.speed,
    required this.left,
    required this.ahead,
    required this.behind,
    required this.age,
    required this.old,
  });

  final GeoPoint point;

  /// Where he looks, in degrees from the north, clockwise, under 360.
  final double heading;

  /// How far his way turns where he is, in degrees; to the right over 0.
  final double bend;

  /// In metres a second; 0 where he stands.
  final double speed;

  /// The metres of the way before him, or null without a way to follow.
  final double? left;

  /// The way before him, from [point], or null without one.
  final List<GeoPoint>? ahead;

  /// The way he came since he was followed, up to [point].
  final List<GeoPoint> behind;

  /// Since the last position.
  final Duration age;

  /// Whether the last position is too old to be shown as a live one (U59).
  final bool old;
}

/// The captain between the positions received (U60). A new one begins where he
/// is and brings him to its place in the time that the captain needed for it,
/// so he is one interval behind and never ahead of the last one. Every moment
/// given is the server's.
class Ride {
  Ride({required this.destination});

  final GeoPoint destination;

  /// The panel's own limit (AP §8.3).
  static const oldAfter = Duration(minutes: 2);

  /// A longer one between two positions is not ridden through.
  static const _longestGap = Duration(seconds: 30);

  /// As near to the way as this, he is on it.
  static const _heldMetres = 40.0;

  /// Two positions in a row further than this: he took another way.
  static const _awayMetres = 80.0;

  /// A shorter step is the phone's error, or a captain who waits.
  static const _stepMetres = 12.0;

  /// His direction is read from as far behind him to as far ahead of him, so
  /// that a corner is a curve.
  static const _reach = 11.0;

  /// How much longer the sharpest corner takes than a straight street.
  static const _cornerSlows = 1.0;

  _Line? _way;

  /// How far along [_way] he is once this leg ends.
  double _along = 0;

  /// Whether he is on [_way], and not beside it.
  bool _held = false;

  /// Positions in a row that were not on the way, and further than
  /// [_awayMetres] from it.
  int _beside = 0;
  int _far = 0;

  GeoPoint? _last;
  DateTime? _lastAt;
  _Leg? _leg;
  List<GeoPoint> _behind = const [];
  double? _heading;

  /// When the last position was recorded.
  DateTime? get lastAt => _lastAt;

  /// Whether he took another way than the one followed: it is to be read again.
  /// Nearer to it he may ride a street beside it: that takes one position more.
  bool get away => _way != null && (_far >= 2 || _beside >= 3);

  /// Whether the way no longer says where he goes. One position may be an
  /// error of the phone.
  bool get _lost => _far >= 2 || _beside >= 2;

  /// Follows [line], read from the captain's newest position, or none.
  void follow(List<GeoPoint>? line) {
    _way = line == null || line.length < 2 ? null : _Line(line);
    _along = 0;
    _far = 0;
    _beside = 0;
    _held = false;
    final last = _last;
    if (_way == null || last == null) return;
    final found = _find(last, moved: 0);
    if (found.off > _heldMetres) {
      _beside = 1;
      return;
    }
    _held = true;
    _along = found.along;
  }

  /// Takes a position recorded [at], at [now]. An older one than the last
  /// changes nothing.
  void received(GeoPoint point, DateTime at, {required DateTime now}) {
    final before = _lastAt;
    if (before != null && !at.isAfter(before)) return;
    _lastAt = at;
    final from = _last;
    final moved = from?.metresTo(point) ?? 0;
    // Against the last place he went to, so that small steps add up.
    if (from != null && moved < _stepMetres) {
      // He waits beside a way that he rode, so his place there is no error. A
      // way read from here may begin a little further: that one is right.
      if (_beside > 0 && _along > 0) {
        _beside++;
        if (_far > 0) _far++;
      }
      return;
    }

    final wasHeld = _held;
    final wasAlong = _along;
    var to = point;
    if (_way case final way?) {
      final found = _find(point, moved: moved);
      _far = found.off > _awayMetres ? _far + 1 : 0;
      _held = found.off <= _heldMetres;
      _beside = _held ? 0 : _beside + 1;
      if (_held) {
        _along = max(found.along, _along);
        to = way.at(_along);
      }
    }
    _last = point;

    final gap = before == null ? null : at.difference(before);
    if (from == null || gap! > _longestGap) {
      if (wasHeld && _held) {
        _behind = [..._soFar(now), ..._way!.cut(wasAlong, _along)];
      } else {
        _behind = [to];
      }
      _heading = null;
      _leg = _Leg.still(to, now);
      return;
    }
    final here = _leg!.at(now);
    _heading = sight(now)?.heading;
    _behind = _soFar(now);
    // What was left of the leg before, then the way on to the new place.
    final path = wasHeld && _held
        ? [..._leg!.rest(now), ..._way!.cut(wasAlong, _along)]
        : [here, to];
    _leg = _Leg(
      _Line(path),
      start: now,
      lasts: gap,
      slows: _cornerSlows,
      reach: _reach,
    );
  }

  /// What is to be seen of him at [now]; null before the first position. Where
  /// nothing may move he is [landed]: at the end of what he rides, at once.
  RideSight? sight(DateTime now, {bool landed = false}) {
    final leg = _leg;
    final lastAt = _lastAt;
    if (leg == null || lastAt == null) return null;
    final age = now.difference(lastAt);
    final old = age >= oldAfter;
    final done = landed ? leg.line.length : leg.done(now);
    final point = leg.line.at(done);
    final behind = _joined([..._behind, ...leg.line.cut(0, done)]);
    final way = _way;
    final rest = leg.line.cut(done, leg.line.length);
    final ahead = way == null || _lost || old
        ? null
        : _joined([
            ...(_held ? rest : [point]),
            ...way.after(_along),
          ]);

    // He looks along what he rode and what he will ride, never across them.
    final before = _tail(behind, _reach);
    final next = _held && way != null
        ? _head(_joined([...rest, ...way.after(_along)]), _reach)
        : rest;
    final eyes = _Line(_joined([...before, ...next]));
    final here = _Line(before).length;
    final heading =
        _course(eyes, here) ??
        _heading ??
        (_way == null || !_held ? _bearing(point, destination) : 0);
    final back = _course(eyes, here - _reach / 2, _reach / 2);
    final on = _course(eyes, here + _reach / 2, _reach / 2);
    return RideSight(
      point: point,
      heading: heading,
      bend: back == null || on == null ? 0 : turnBetween(back, on),
      speed: old || landed ? 0 : leg.speed(now),
      left: ahead == null ? null : _Line(ahead).length,
      ahead: ahead,
      behind: behind,
      age: age,
      old: old,
    );
  }

  List<GeoPoint> _soFar(DateTime now) {
    final leg = _leg;
    if (leg == null) return _behind;
    return _joined([..._behind, ...leg.line.cut(0, leg.done(now))]);
  }

  /// Where on what is left of the way [point] is, and how far off it. Where
  /// the way passes twice, it is the place he can have reached by now.
  ({double along, double off}) _find(GeoPoint point, {required double moved}) {
    final way = _way!;
    final from = max(0.0, _along - _heldMetres);
    var best = (along: _along, off: double.infinity);
    var least = double.infinity;
    for (final each in way.near(point, from)) {
      final cost = each.off + (each.along - _along - moved).abs() / 4;
      final usable = each.off <= _heldMetres;
      final bestUsable = best.off <= _heldMetres;
      if (usable && !bestUsable ||
          usable == bestUsable &&
              (usable ? cost < least : each.off < best.off)) {
        best = each;
        least = cost;
      }
    }
    return best;
  }
}

/// The short way round from one direction to another, over -180 up to 180.
double turnBetween(double from, double to) {
  final turn = (to - from) % 360;
  return turn > 180 ? turn - 360 : turn;
}

/// One ride from where he was to a place, at a pace that eases in a corner.
class _Leg {
  _Leg(
    this.line, {
    required this.start,
    required this.lasts,
    required double slows,
    required double reach,
  }) : _times = _timesOf(line, slows, reach);

  _Leg.still(GeoPoint point, this.start)
    : line = _Line([point]),
      lasts = Duration.zero,
      _times = const [0, 1];

  final _Line line;
  final DateTime start;
  final Duration lasts;

  /// The share of the time at which each equal piece of the line begins.
  final List<double> _times;
  static const _pieces = 40;

  static List<double> _timesOf(_Line line, double slows, double reach) {
    final times = [0.0];
    for (var i = 0; i < _pieces; i++) {
      final at = line.length * (i + 0.5) / _pieces;
      final back = _course(line, at - reach / 2, reach / 2);
      final on = _course(line, at + reach / 2, reach / 2);
      final bend = back == null || on == null
          ? 0.0
          : turnBetween(back, on).abs();
      times.add(times.last + 1 + slows * min(1, bend / 90));
    }
    return [for (final time in times) time / times.last];
  }

  double _share(DateTime now) => lasts == Duration.zero
      ? 1
      : (now.difference(start).inMicroseconds / lasts.inMicroseconds)
            .clamp(0, 1)
            .toDouble();

  int _piece(double share) {
    var i = 0;
    while (i < _times.length - 2 && _times[i + 1] <= share) {
      i++;
    }
    return i;
  }

  /// The metres ridden by [now].
  double done(DateTime now) {
    final share = _share(now);
    if (share >= 1) return line.length;
    final i = _piece(share);
    final part = (share - _times[i]) / (_times[i + 1] - _times[i]);
    return line.length * (i + part) / _pieces;
  }

  double speed(DateTime now) {
    final share = _share(now);
    if (share >= 1) return 0;
    final i = _piece(share);
    final seconds =
        (_times[i + 1] - _times[i]) * lasts.inMicroseconds / 1000000;
    return line.length / _pieces / seconds;
  }

  GeoPoint at(DateTime now) => line.at(done(now));

  List<GeoPoint> rest(DateTime now) => line.cut(done(now), line.length);
}

/// A line of points with how far along it each one is.
class _Line {
  _Line(this.points) {
    var sum = 0.0;
    _at.add(0);
    for (var i = 1; i < points.length; i++) {
      sum += points[i - 1].metresTo(points[i]);
      _at.add(sum);
    }
  }

  final List<GeoPoint> points;
  final List<double> _at = [];

  double get length => _at.last;

  GeoPoint at(double metres) {
    if (metres <= 0) return points.first;
    if (metres >= length) return points.last;
    var i = 1;
    while (_at[i] < metres) {
      i++;
    }
    final q = (metres - _at[i - 1]) / (_at[i] - _at[i - 1]);
    return _between(points[i - 1], points[i], q);
  }

  /// The piece from [from] to [to], its two ends among its points.
  List<GeoPoint> cut(double from, double to) => [
    at(from),
    for (var i = 0; i < points.length; i++)
      if (_at[i] > from && _at[i] < to) points[i],
    at(to),
  ];

  List<GeoPoint> after(double metres) => cut(metres, length);

  /// The nearest place to [point] on each piece that goes on after [from].
  Iterable<({double along, double off})> near(
    GeoPoint point,
    double from,
  ) sync* {
    for (var i = 1; i < points.length; i++) {
      if (_at[i] < from) continue;
      final [a, b] = [points[i - 1], points[i]];
      final long = _at[i] - _at[i - 1];
      // Flat over one piece: a town is small.
      final east = cos(a.latitude * pi / 180);
      final (dx, dy) = (
        (b.longitude - a.longitude) * east,
        b.latitude - a.latitude,
      );
      final (px, py) = (
        (point.longitude - a.longitude) * east,
        point.latitude - a.latitude,
      );
      final square = dx * dx + dy * dy;
      final least = long == 0 ? 0.0 : max(0.0, (from - _at[i - 1]) / long);
      final q = square == 0
          ? 0.0
          : ((px * dx + py * dy) / square).clamp(least, 1.0);
      yield (
        along: _at[i - 1] + long * q,
        off: _between(a, b, q).metresTo(point),
      );
    }
  }
}

GeoPoint _between(GeoPoint a, GeoPoint b, double q) => GeoPoint(
  a.latitude + (b.latitude - a.latitude) * q,
  a.longitude + (b.longitude - a.longitude) * q,
);

/// [points] without one that is the same as the one before it.
List<GeoPoint> _joined(List<GeoPoint> points) => [
  for (var i = 0; i < points.length; i++)
    if (i == 0 || points[i] != points[i - 1]) points[i],
];

/// The first [metres] of a line.
List<GeoPoint> _head(List<GeoPoint> points, double metres) =>
    _Line(points).cut(0, metres);

/// The last [metres] of a line.
List<GeoPoint> _tail(List<GeoPoint> points, double metres) {
  final line = _Line(points);
  return line.cut(max(0, line.length - metres), line.length);
}

/// The direction of [line] around [metres], or null where it goes nowhere.
double? _course(_Line line, double metres, [double reach = Ride._reach]) {
  final from = line.at(metres - reach);
  final to = line.at(metres + reach);
  return from.metresTo(to) < 0.5 ? null : _bearing(from, to);
}

double _bearing(GeoPoint from, GeoPoint to) {
  final east = (to.longitude - from.longitude) * cos(from.latitude * pi / 180);
  final north = to.latitude - from.latitude;
  final degrees = atan2(east, north) * 180 / pi % 360;
  return degrees < 0 ? degrees + 360 : degrees;
}
