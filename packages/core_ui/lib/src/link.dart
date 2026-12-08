import 'package:core_theme/core_theme.dart';
import 'package:flutter/material.dart';

import 'fox_box_shape.dart';
import 'fox_icon.dart';
import 'generated/fox_icons.dart';

/// The kinds of [FoxLink] (docs/design/06-components.md, "Link").
enum FoxLinkKind {
  /// A bold label on its own, with an optional chevron: «عرض الكل».
  standalone,

  /// Underlined, the size of the text around it: «شروط الاستخدام».
  inline,
}

/// The registry's «Link»: it always goes somewhere; an action done in place
/// is a [FoxButtonTone.text] button. Disabled when [onPressed] is null. Read
/// as a link.
class FoxLink extends StatelessWidget {
  const FoxLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = FoxLinkKind.standalone,
    this.chevron = FoxIcons.chevronLeft,
    this.statesController,
    this.focusNode,
    this.autofocus = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final FoxLinkKind kind;

  /// The arrow after a standalone link's label; null hides it. An inline
  /// link has none.
  final FoxIconData? chevron;
  final WidgetStatesController? statesController;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => FoxPressable(
    onPressed: onPressed,
    link: true,
    statesController: statesController,
    focusNode: focusNode,
    autofocus: autofocus,
    // An inline link sits in a line of text: growing it to 48 would open the
    // line.
    minTouch: kind == FoxLinkKind.inline ? null : FoxSize.size48,
    builder: (context, states) => _draw(context, states),
  );

  Widget _draw(BuildContext context, Set<WidgetState> states) {
    final colors = foxColorsOf(context);
    final disabled = states.contains(WidgetState.disabled);
    final pressed = !disabled && states.contains(WidgetState.pressed);
    final direction = Directionality.of(context);
    // On the track a label turns text/primary (06-components.md, "Shape and
    // states").
    final color = disabled
        ? colors.textSecondary
        : pressed
        ? colors.textPrimary
        : colors.textAccent;
    final Widget text = switch (kind) {
      FoxLinkKind.standalone => Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: FoxTextStyles.labelLg.copyWith(color: color),
      ),
      FoxLinkKind.inline => _Underlined(
        label,
        style: FoxTextStyles.bodyMdUnderline.copyWith(
          color: color,
          decoration: TextDecoration.none,
        ),
      ),
    };
    final radius = foxBoxRadius(FoxRadius.radiusXs, direction);
    return CustomPaint(
      painter: FoxBoxPainter(
        borderRadius: radius,
        ringRadius: radius,
        fill: pressed ? colors.bgTrack : null,
        fillOutset: const EdgeInsets.symmetric(horizontal: FoxSpace.space6),
        ring: states.contains(WidgetState.focused)
            ? colors.borderSelected
            : null,
        ringOutset: const EdgeInsets.symmetric(horizontal: FoxSpace.space4),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: FoxSpace.space4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: FoxSpace.space2,
          children: [
            text,
            if (kind == FoxLinkKind.standalone)
              if (chevron case final chevron?)
                FoxIcon(
                  chevron,
                  size: FoxSize.size16,
                  glyph: disabled ? colors.textSecondary : color,
                  ember: disabled ? colors.textSecondary : colors.iconBrand,
                ),
          ],
        ),
      ),
    );
  }
}

/// Text with the underline of `body/md-underline`: TextStyle has no offset,
/// so the line is drawn here, [FoxTextStyles.bodyMdUnderlineOffset] below the
/// baseline and [FoxTextStyles.bodyMdUnderlineThickness] thick, with no gaps.
class _Underlined extends StatelessWidget {
  const _Underlined(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _UnderlinePainter(
      text,
      style,
      Directionality.of(context),
      MediaQuery.textScalerOf(context),
    ),
    child: Text(text, maxLines: 1, softWrap: false, style: style),
  );
}

class _UnderlinePainter extends CustomPainter {
  _UnderlinePainter(this.text, this.style, this.direction, this.scaler);

  final String text;
  final TextStyle style;
  final TextDirection direction;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final baseline = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    painter.dispose();
    const thickness = FoxTextStyles.bodyMdUnderlineThickness;
    final y = baseline + FoxTextStyles.bodyMdUnderlineOffset + thickness / 2;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = style.color!
        ..strokeWidth = thickness,
    );
  }

  @override
  bool shouldRepaint(_UnderlinePainter old) =>
      old.text != text ||
      old.style != style ||
      old.direction != direction ||
      old.scaler != scaler;
}
