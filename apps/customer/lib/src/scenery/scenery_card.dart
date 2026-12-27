import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The surface under the scenery. It takes its content's height, up to [most],
/// and then scrolls; one content leaves as the next, with another key, arrives
/// in its place.
class SceneryCard extends StatelessWidget {
  const SceneryCard({
    super.key,
    required this.most,
    required this.small,
    required this.child,
  });

  final double most;
  final bool small;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    final still = MediaQuery.disableAnimationsOf(context);
    final above = small ? FoxSpace.lg : FoxSpace.xl;
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        FoxSpace.lg,
        above,
        FoxSpace.lg,
        FoxSpace.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: AnimatedSwitcher(
        duration: still ? Duration.zero : FoxMotion.close,
        reverseDuration: still ? Duration.zero : FoxMotion.fade,
        switchInCurve: FoxMotion.out,
        layoutBuilder: (now, before) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (final each in before)
              PositionedDirectional(
                top: 0,
                start: 0,
                end: 0,
                child: IgnorePointer(child: ExcludeSemantics(child: each)),
              ),
            SizedBox(width: double.infinity, child: now),
          ],
        ),
        transitionBuilder: (child, shown) => FadeTransition(
          opacity: shown,
          child: AnimatedBuilder(
            animation: shown,
            builder: (context, child) => Transform.translate(
              offset: Offset(0, FoxSpace.lg * (1 - shown.value)),
              child: child,
            ),
            child: child,
          ),
        ),
        child: child,
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: double.infinity, maxHeight: most),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(FoxRadius.xl),
        ),
        // It cannot take its size at once: without motion it is not there.
        child: still
            ? content
            : AnimatedSize(
                duration: FoxMotion.close,
                curve: FoxMotion.out,
                alignment: Alignment.topCenter,
                child: content,
              ),
      ),
    );
  }
}
