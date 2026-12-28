import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:vector_graphics/vector_graphics.dart';

import '../drawn_at.dart';

/// The drawing of a food category (docs/brand/README.md, «The food
/// categories»), as large as it is let be. Each time [plays] grows it makes the
/// one movement that comes from what it is; a press in the middle of it changes
/// nothing.
class FoodArt extends StatefulWidget {
  const FoodArt({super.key, required this.code, this.plays = 0, this.picture});

  /// The category's drawing, as the server names it. The panel may name one
  /// this version of the app does not have.
  final String? code;

  /// Counts the presses.
  final int plays;

  /// What stands here when there is no drawing: it takes one small hop.
  final Widget? picture;

  /// Whether this version of the app has a drawing of [code].
  static bool has(String? code) => _foods.containsKey(code);

  @override
  State<FoodArt> createState() => _FoodArtState();
}

class _FoodArtState extends State<FoodArt> with SingleTickerProviderStateMixin {
  late final _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
    value: 1,
  );

  @override
  void didUpdateWidget(FoodArt old) {
    super.didUpdateWidget(old);
    if (old.code != widget.code) {
      _play.value = 1;
    } else if (widget.plays > old.plays &&
        !_play.isAnimating &&
        !MediaQuery.disableAnimationsOf(context)) {
      unawaited(_play.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  Widget _moved(String name, _Move move, Widget child) => AnimatedBuilder(
    animation: _play,
    builder: (context, child) => Transform(
      key: ValueKey(name),
      transform: move.at(_play.value),
      child: child,
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final food = _foods[widget.code];
    final layers = food == null
        ? widget.picture ?? const SizedBox.shrink()
        : Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              for (final (name, move) in food.layers)
                switch ((
                  move,
                  _Layer('assets/food/${widget.code}-$name.svg'),
                )) {
                  (null, final layer) => layer,
                  (final move?, final layer) => _moved(name, move, layer),
                },
            ],
          );
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, box) => FittedBox(
            child: SizedBox.square(
              dimension: _side,
              child: DrawnAt(
                part: math.min(1, box.biggest.shortestSide / _side),
                child: switch (food == null ? _hop : food.whole) {
                  null => layers,
                  final move => _moved('whole', move, layers),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «الكل»: four of the foods, which move one after another.
class FoodMix extends StatefulWidget {
  const FoodMix({super.key, this.plays = 0});

  /// Counts the presses.
  final int plays;

  @override
  State<FoodMix> createState() => _FoodMixState();
}

class _FoodMixState extends State<FoodMix> {
  static const _codes = ['shawarma', 'burger', 'pizza', 'kebab'];
  static const _between = Duration(milliseconds: 50);

  final _plays = List.filled(_codes.length, 0);
  final _timers = <Timer>[];

  @override
  void didUpdateWidget(FoodMix old) {
    super.didUpdateWidget(old);
    if (widget.plays <= old.plays || _timers.any((timer) => timer.isActive)) {
      return;
    }
    _timers.clear();
    _plays[0]++;
    for (var i = 1; i < _codes.length; i++) {
      _timers.add(Timer(_between * i, () => setState(() => _plays[i]++)));
    }
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final row in [0, 2])
        Expanded(
          child: Row(
            children: [
              for (final i in [row, row + 1])
                Expanded(
                  child: FoodArt(code: _codes[i], plays: _plays[i]),
                ),
            ],
          ),
        ),
    ],
  );
}

class _Layer extends StatelessWidget {
  const _Layer(this.asset);

  final String asset;

  @override
  Widget build(BuildContext context) => VectorGraphic(
    loader: AssetBytesLoader(asset),
    width: _side,
    height: _side,
    excludeFromSemantics: true,
  );
}

/// The side of the drawings' frame, in which everything below is measured.
const _side = 120.0;

/// Moments of a movement: when, and how much.
typedef _Beats = List<(double, double)>;

const _jump = [
  (0.0, 0.0),
  (0.14, 0.18),
  (0.42, -1.0),
  (0.66, 0.0),
  (0.78, -0.2),
  (0.9, 0.0),
  (1.0, 0.0),
];
const _swing = [
  (0.0, 0.0),
  (0.18, -1.0),
  (0.44, 0.8),
  (0.66, -0.4),
  (0.84, 0.15),
  (1.0, 0.0),
];

/// How a part moves, or the whole: it rises, turns and stretches around
/// [pivot].
class _Move {
  const _Move({
    this.pivot = const Offset(60, 108),
    this.lean = 0,
    this.late = 0,
    this.rise = const [],
    this.high = 1,
    this.turn = const [],
    this.wide = 1,
    this.squash = const [],
    this.drip = const [],
    this.grow = const [],
  });

  final Offset pivot;

  /// The way up, in degrees from upright, for a part of a leaning food.
  final double lean;

  /// What share of the time passes before it begins.
  final double late;

  /// How far down it is, times [high].
  final _Beats rise;
  final double high;

  /// How far it is turned in degrees, times [wide].
  final _Beats turn;
  final double wide;

  /// How much taller it is, and as much narrower.
  final _Beats squash;

  /// How much longer it hangs.
  final _Beats drip;

  /// How much larger it is.
  final _Beats grow;

  Matrix4 at(double play) {
    if (play >= 1) return Matrix4.identity();
    final t = ((play - late) / (1 - late)).clamp(0.0, 1.0);
    final down = _at(rise, t) * high;
    final way = lean * math.pi / 180;
    final tall = _at(squash, t);
    final grown = 1 + _at(grow, t);
    return Matrix4.translationValues(
        pivot.dx - down * math.sin(way),
        pivot.dy + down * math.cos(way),
        0,
      )
      ..rotateZ(_at(turn, t) * wide * math.pi / 180)
      ..scaleByDouble(
        grown * (1 - tall),
        grown * (1 + tall + _at(drip, t)),
        1,
        1,
      )
      ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1);
  }

  /// The value at [t], softly between the moments.
  static double _at(_Beats beats, double t) {
    for (var i = 1; i < beats.length; i++) {
      final (to, after) = beats[i];
      if (t > to) continue;
      final (from, before) = beats[i - 1];
      final share = (t - from) / (to - from);
      return before + (after - before) * share * share * (3 - 2 * share);
    }
    return beats.isEmpty ? 0 : beats.last.$2;
  }
}

class _Food {
  const _Food(this.layers, {this.whole});

  /// From the lowest to the highest, as `scripts/fox-layers.mjs` cuts them from
  /// the named groups of the drawing.
  final List<(String, _Move?)> layers;
  final _Move? whole;
}

const _hop = _Move(rise: _jump, high: 8);

/// The sparks go out and come back larger, one after the other.
const _firstSpark = [(0.0, 0.0), (0.25, -1.0), (0.6, 0.5), (1.0, 0.0)];
const _secondSpark = [(0.0, 0.0), (0.35, -1.0), (0.7, 0.5), (1.0, 0.0)];

const _foods = {
  // The filling pops out of the bread.
  'shawarma': _Food([
    ('still-1', null),
    ('pop', _Move(lean: 14, rise: _jump, high: 12)),
    ('still-2', null),
    ('spark-1', _Move(pivot: Offset(22, 34), grow: _firstSpark)),
    ('spark-2', _Move(pivot: Offset(98, 28), grow: _secondSpark)),
  ], whole: _Move(turn: _swing, wide: 7)),

  // Its top lifts.
  'burger': _Food(
    [
      ('still-1', null),
      (
        'lift',
        _Move(
          pivot: Offset(60, 69),
          rise: _jump,
          high: 16,
          turn: _swing,
          wide: 5,
        ),
      ),
      ('spark-1', _Move(pivot: Offset(16, 30), grow: _firstSpark)),
      ('spark-2', _Move(pivot: Offset(106, 26), grow: _secondSpark)),
    ],
    whole: _Move(
      squash: [
        (0, 0),
        (0.14, -0.06),
        (0.4, 0.03),
        (0.68, -0.07),
        (0.84, 0.02),
        (1, 0),
      ],
    ),
  ),

  // The skewers hop in turn.
  'kebab': _Food([
    ('still-1', null),
    ('skewer-1', _Move(rise: _jump, high: 13)),
    ('skewer-2', _Move(rise: _jump, high: 13, late: 0.14)),
    ('skewer-3', _Move(rise: _jump, high: 13, late: 0.28)),
    ('still-2', null),
  ]),

  // It swings, and its cheese stretches.
  'pizza': _Food([
    ('still-1', null),
    (
      'drip',
      _Move(
        pivot: Offset(55.75, 66),
        drip: [(0, 0), (0.45, 0.7), (0.75, 0.15), (1, 0)],
      ),
    ),
    ('still-2', null),
    ('spark-1', _Move(pivot: Offset(18, 62), grow: _firstSpark)),
    ('spark-2', _Move(pivot: Offset(102, 66), grow: _secondSpark)),
  ], whole: _Move(turn: _swing, wide: 9, rise: _jump, high: 7)),

  // They jump in their bowl.
  'falafel': _Food([
    ('still-1', null),
    (
      'pop',
      _Move(
        pivot: Offset(60, 67),
        rise: _jump,
        high: 15,
        turn: _swing,
        wide: 6,
      ),
    ),
    ('still-2', null),
  ], whole: _Move(turn: _swing, wide: 3)),

  // The pistachio leaps, and the cheese gives when it lands.
  'knafeh': _Food([
    ('still-1', null),
    (
      'drip',
      _Move(
        pivot: Offset(60.9, 71),
        drip: [(0, 0), (0.5, 0), (0.72, 0.6), (1, 0)],
      ),
    ),
    ('still-2', null),
    (
      'pop',
      _Move(
        rise: [(0, 0), (0.3, -20), (0.62, 0), (0.76, -4), (0.9, 0), (1, 0)],
      ),
    ),
    ('spark-1', _Move(pivot: Offset(24, 38), grow: _firstSpark)),
    ('spark-2', _Move(pivot: Offset(97, 40), grow: _secondSpark)),
  ]),

  // The pieces jump in the bucket.
  'chicken': _Food([
    ('still-1', null),
    ('pop', _Move(rise: _jump, high: 13)),
    ('still-2', null),
  ], whole: _Move(turn: _swing, wide: 6)),

  // The straw sways, the slice turns, the bubbles rise.
  'juice': _Food([
    ('still-1', null),
    ('straw', _Move(pivot: Offset(76, 50), turn: _swing, wide: 17)),
    ('still-2', null),
    ('bubble-1', _Move(rise: _bubble)),
    ('bubble-2', _Move(rise: _bubble, late: 0.1)),
    ('bubble-3', _Move(rise: _bubble, late: 0.2)),
    ('still-3', null),
    (
      'slice',
      _Move(pivot: Offset(88, 38), turn: [(0, 0), (0.8, 180), (1, 180)]),
    ),
    ('spark-1', _Move(pivot: Offset(24, 40), grow: _firstSpark)),
  ], whole: _Move(turn: _swing, wide: -6)),
};

const _Beats _bubble = [(0, 0), (0.75, -24), (0.76, 0), (1, 0)];
