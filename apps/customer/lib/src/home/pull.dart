import 'dart:async';
import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'spring.dart';

/// A pull at the top of the home (CU §8.1): the whole scene comes down with the
/// finger, the mark above it fills, and past [_asks] the home is read again.
class HomePull extends ChangeNotifier {
  HomePull(TickerProvider vsync) : _back = AnimationController(vsync: vsync) {
    _back.addListener(() {
      _down = _from + (_to - _from) * _curve.transform(_back.value);
      notifyListeners();
    });
  }

  /// How far it goes however long the finger is, and how soon it gets there.
  static const _most = 96.0;
  static const _soft = 120.0;
  static const _asks = 52.0;

  /// Where it waits for the answer.
  static const _held = 64.0;

  final AnimationController _back;
  final _curve = SpringCurve(FoxMotion.sheet);
  double _finger = 0;
  double _down = 0;
  double _from = 0;
  double _to = 0;
  bool _reads = false;

  /// Asked for a new read; the scene waits for it.
  late Future<void> Function() onRefresh;

  /// No movement of its own: it is only where the finger puts it.
  bool still = false;

  /// How far down the scene is.
  double get down => _down;

  /// Whether the home is being read for it.
  bool get reads => _reads;

  /// Whether a finger holds the scene down.
  bool get holds => _finger > 0;

  /// The finger went [by] down, or up when negative; answers what is left for
  /// the page itself.
  double drag(double by) {
    if (_reads) return by;
    final before = _finger;
    _finger = math.max(0, _finger + by);
    if (_finger == before) return by;
    _back.stop();
    _down = _most * (1 - math.exp(-_finger / _soft));
    notifyListeners();
    return by - (_finger - before);
  }

  /// The finger is gone.
  void release() {
    if (_finger == 0) return;
    _finger = 0;
    if (_down > _asks) {
      unawaited(_refresh());
    } else {
      _goTo(0);
    }
  }

  /// The page went from under the finger, which will not say that it is gone.
  void drop() {
    if (_gone || _finger == 0) return;
    _finger = 0;
    _goTo(0);
  }

  Future<void> _refresh() async {
    _reads = true;
    _goTo(_held);
    try {
      await onRefresh();
    } finally {
      _reads = false;
      if (!_gone) _goTo(0);
    }
  }

  void _goTo(double to) {
    if (still) {
      _down = to;
      return notifyListeners();
    }
    _from = _down;
    _to = to;
    _back
      ..duration = _curve.time
      ..forward(from: 0);
  }

  bool _gone = false;

  @override
  void dispose() {
    _gone = true;
    _back.dispose();
    super.dispose();
  }
}

/// The page's own movement, which gives the finger to [pull] at its top.
class PullPhysics extends ClampingScrollPhysics {
  const PullPhysics({required this.pull, super.parent});

  final HomePull pull;

  @override
  PullPhysics applyTo(ScrollPhysics? ancestor) =>
      PullPhysics(pull: pull, parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) => true;

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (!pull.holds && offset > 0) {
      // Up to the top first, and only what is over it pulls.
      final room = position.pixels - position.minScrollExtent;
      if (offset <= room) return offset;
      return room + pull.drag(offset - room);
    }
    return pull.holds ? pull.drag(offset) : offset;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) => pull.holds ? null : super.createBallisticSimulation(position, velocity);
}

/// The mark over the scene while it is pulled.
class PullMark extends StatelessWidget {
  const PullMark({super.key, required this.pull, required this.label});

  final HomePull pull;
  final String label;

  static const _size = 52.0;
  static const _mark = 25.0;

  /// The pull at which it begins to show, and to fill.
  static const _shows = 34.0;
  static const _fills = 26.0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: pull,
    builder: (context, _) {
      final down = pull.down;
      if (down <= _shows) return const SizedBox.shrink();
      final colors = Theme.of(context).extension<FoxColors>()!;
      return IgnorePointer(
        // smooth: one small mark.
        child: Opacity(
          opacity: share(down, _shows, 22),
          child: Transform.scale(
            scale: 0.6 + 0.4 * share(down, _shows, 26),
            child: Container(
              width: _size,
              height: _size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                boxShadow: [colors.float],
              ),
              child: FoxLoader(
                label: label,
                width: _mark,
                pulled: pull.reads ? null : share(down, _fills, 34),
              ),
            ),
          ),
        ),
      );
    },
  );
}
