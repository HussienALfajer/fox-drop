import 'dart:async';
import 'dart:math' as math;

import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The cart's number on a restaurant's page, where an ember ends.
abstract interface class EmberEnd {
  BuildContext get context;

  /// Whether its page is the one in front.
  bool get inFront;

  /// The number's middle on the screen once it is laid out, where it stands
  /// when nothing moves.
  Offset? get place;

  /// The number answers.
  void arrived();
}

/// The way from what was pressed to the cart on the restaurant's page, also
/// from a page over it.
class Embers {
  final _ends = <EmberEnd>[];

  void add(EmberEnd end) => _ends.add(end);
  void remove(EmberEnd end) => _ends.remove(end);

  /// Sends one from [from], a place on the screen, to the page in front; none
  /// with reduced motion, or where no cart is shown.
  void fly(Offset from) {
    final end = _ends.where((end) => end.inFront).lastOrNull;
    if (end == null || MediaQuery.disableAnimationsOf(end.context)) return;
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _Ember(
        from: from,
        end: end,
        onDone: () => entry
          ..remove()
          ..dispose(),
      ),
    );
    Overlay.of(end.context, rootOverlay: true).insert(entry);
  }
}

final embersProvider = Provider((_) => Embers());

class _Ember extends StatefulWidget {
  const _Ember({required this.from, required this.end, required this.onDone});

  final Offset from;
  final EmberEnd end;
  final VoidCallback onDone;

  @override
  State<_Ember> createState() => _EmberState();
}

class _EmberState extends State<_Ember> with SingleTickerProviderStateMixin {
  static const _side = FoxSpace.lg;

  /// How far over the straight way it goes.
  static const _arc = 70.0;

  /// Its size at the end, of what it is at first.
  static const _least = 0.55;

  /// The last share of the time, in which it goes out.
  static const _out = 0.1;

  /// The cart comes with the first thing in it: how many frames it is waited
  /// for.
  static const _patience = 30;

  late final _way = AnimationController(vsync: this, duration: FoxMotion.close)
    ..addListener(_look);
  Offset? _to;
  int _waited = 0;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _begin());
  }

  void _begin() {
    if (!mounted || _done) return;
    if (!widget.end.inFront || _waited++ > _patience) return _end();
    _to = widget.end.place;
    if (_to == null) {
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _begin())
        ..scheduleFrame();
      return;
    }
    unawaited(_way.forward());
  }

  void _look() {
    if (_done) return;
    if (!widget.end.inFront) return _end();
    if (!_way.isCompleted) return;
    widget.end.arrived();
    _end();
  }

  void _end() {
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).extension<FoxColors>()!.action;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topLeft,
        child: AnimatedBuilder(
          animation: _way,
          builder: (context, _) {
            final way = FoxMotion.out.transform(_way.value);
            final at =
                Offset.lerp(widget.from, _to ?? widget.from, way)! -
                Offset(0, _arc * math.sin(math.pi * way));
            final left = ((1 - _way.value) / _out).clamp(0.0, 1.0);
            return Transform.translate(
              offset: at - const Offset(_side / 2, _side / 2),
              child: Transform.scale(
                scale: 1 - (1 - _least) * way,
                child: DecoratedBox(
                  key: const Key('ember'),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: left),
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.square(dimension: _side),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
