import 'package:material_ui/material_ui.dart';

import 'generated/tokens.dart';

/// The places of what is on its way, in [FoxBone]s that breathe together.
class FoxSkeleton extends StatefulWidget {
  const FoxSkeleton({super.key, required this.child});

  final Widget child;

  @override
  State<FoxSkeleton> createState() => _FoxSkeletonState();
}

class _FoxSkeletonState extends State<FoxSkeleton>
    with SingleTickerProviderStateMixin {
  static const _faint = 0.55;

  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final _strength = _breath
      .drive(CurveTween(curve: Curves.easeInOut))
      .drive(Tween(begin: 1.0, end: _faint));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.value = 0;
    } else {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // smooth: a few flat shapes, only while a page waits.
    child: FadeTransition(opacity: _strength, child: widget.child),
  );
}

/// One place that waits: as wide as it may be when [width] is null.
class FoxBone extends StatelessWidget {
  const FoxBone({
    super.key,
    this.width,
    required this.height,
    this.radius = FoxRadius.sm,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width ?? double.infinity,
    height: height,
    decoration: BoxDecoration(
      color: Theme.of(context).extension<FoxColors>()!.sunken,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}
