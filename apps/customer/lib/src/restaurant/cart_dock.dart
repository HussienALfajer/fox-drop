import 'dart:async';

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../browsing/browsing.dart';
import '../cart/cart.dart';
import '../cart/cart_button.dart';
import '../fox/fox_head.dart';
import '../home/opening.dart';
import '../home/parts.dart';
import 'ember.dart';
import 'goal.dart';

/// Why no order can be taken, with the fox's face for it.
typedef _Block = ({String text, FoxFace face, bool calm});

/// What the card shows now; it keeps the last of it as it leaves.
typedef _Shown = ({Cart? cart, Goal? goal, _Block? block});

/// Over the foot of a restaurant's page (CU §9.1, §9.2, §10.2): the cart,
/// whosever it is, with what is left to the minimum order and to the free
/// delivery, or why no order can be taken once the page's own message is away.
/// It comes up with the first of them.
class CartDock extends ConsumerStatefulWidget {
  const CartDock({
    super.key,
    required this.page,
    required this.away,
    required this.height,
  });

  final RestaurantPage page;

  /// Whether the page's own message is out of sight.
  final ValueListenable<bool> away;

  /// It says here what it takes of the page's foot, with the space over it; 0
  /// while there is nothing in it.
  final ValueNotifier<double> height;

  @override
  ConsumerState<CartDock> createState() => _CartDockState();
}

