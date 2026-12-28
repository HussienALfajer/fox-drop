import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';
import 'icons.dart';
import 'press.dart';

/// A place of the bar: its icon and its word.
typedef FoxNavPlace = ({FoxGlyph glyph, String label});

/// The floating bar at the bottom of an app: the first place in a circle of
/// its own, the others in one pill. The chosen one is in a ball that holds its
/// icon and its word. To move, the ball closes to an ember, the ember flies,
/// and opens where it was pressed; pressed again on its way, it goes on from
/// where it is.
///
/// It stands over the page: as a `Scaffold`'s bar, with `extendBody`, the page
/// goes on under it.
class FoxNavBar extends StatefulWidget {
  const FoxNavBar({
    super.key,
    required this.places,
    required this.chosen,
    required this.onChosen,
    this.ground,
    this.keyOf,
  });

  final List<FoxNavPlace> places;
  final int chosen;

  /// Called for the one already chosen too: the page then goes to its top.
  final ValueChanged<int> onChosen;

  /// What the page fades into behind the bar; null when nothing scrolls there.
  final Color? ground;

  /// A key for each place's button.
  final Key? Function(int place)? keyOf;

  /// Below this height a phone is short, and the bar lower.
  static const _short = 700.0;

  @override
  State<FoxNavBar> createState() => _FoxNavBarState();
}

