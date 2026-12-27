import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox.dart';
import '../fox/fox_scene.dart';

/// Below this height a phone is short, as over the bar and the sign-in.
bool shortPhone(BuildContext context) =>
    MediaQuery.sizeOf(context).height < 700;

/// The name at the top of a tab, on the page's own ground: the bar below is the
/// way out, so it has no arrow.
AppBar tabTitle(BuildContext context, String title) {
  final colors = Theme.of(context).extension<FoxColors>()!;
  return AppBar(
    automaticallyImplyLeading: false,
    backgroundColor: colors.canvas,
    title: Text(title),
  );
}

/// A title that needs two lines breaks near its middle: no word is left alone
/// on the second.
class EvenTitle extends StatelessWidget {
  const EvenTitle(
    this.text, {
    super.key,
    required this.style,
    this.centred = false,
  });

  final String text;
  final TextStyle style;
  final bool centred;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Align(
      alignment: centred ? Alignment.center : AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _width(context, box.maxWidth)),
        child: Text(
          text,
          textAlign: centred ? TextAlign.center : null,
          style: style,
        ),
      ),
    ),
  );

  /// The least width that needs no line more than [most] does.
  double _width(BuildContext context, double most) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(style),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: most);
    final height = painter.height;
    var (short, enough) = (0.0, painter.width.ceilToDouble());
    if (painter.computeLineMetrics().length > 1) {
      while (enough - short > 1) {
        final width = ((short + enough) / 2).ceilToDouble();
        if (width == enough) break;
        painter.layout(maxWidth: width);
        // A word wider than the line is cut in it, not kept whole.
        if (painter.height > height || painter.minIntrinsicWidth > width) {
          short = width;
        } else {
          enough = width;
        }
      }
    }
    painter.dispose();
    return math.min(enough, most);
  }
}

/// What went wrong, on its own ground.
class BadNote extends StatelessWidget {
  const BadNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: FoxSpace.lg,
        vertical: shortPhone(context) ? FoxSpace.sm : FoxSpace.md,
      ),
      decoration: BoxDecoration(
        color: colors.badGround,
        borderRadius: BorderRadius.circular(FoxRadius.md),
      ),
      child: FoxNote(text, tone: FoxNoteTone.bad),
    );
  }
}

/// A question to a guest with «تسجيل الدخول» beside it, under a thin line.
class SignInLine extends StatelessWidget {
  const SignInLine({super.key, required this.text, required this.onSignIn});

  final String text;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return Container(
      padding: const EdgeInsets.only(top: FoxSpace.xs),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.divider, width: FoxStroke.thin),
        ),
      ),
      child: Row(
        spacing: FoxSpace.sm,
        children: [
          Expanded(
            child: Text(
              text,
              style: FoxType.label.copyWith(color: colors.text2),
            ),
          ),
          FoxButton(
            key: const Key('place-sign-in'),
            kind: FoxButtonKind.quiet,
            wide: false,
            label: AppLocalizations.of(context).signInTitle,
            onPressed: onSignIn,
          ),
        ],
      ),
    );
  }
}

/// A screen with nothing in it yet: the fox says so himself, with the way out
/// (docs/brand/README.md, «Every empty screen has the fox»).
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.scene,
    required this.title,
    required this.line,
    required this.action,
    this.glyph,
    required this.onAction,
  });

  final FoxScene scene;
  final String title;
  final String line;
  final String action;
  final FoxGlyph? glyph;
  final VoidCallback onAction;

  static const _least = 220.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        FoxSpace.lg,
        FoxSpace.sm,
        FoxSpace.lg,
        FoxSpace.lg + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _Picture(scene),
        const SizedBox(height: FoxSpace.lg),
        Semantics(
          header: true,
          child: EvenTitle(
            title,
            centred: true,
            style: FoxType.name.copyWith(color: colors.text),
          ),
        ),
        Text(
          line,
          textAlign: TextAlign.center,
          style: FoxType.body.copyWith(color: colors.text2),
        ),
        const SizedBox(height: FoxSpace.lg),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _least),
            child: IntrinsicWidth(
              child: FoxButton(
                glyph: glyph,
                label: action,
                onPressed: onAction,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Him in front of the sun, on a card of sky.
class _Picture extends StatelessWidget {
  const _Picture(this.scene);

  final FoxScene scene;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final night = theme.brightness == Brightness.dark;
    final (height, fox, sun) = shortPhone(context)
        ? (196.0, 184.0, 210.0)
        : (256.0, 240.0, 270.0);
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.tintSky,
        borderRadius: BorderRadius.circular(FoxRadius.lg),
      ),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            bottom: -(sun - fox) - FoxSpace.xl,
            child: Container(
              width: sun,
              height: sun,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: night
                    ? colors.text2.withValues(alpha: 0.28)
                    : colors.tintButter,
              ),
            ),
          ),
          Positioned(
            bottom: -FoxSpace.xs,
            child: SizedBox.square(
              dimension: fox,
              child: Fox(scene: scene),
            ),
          ),
        ],
      ),
    );
  }
}