class _CartDockState extends ConsumerState<CartDock>
    with TickerProviderStateMixin
    implements EmberEnd {
  static const _shortUnder = 10.0;
  static const _pad = 6.0;
  static const _radius = 36.0;
  static const _blockRadius = 30.0;

  /// How far under its place it begins, of its own height, so that its fade
  /// too is out of sight.
  static const _under = 1.25;

  /// How large the number is as an ember reaches it.
  static const _struck = 1.24;

  late final Embers _embers = ref.read(embersProvider);
  late final _up = AnimationController.unbounded(
    vsync: this,
    value: _shows ? 1 : 0,
  )..addStatusListener(_rested);
  late final _answer = AnimationController.unbounded(vsync: this, value: 1);

  /// Where the card stands, and the card itself, which moves in it.
  final _slot = GlobalKey();
  final _moving = GlobalKey();
  final _lines = GlobalKey();
  final _number = GlobalKey();

  /// Whether it is there, or on its way to be.
  late bool _shows = ref.read(cartProvider).value?.cart != null;
  _Shown? _last;

  /// The cart also while the cart's page is over it, when Riverpod stops what a
  /// widget watches: that page goes back into the bar as it is then.
  late final ProviderSubscription<Object?> _follows;

  @override
  void initState() {
    super.initState();
    _embers.add(this);
    _follows = ProviderScope.containerOf(
      context,
      listen: false,
    ).listen(cartProvider, (_, _) => setState(() {}));
  }

  @override
  void dispose() {
    _follows.close();
    _embers.remove(this);
    _up.dispose();
    _answer.dispose();
    super.dispose();
  }

  @override
  bool get inFront => mounted && (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  Offset? get place {
    RenderBox? box(GlobalKey key) =>
        key.currentContext?.findRenderObject() as RenderBox?;
    final (slot, moving, number) = (box(_slot), box(_moving), box(_number));
    if (slot == null || moving == null || number == null) return null;
    if (!slot.attached || !number.hasSize) return null;
    final middle = number.size.center(Offset.zero);
    return slot.localToGlobal(number.localToGlobal(middle, ancestor: moving));
  }

  @override
  void arrived() {
    if (!mounted) return;
    unawaited(
      _answer.animateWith(
        SpringSimulation(FoxMotion.settle, _struck, 1, 0, snapToEnd: true),
      ),
    );
  }

  void _rested(AnimationStatus status) {
    // Gone: what it kept showing leaves too.
    if (!_shows && !_up.isAnimating && mounted) setState(() => _last = null);
  }

  /// After each build: it moves when it has to, and says its height.
  void _after(bool shows, double under) {
    if (!mounted) return;
    if (shows != _shows) {
      _shows = shows;
      if (MediaQuery.disableAnimationsOf(context) || _covered(context)) {
        _up.value = shows ? 1 : 0;
        if (!shows) setState(() => _last = null);
      } else {
        unawaited(
          _up.animateWith(
            SpringSimulation(
              FoxMotion.soft,
              _up.value,
              shows ? 1 : 0,
              _up.velocity,
              snapToEnd: true,
            ),
          ),
        );
      }
    }
    // As it will be, also while it grows or comes.
    final lines = _lines.currentContext?.findRenderObject() as RenderBox?;
    widget.height.value = shows && lines != null
        ? lines.size.height + 2 * _pad + under + FoxSpace.lg
        : 0;
  }

  _Block? _blockOf(AppLocalizations l10n, Cart? cart) {
    final text = restaurantBlock(
      l10n,
      widget.page,
      ref.watch(serverClockProvider).now(),
    );
    if (text == null) return null;
    final state = widget.page.state.state.name;
    final shut = const {'closed', 'holiday'}.contains(state);
    return (
      // Over another restaurant's cart it would seem to be about that one.
      text: cart == null || cart.restaurantId == widget.page.id
          ? text
          : l10n.customerBlockedHere(widget.page.nameAr, text),
      face: shut
          ? FoxFace.asleep
          : state == 'busy'
          ? FoxFace.cooking
          : FoxFace.sorry,
      calm: shut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.read(cartProvider).value?.cart;
    final block = _blockOf(AppLocalizations.of(context), cart);
    // As over the tabs' bar: there is no room for more.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: ValueListenableBuilder(
        valueListenable: widget.away,
        builder: (context, away, _) => _dock(context, (
          cart: cart,
          goal: cart == null || block != null
              ? null
              : goalOf(cart, widget.page),
          block: away ? block : null,
        )),
      ),
    );
  }

  Widget _dock(BuildContext context, _Shown now) {
    final under =
        MediaQuery.paddingOf(context).bottom +
        (shortPhone(context) ? _shortUnder : FoxSpace.lg);
    final shows = now.cart != null || now.block != null;
    if (shows) _last = now;
    WidgetsBinding.instance.addPostFrameCallback((_) => _after(shows, under));
    final last = _last;
    if (last == null) return const SizedBox.shrink();
    final colors = Theme.of(context).extension<FoxColors>()!;
    return KeyedSubtree(
      key: _slot,
      child: IgnorePointer(
        ignoring: !shows,
        child: ExcludeSemantics(
          excluding: !shows,
          child: AnimatedBuilder(
            animation: _up,
            builder: (context, child) => FractionalTranslation(
              translation: Offset(0, (1 - _up.value) * _under),
              child: child,
            ),
            child: Stack(
              key: _moving,
              clipBehavior: Clip.none,
              children: [
                FootFade(color: colors.canvas),
                // The page is hidden there: a finger that misses the cart must
                // not press what it cannot see.
                const Positioned.fill(
                  child: MetaData(behavior: HitTestBehavior.opaque),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    left: _side(context),
                    right: _side(context),
                    bottom: under,
                  ),
                  child: _card(context, colors, last),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static double _side(BuildContext context) =>
      shortPhone(context) ? FoxSpace.md : FoxSpace.lg;

  /// The cart opens out of the whole card, whose foot has the same one.
  Widget _card(BuildContext context, FoxColors colors, _Shown shown) =>
      OpenFrom(
        radius: _radius,
        stands: true,
        builder: (context, open) => _opens(context, colors, shown, open),
      );

  Widget _opens(
    BuildContext context,
    FoxColors colors,
    _Shown shown,
    Future<void> Function(String path) open,
  ) {
    final lines = KeyedOnce(
      id: _lines,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (shown.block case final block?)
            Padding(
              padding: EdgeInsets.only(bottom: shown.cart == null ? 0 : _pad),
              child: _blockLine(colors, block, alone: shown.cart == null),
            )
          else if (shown.goal case final goal?)
            _FaceLine(
              key: const Key('goal'),
              face: goal.face,
              padding: const EdgeInsetsDirectional.fromSTEB(
                FoxSpace.md,
                FoxSpace.xs,
                _goalEnd,
                FoxSpace.sm,
              ),
              builder: (context, seen) => _GoalWords(goal: goal, seen: seen),
            ),
          if (shown.cart case final cart?)
            SizedBox(
              height: FoxSize.main,
              child: CartButton(
                cart: cart,
                word: AlignmentDirectional.centerStart,
                restaurant: cart.restaurantId == widget.page.id
                    ? null
                    : cart.restaurantName,
                floats: false,
                answer: _answer,
                numberKey: _number,
                open: open,
              ),
            ),
        ],
      ),
    );
    return DecoratedBox(
      key: const Key('cart-dock'),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: colors.line, width: FoxStroke.thin),
        boxShadow: [colors.float],
      ),
      child: Padding(
        padding: const EdgeInsets.all(_pad),
        child: MediaQuery.disableAnimationsOf(context) || _covered(context)
            ? lines
            : AnimatedSize(
                duration: FoxMotion.swap,
                curve: FoxMotion.out,
                // The button stays where the finger is.
                alignment: Alignment.bottomCenter,
                child: lines,
              ),
      ),
    );
  }

  static const _goalEnd = 14.0;

  Widget _blockLine(FoxColors colors, _Block block, {required bool alone}) {
    final (ground, ink) = block.calm
        ? (colors.sunken, colors.text)
        : (colors.warnGround, colors.warn);
    return DecoratedBox(
      key: const Key('dock-block'),
      decoration: BoxDecoration(
        color: ground,
        borderRadius: BorderRadius.circular(_blockRadius),
      ),
      child: _FaceLine(
        face: block.face,
        padding: EdgeInsetsDirectional.fromSTEB(
          FoxSpace.md,
          alone ? FoxSpace.sm : _pad,
          FoxSpace.lg,
          alone ? FoxSpace.sm : _pad,
        ),
        // smooth: a line or two of words, once for each face.
        builder: (context, seen) => FadeTransition(
          opacity: seen,
          child: Text(block.text, style: FoxType.label.copyWith(color: ink)),
        ),
      ),
    );
  }
}

/// Whether another page is over it: what changes meanwhile is simply there when
/// it is seen again.
bool _covered(BuildContext context) => !TickerMode.valuesOf(context).enabled;

/// The fox's head with words beside it. A new face comes with a hop and its
/// words with a fade; never the first one.
class _FaceLine extends StatefulWidget {
  const _FaceLine({
    super.key,
    required this.face,
    required this.padding,
    required this.builder,
  });

  final FoxFace face;
  final EdgeInsetsGeometry padding;

  /// The words, with how much of them is seen.
  final Widget Function(BuildContext context, Animation<double> seen) builder;

  @override
  State<_FaceLine> createState() => _FaceLineState();
}

class _FaceLineState extends State<_FaceLine> with TickerProviderStateMixin {
  static const _least = 0.6;
  static const _gap = 10.0;

  late final _hop = AnimationController.unbounded(vsync: this, value: 1);
  late final _seen = AnimationController(
    vsync: this,
    duration: FoxMotion.swap,
    value: 1,
  );

  @override
  void didUpdateWidget(_FaceLine old) {
    super.didUpdateWidget(old);
    if (old.face == widget.face ||
        MediaQuery.disableAnimationsOf(context) ||
        _covered(context)) {
      return;
    }
    unawaited(
      _hop.animateWith(
        SpringSimulation(FoxMotion.settle, _least, 1, 0, snapToEnd: true),
      ),
    );
    unawaited(_seen.forward(from: 0));
  }

  @override
  void dispose() {
    _hop.dispose();
    _seen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: widget.padding,
    child: Row(
      spacing: _gap,
      children: [
        SizedBox.square(
          dimension: FoxSize.touch,
          child: ScaleTransition(
            scale: _hop,
            child: TravelsFrom(
              radius: null,
              child: FoxHead(widget.face, size: FoxSize.touch),
            ),
          ),
        ),
        Expanded(child: widget.builder(context, _seen)),
      ],
    ),
  );
}

/// What is left, and the bar that fills with it.
class _GoalWords extends StatelessWidget {
  const _GoalWords({required this.goal, required this.seen});

  final Goal goal;
  final Animation<double> seen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<FoxColors>()!;
    final amount = fromLeft(l10n.formatMoney(goal.left, goal.currency));
    final style = FoxType.label.copyWith(color: colors.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: FoxSpace.sm,
      children: [
        // smooth: one line of words, once for each face.
        FadeTransition(
          opacity: seen,
          child: switch (goal.kind) {
            GoalKind.minimum => _strong(
              l10n.customerBelowMinimum(amount),
              amount,
              style,
            ),
            GoalKind.free => _strong(
              l10n.customerFreeDeliveryProgress(amount),
              amount,
              style,
            ),
            GoalKind.reached => Row(
              spacing: FoxSpace.sm,
              children: [
                FoxIcon(FoxGlyph.check, size: FoxSize.iconSm, color: colors.ok),
                Expanded(
                  child: Text(
                    l10n.customerFreeDeliveryReached,
                    style: style.copyWith(color: colors.ok),
                  ),
                ),
              ],
            ),
          },
        ),
        _Track(goal: goal),
      ],
    );
  }

  /// [words] with [amount] in it bold.
  static Widget _strong(String words, String amount, TextStyle style) {
    final at = words.indexOf(amount);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: words.substring(0, at)),
          TextSpan(
            text: amount,
            style: style.copyWith(fontWeight: FoxType.bold),
          ),
          TextSpan(text: words.substring(at + amount.length)),
        ],
      ),
    );
  }
}