class _FoxNavBarState extends State<FoxNavBar>
    with SingleTickerProviderStateMixin {
  late final _hop = AnimationController(
    vsync: this,
    duration: FoxMotion.close,
    value: 1,
  );

  /// Where the ball was when the hop began: as a share of the places' order,
  /// so it keeps its meaning when the phone turns.
  late _Ball _from = _Ball.at(widget.chosen.toDouble());

  _Ball get _ball => _from.hop(widget.chosen.toDouble(), _hop.value);

  @override
  void didUpdateWidget(FoxNavBar old) {
    super.didUpdateWidget(old);
    if (old.chosen == widget.chosen) return;
    _from = _from.hop(old.chosen.toDouble(), _hop.value);
    if (MediaQuery.disableAnimationsOf(context)) {
      _hop.value = 1;
    } else {
      _hop.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _hop.value = 1;
  }

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final short = MediaQuery.sizeOf(context).height < FoxNavBar._short;
    // The words grow with the phone's text up to the 130% of CU §4.6; the bar
    // has no room for more.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Builder(
        builder: (context) {
          final size = _Sizes(
            short: short,
            large: MediaQuery.textScalerOf(context).scale(1) > 1.1,
          );
          return Padding(
            padding: EdgeInsets.only(
              left: FoxSpace.lg,
              right: FoxSpace.lg,
              bottom: math.max(
                short ? FoxSpace.sm : FoxSpace.lg,
                MediaQuery.viewPaddingOf(context).bottom + FoxSpace.xs,
              ),
            ),
            child: SizedBox(
              height: size.bar,
              child: LayoutBuilder(
                builder: (context, box) => _bar(colors, size, box.maxWidth),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _bar(FoxColors colors, _Sizes size, double width) {
    final count = widget.places.length;
    final rest = width - size.first - size.gap;
    final each = rest / (count - 1);
    // The middle of a place, from the start of the bar; between two of them,
    // on the way from one to the other.
    double middle(double place) {
      double of(int n) =>
          n == 0 ? size.first / 2 : size.first + size.gap + each * (n - 0.5);
      final low = place.floor().clamp(0, count - 1);
      final high = place.ceil().clamp(0, count - 1);
      return of(low) + (of(high) - of(low)) * (place - low);
    }

    Widget ground({double? start, double? end, double? width}) =>
        PositionedDirectional(
          top: 0,
          bottom: 0,
          start: start,
          end: end,
          width: width,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(FoxRadius.full),
              border: Border.all(color: colors.line, width: FoxStroke.thin),
              boxShadow: [colors.float],
            ),
          ),
        );

    return Semantics(
      role: SemanticsRole.tabBar,
      container: true,
      explicitChildNodes: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (widget.ground case final ground?)
            Positioned(
              left: -FoxSpace.lg,
              right: -FoxSpace.lg,
              top: -FoxSpace.lg,
              bottom: -FoxSpace.xxl,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      stops: const [0.62, 1],
                      colors: [ground, ground.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
          ground(start: 0, width: size.first),
          ground(start: size.first + size.gap, end: 0),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _hop,
              builder: (context, _) {
                final ball = _ball;
                final at = middle(ball.place);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    PositionedDirectional(
                      start: at - size.ball.width / 2,
                      top: (size.bar - size.ball.height) / 2,
                      width: size.ball.width,
                      height: size.ball.height,
                      child: Transform.translate(
                        offset: Offset(0, ball.lift),
                        child: Transform.scale(
                          scale: ball.scale,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Color.lerp(
                                colors.pick,
                                colors.action,
                                ball.heat,
                              ),
                              borderRadius: BorderRadius.circular(
                                FoxRadius.full,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (final (n, place) in widget.places.indexed)
                      PositionedDirectional(
                        start: n == 0
                            ? 0
                            : size.first + size.gap + each * (n - 1),
                        width: n == 0 ? size.first : each,
                        top: 0,
                        bottom: 0,
                        child: _Place(
                          key: widget.keyOf?.call(n),
                          place: place,
                          number: n + 1,
                          count: count,
                          chosen: n == widget.chosen,
                          // How much of the ball is under it.
                          held: ball.over(
                            (middle(n.toDouble()) - at).abs(),
                            size.ball.width,
                          ),
                          icon: size.icon,
                          onPressed: () => widget.onChosen(n),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The drawing's sizes, for a tall and a short phone and for large text.
class _Sizes {
  _Sizes({required bool short, required bool large})
    : bar = short ? 66 : 74,
      first = large ? 88 : (short ? 66 : 74),
      gap = FoxSpace.sm,
      icon = short ? 23 : 26,
      ball = Size(
        large ? (short ? 74 : 76) : (short ? 58 : 66),
        short ? 58 : 66,
      );

  final double bar;

  /// The width of the first place's own circle.
  final double first;
  final double gap;

  /// The height an icon stands in, over its word.
  final double icon;
  final Size ball;
}

/// The ball at a moment: its place among the others, how far it is lifted,
/// and its size.
class _Ball {
  const _Ball(this.place, this.lift, this.scale);
  const _Ball.at(double place) : this(place, 0, 1);

  final double place;
  final double lift;
  final double scale;

  static const _ember = 0.2;
  static const _height = 12.0;

  /// On its way from here to [to], [t] of the time gone: it has closed by a
  /// quarter of it, flies, and opens in the last two fifths.
  _Ball hop(double to, double t) {
    if (t >= 1) return _Ball.at(to);
    final flown = ((t - 0.16) / 0.52).clamp(0.0, 1.0);
    final open = ((t - 0.62) / 0.38).clamp(0.0, 1.0);
    return _Ball(
      place + (to - place) * flown * flown * (3 - 2 * flown),
      lift * (1 - t) - _height * math.sin(math.pi * flown),
      t < 0.62
          ? scale + (_ember - scale) * (t / 0.24).clamp(0, 1)
          : _ember +
                (1 - _ember) * (1 - math.pow(1 - open, 3)) +
                0.08 * math.sin(math.pi * open),
    );
  }

  /// How much of the ember's orange it has.
  double get heat => ((0.75 - scale) / 0.4).clamp(0, 1);

  /// How much it holds a place whose middle is [away] from its own.
  double over(double away, double width) {
    const reach = 14.0;
    final shared = math.min(width / 2, reach + away);
    final under = (shared - math.max(-width / 2, away - reach)) / (2 * reach);
    return under.clamp(0.0, 1.0) * (scale * 1.6 - 0.6).clamp(0.0, 1.0);
  }
}

class _Place extends StatelessWidget {
  const _Place({
    super.key,
    required this.place,
    required this.number,
    required this.count,
    required this.chosen,
    required this.held,
    required this.icon,
    required this.onPressed,
  });

  final FoxNavPlace place;

  /// Its place among the others, for a screen reader.
  final int number;
  final int count;
  final bool chosen;

  /// How much of it the ball holds, from 0 to 1.
  final double held;
  final double icon;
  final VoidCallback onPressed;

  /// How high the chosen icon hops as the ball opens under it.
  static const _rise = 6.0;

  /// The word's line, closer than a caption's: the ball is round.
  static const _line = 18 / 13;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final ink = Color.lerp(colors.text2, colors.onPick, held)!;
    return FoxPress(
      label: place.label,
      value: MaterialLocalizations.of(context)
          .tabLabel(tabIndex: number, tabCount: count),
      selected: chosen,
      role: SemanticsRole.tab,
      onPressed: onPressed,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: icon,
            child: Transform.translate(
              offset: Offset(0, chosen ? -_rise * math.sin(math.pi * held) : 0),
              // In the ball it has one colour: the ember goes out on the way.
              child: Stack(
                children: [
                  if (held < 1)
                    // smooth: one icon.
                    Opacity(
                      opacity: 1 - held,
                      child: FoxIcon(place.glyph, color: ink),
                    ),
                  if (held > 0)
                    // smooth: one icon.
                    Opacity(
                      opacity: held,
                      child: FoxIcon(place.glyph, color: ink, ember: false),
                    ),
                ],
              ),
            ),
          ),
          Text(
            place.label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: FoxType.caption.copyWith(
              color: ink,
              fontWeight: chosen ? FoxType.bold : null,
              height: _line,
            ),
          ),
        ],
      ),
    );
  }
}
