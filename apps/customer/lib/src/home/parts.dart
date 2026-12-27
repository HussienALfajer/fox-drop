import 'dart:math' as math;

import 'package:core_l10n/core_l10n.dart';
import 'package:core_ui/core_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../fox/fox.dart';
import '../fox/fox_scene.dart';

/// Below this height a phone is short, as over the bar and the sign-in.
bool shortPhone(BuildContext context) =>
    MediaQuery.sizeOf(context).height < 700;

/// How high one line of [style] is with the phone's text. The size alone goes
/// through the scaler: Android makes a larger number grow less.
double lineHeight(BuildContext context, TextStyle style) =>
    (MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!)
        .ceilToDouble();

/// [text] read from the left in the middle of Arabic: a range of numbers, or an
/// amount with its sign.
String fromLeft(String text) => '\u2066$text\u2069';

/// How high [text] stands in [width], over [lines] lines at most.
double textHeight(
  BuildContext context,
  String text,
  TextStyle style, {
  double width = double.infinity,
  int lines = 1,
}) => _laid(context, text, style, width, lines).height;

/// How wide [text] is in one line.
double textWidth(BuildContext context, String text, TextStyle style) =>
    _laid(context, text, style, double.infinity, 1).width.ceilToDouble();

/// [style] in the largest size, of a few under its own, in which [text] is whole
/// in [lines] lines of [width].
TextStyle fitted(
  BuildContext context,
  String text,
  TextStyle style, {
  required double width,
  required int lines,
}) {
  const least = 0.7;
  final widest = text
      .split(' ')
      .reduce(
        (a, b) =>
            textWidth(context, a, style) > textWidth(context, b, style) ? a : b,
      );
  TextStyle at(double part) => style.copyWith(fontSize: style.fontSize! * part);
  for (var part = 1.0; part > least; part -= 0.05) {
    final tried = at(part);
    // As high without a limit: nothing is left out. No word is cut in two.
    if (textWidth(context, widest, tried) <= width &&
        textHeight(context, text, tried, width: width, lines: lines + 1) <=
            textHeight(context, text, tried, width: width, lines: lines)) {
      return tried;
    }
  }
  return at(least);
}

Size _laid(
  BuildContext context,
  String text,
  TextStyle style,
  double width,
  int lines,
) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: lines,
  )..layout(maxWidth: width);
  final size = painter.size;
  painter.dispose();
  return size;
}

/// Words that change while they are looked at: the old ones rise and fade, then
/// the new ones come up into their place.
class ChangingText extends StatelessWidget {
  const ChangingText(
    this.text, {
    super.key,
    required this.style,
    this.lines = 1,
  });

  final String text;
  final TextStyle style;
  final int lines;

  static const _rise = 10.0;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : FoxMotion.swap,
    switchInCurve: FoxMotion.out,
    switchOutCurve: FoxMotion.out.flipped,
    layoutBuilder: (now, before) => Stack(
      alignment: AlignmentDirectional.topStart,
      children: [...before, ?now],
    ),
    transitionBuilder: (child, shown) => AnimatedBuilder(
      animation: shown,
      child: child,
      builder: (context, child) => Opacity(
        opacity: (shown.value * 2 - 1).clamp(0, 1),
        child: Transform.translate(
          offset: Offset(
            0,
            (child!.key == ValueKey(text) ? _rise : -_rise) * (1 - shown.value),
          ),
          child: child,
        ),
      ),
    ),
    child: Text(
      text,
      key: ValueKey(text),
      maxLines: lines,
      overflow: TextOverflow.ellipsis,
      style: style,
    ),
  );
}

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

/// The top of a page that was opened from the home: the way back and its name,
/// on the page's own ground.
class PageTop extends StatelessWidget {
  const PageTop({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    return ColoredBox(
      color: colors.canvas,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: FoxSpace.lg,
          vertical: FoxSpace.sm,
        ),
        child: Row(
          spacing: FoxSpace.sm,
          children: [
            FoxRoundButton(
              key: const Key('page-back'),
              glyph: FoxGlyph.chevronRight,
              label: AppLocalizations.of(context).customerBack,
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/'),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: FoxType.heading.copyWith(color: colors.text),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
  const BadNote(this.text, {super.key, this.floats = false});

  final String text;

  /// Whether it is over the page, and not a part of it.
  final bool floats;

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
        boxShadow: floats ? [colors.float] : null,
      ),
      child: FoxNote(text, tone: FoxNoteTone.bad),
    );
  }
}

/// Shows a text over the page for a while, near the tabs' bar; ready for after
/// a wait in which [context] may go.
void Function(String text) badNoteOn(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  final colors = Theme.of(context).extension<FoxColors>()!;
  return (text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.surface.withValues(alpha: 0),
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.symmetric(
          horizontal: FoxSpace.lg,
          vertical: FoxSpace.sm,
        ),
        content: BadNote(text, floats: true),
      ),
    );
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

/// Nothing in a part of a page, as [EmptyView] says it of a whole one.
class EmptyPart extends StatelessWidget {
  const EmptyPart({
    super.key,
    required this.scene,
    required this.title,
    this.line,
    this.action,
    this.onAction,
  });

  final FoxScene scene;
  final String title;
  final String? line;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<FoxColors>()!;
    // On a short phone the button stays clear of the bar.
    final gap = shortPhone(context) ? FoxSpace.sm : FoxSpace.lg;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        FoxSpace.lg,
        FoxSpace.sm,
        FoxSpace.lg,
        0,
      ),
      child: Column(
        children: [
          _Picture(scene, part: true),
          SizedBox(height: gap),
          Semantics(
            header: true,
            child: EvenTitle(
              title,
              centred: true,
              style: FoxType.name.copyWith(color: colors.text),
            ),
          ),
          if (line case final line?)
            Text(
              line,
              textAlign: TextAlign.center,
              style: FoxType.body.copyWith(color: colors.text2),
            ),
          if (action case final action?) ...[
            SizedBox(height: gap),
            FoxButton(
              kind: FoxButtonKind.outline,
              wide: false,
              label: action,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

/// Him in front of the sun, on a card of sky.
class _Picture extends StatelessWidget {
  const _Picture(this.scene, {this.part = false});

  final FoxScene scene;

  /// Lower, among other things.
  final bool part;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FoxColors>()!;
    final night = theme.brightness == Brightness.dark;
    final (height, fox, sun) = switch ((part, shortPhone(context))) {
      (false, true) => (196.0, 184.0, 210.0),
      (false, false) => (256.0, 240.0, 270.0),
      (true, true) => (116.0, 112.0, 130.0),
      (true, false) => (178.0, 168.0, 190.0),
    };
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