/// The bar from the start side. It moves to its new share, but begins at once
/// at the share of another goal: the two are not of one length.
class _Track extends StatefulWidget {
  const _Track({required this.goal});

  final Goal goal;

  @override
  State<_Track> createState() => _TrackState();
}

class _TrackState extends State<_Track> with SingleTickerProviderStateMixin {
  static const _high = 6.0;

  late final _share = AnimationController.unbounded(
    vsync: this,
    value: widget.goal.share,
  );

  @override
  void didUpdateWidget(_Track old) {
    super.didUpdateWidget(old);
    final share = widget.goal.share;
    if (share == old.goal.share) return;
    final another =
        (old.goal.kind == GoalKind.minimum) !=
        (widget.goal.kind == GoalKind.minimum);
    if (another ||
        MediaQuery.disableAnimationsOf(context) ||
        _covered(context)) {
      _share.value = share;
      return;
    }
    unawaited(
      _share.animateWith(
        SpringSimulation(
          FoxMotion.sheet,
          _share.value,
          share,
          _share.velocity,
          snapToEnd: true,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _share.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    Widget bar(Color color, {Key? key}) => DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(FoxRadius.full),
      ),
      child: const SizedBox.expand(),
    );
    final fill = bar(colors.action, key: const Key('goal-fill'));
    return SizedBox(
      key: const Key('goal-track'),
      height: _high,
      child: Stack(
        children: [
          bar(colors.divider),
          AnimatedBuilder(
            animation: _share,
            child: fill,
            builder: (context, child) => FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: _share.value.clamp(0, 1),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
