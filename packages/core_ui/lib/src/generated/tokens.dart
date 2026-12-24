// dart format off
// Generated from packages/tokens/tokens.json by pnpm generate:tokens. Do not edit.
import 'package:material_ui/material_ui.dart';

/// The colours by role; read them with `Theme.of(context).extension<FoxColors>()`.
@immutable
class FoxColors extends ThemeExtension<FoxColors> {
  const FoxColors({
    required this.canvas,
    required this.surface,
    required this.sunken,
    required this.text,
    required this.text2,
    required this.action,
    required this.onAction,
    required this.pick,
    required this.onPick,
    required this.line,
    required this.divider,
    required this.outline,
    required this.tintPeach,
    required this.tintEmber,
    required this.tintButter,
    required this.tintSky,
    required this.ok,
    required this.okGround,
    required this.bad,
    required this.badGround,
    required this.warn,
    required this.warnGround,
    required this.alarm,
    required this.onAlarm,
    required this.info,
    required this.infoGround,
    required this.scrim,
    required this.float,
  });

  static const day = FoxColors(
    canvas: Color(0xfffffaed),
    surface: Color(0xffffffff),
    sunken: Color(0xfff6efe1),
    text: Color(0xff03428e),
    text2: Color(0xff5b6b8c),
    action: Color(0xffff6e31),
    onAction: Color(0xffffffff),
    pick: Color(0xff03428e),
    onPick: Color(0xffffffff),
    line: Color(0xffe0d2b4),
    divider: Color(0xffeadfc9),
    outline: Color(0xff5b6b8c),
    tintPeach: Color(0xffffddbf),
    tintEmber: Color(0xffffc09c),
    tintButter: Color(0xffffedb0),
    tintSky: Color(0xffc9d9f6),
    ok: Color(0xff1e7b3c),
    okGround: Color(0xffe5f4ea),
    bad: Color(0xffc4281c),
    badGround: Color(0xfffdecea),
    warn: Color(0xff9a5b00),
    warnGround: Color(0xfffff1d0),
    alarm: Color(0xffc4281c),
    onAlarm: Color(0xffffffff),
    info: Color(0xff03428e),
    infoGround: Color(0xffc9d9f6),
    scrim: Color(0x800e0e0e),
    float: BoxShadow(offset: Offset(0, 12), blurRadius: 28, spreadRadius: -12, color: Color(0x4d0e0e0e)),
  );

  static const night = FoxColors(
    canvas: Color(0xff0e0e0e),
    surface: Color(0xff1c1c1c),
    sunken: Color(0xff262626),
    text: Color(0xfffffaed),
    text2: Color(0xffb8b2a6),
    action: Color(0xffff6e31),
    onAction: Color(0xffffffff),
    pick: Color(0xfffffaed),
    onPick: Color(0xff0e0e0e),
    line: Color(0xff363636),
    divider: Color(0xff363636),
    outline: Color(0xffb8b2a6),
    tintPeach: Color(0xff3d2617),
    tintEmber: Color(0xff46200f),
    tintButter: Color(0xff3a2e10),
    tintSky: Color(0xff15233a),
    ok: Color(0xff5cc98a),
    okGround: Color(0xff0f2a1a),
    bad: Color(0xffff8088),
    badGround: Color(0xff3a1216),
    warn: Color(0xfff2b441),
    warnGround: Color(0xff33250a),
    alarm: Color(0xffc4281c),
    onAlarm: Color(0xffffffff),
    info: Color(0xfffffaed),
    infoGround: Color(0xff15233a),
    scrim: Color(0xb20e0e0e),
    float: BoxShadow(offset: Offset(0, 12), blurRadius: 28, spreadRadius: -12, color: Color(0xff0e0e0e)),
  );

  final Color canvas;
  final Color surface;
  final Color sunken;
  final Color text;
  final Color text2;
  final Color action;
  final Color onAction;
  final Color pick;
  final Color onPick;
  final Color line;
  final Color divider;
  final Color outline;
  final Color tintPeach;
  final Color tintEmber;
  final Color tintButter;
  final Color tintSky;
  final Color ok;
  final Color okGround;
  final Color bad;
  final Color badGround;
  final Color warn;
  final Color warnGround;
  final Color alarm;
  final Color onAlarm;
  final Color info;
  final Color infoGround;
  final Color scrim;
  final BoxShadow float;

  /// The values are [day] and [night] only: there is nothing to change in a copy.
  @override
  FoxColors copyWith() => this;

  @override
  FoxColors lerp(FoxColors? other, double t) {
    if (other == null) return this;
    return FoxColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      sunken: Color.lerp(sunken, other.sunken, t)!,
      text: Color.lerp(text, other.text, t)!,
      text2: Color.lerp(text2, other.text2, t)!,
      action: Color.lerp(action, other.action, t)!,
      onAction: Color.lerp(onAction, other.onAction, t)!,
      pick: Color.lerp(pick, other.pick, t)!,
      onPick: Color.lerp(onPick, other.onPick, t)!,
      line: Color.lerp(line, other.line, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      tintPeach: Color.lerp(tintPeach, other.tintPeach, t)!,
      tintEmber: Color.lerp(tintEmber, other.tintEmber, t)!,
      tintButter: Color.lerp(tintButter, other.tintButter, t)!,
      tintSky: Color.lerp(tintSky, other.tintSky, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      okGround: Color.lerp(okGround, other.okGround, t)!,
      bad: Color.lerp(bad, other.bad, t)!,
      badGround: Color.lerp(badGround, other.badGround, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      warnGround: Color.lerp(warnGround, other.warnGround, t)!,
      alarm: Color.lerp(alarm, other.alarm, t)!,
      onAlarm: Color.lerp(onAlarm, other.onAlarm, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoGround: Color.lerp(infoGround, other.infoGround, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      float: BoxShadow.lerp(float, other.float, t)!,
    );
  }
}

/// The text styles, without a colour.
abstract final class FoxType {
  static const String family = 'CoFo Sans Pro Arabic';

  /// Draws «₺» alone, which [family] lacks.
  static const String signFamily = 'FoxDrop Lira';
  static const FontWeight book = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight bold = FontWeight.w700;

  static const TextStyle display = TextStyle(fontFamily: family, fontFamilyFallback: [signFamily], fontSize: 36, height: 48 / 36, fontWeight: FoxType.bold, letterSpacing: 0, leadingDistribution: TextLeadingDistribution.even);
  static const TextStyle title = TextStyle(fontFamily: family, fontFamilyFallback: [signFamily], fontSize: 30, height: 42 / 30, fontWeight: FoxType.bold, letterSpacing: 0, leadingDistribution: TextLeadingDistribution.even);
  static const TextStyle heading = TextStyle(fontFamily: family, fontFamilyFallback: [signFamily], fontSize: 22, height: 32 / 22, fontWeight: FoxType.bold, letterSpacing: 0, leadingDistribution: TextLeadingDistribution.even);
  static const TextStyle name = TextStyle(fontFamily: family, fontFamilyFallback: [signFamily], fontSize: 19, height: 28 / 19, fontWeight: FoxType.bold, letterSpacing: 0, leadingDistribution: TextLeadingDistribution.even);
  static const TextStyle strong = TextStyle(fontFamily: family, fontFamilyFallback: [signFamily], fontSize: 16, height: 24 / 16, fontWeight: FoxType.bold, letterSpacing: 0, leadingDistribution: TextLeadingDistribution.even);
  static const TextStyle body = TextStyle(fontFamily: family, fontFamilyFallback: [signFamily], fontSize: 16, height: 24 / 16, fontWeight: FoxType.book, letterSpacing: 0, leadingDistribution: TextLeadingDistribution.even);
  static const TextStyle label = TextStyle(fontFamily: family, fontFamilyFallback: [signFamily], fontSize: 14, height: 20 / 14, fontWeight: FoxType.medium, letterSpacing: 0, leadingDistribution: TextLeadingDistribution.even);
  static const TextStyle caption = TextStyle(fontFamily: family, fontFamilyFallback: [signFamily], fontSize: 13, height: 20 / 13, fontWeight: FoxType.book, letterSpacing: 0, leadingDistribution: TextLeadingDistribution.even);
}

/// The spaces between and inside things.
abstract final class FoxSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 32;
}

/// The corners.
abstract final class FoxRadius {
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double full = 999;
}

/// The heights of what is pressed, and the sizes of pictures and icons.
abstract final class FoxSize {
  static const double touch = 48;
  static const double main = 60;
  static const double step = 64;
  static const double nav = 68;
  static const double chip = 36;
  static const double desk = 36;
  static const double tag = 24;
  static const double tile = 60;
  static const double tileLg = 72;
  static const double icon = 24;
  static const double iconSm = 18;
}

/// The widths of edges and of the icons’ lines.
abstract final class FoxStroke {
  static const double thin = 1;
  static const double thick = 2;
  static const double icon = 2;
  static const double iconSm = 2.4;
}

/// The motion: fixed times with their curve, and springs.
abstract final class FoxMotion {
  static const Duration press = Duration(milliseconds: 110);
  static const Duration fade = Duration(milliseconds: 180);
  static const Duration swap = Duration(milliseconds: 320);
  static const Duration close = Duration(milliseconds: 460);
  static const Curve out = Cubic(0.22, 0.75, 0.2, 1);
  static const SpringDescription settle = SpringDescription(mass: 1, stiffness: 280, damping: 22);
  static const SpringDescription soft = SpringDescription(mass: 1, stiffness: 260, damping: 24);
  static const SpringDescription sheet = SpringDescription(mass: 1, stiffness: 200, damping: 27);
  static const SpringDescription lead = SpringDescription(mass: 1, stiffness: 620, damping: 36);
  static const SpringDescription trail = SpringDescription(mass: 1, stiffness: 190, damping: 19);
}

/// What differs per app (docs/process/design-method.md §2).
enum FoxApp {
  customer(mainHeight: FoxSize.main, buttonHeight: FoxSize.touch, smallestText: FoxType.caption, cardRadius: FoxRadius.lg, cardPadding: FoxSpace.lg, badgeHeight: FoxSize.chip),
  captain(mainHeight: FoxSize.step, buttonHeight: FoxSize.touch, smallestText: FoxType.body, cardRadius: FoxRadius.lg, cardPadding: FoxSpace.lg, badgeHeight: FoxSize.chip),
  merchant(mainHeight: FoxSize.main, buttonHeight: FoxSize.touch, smallestText: FoxType.caption, cardRadius: FoxRadius.lg, cardPadding: FoxSpace.lg, badgeHeight: FoxSize.chip);

  const FoxApp({
    required this.mainHeight,
    required this.buttonHeight,
    required this.smallestText,
    required this.cardRadius,
    required this.cardPadding,
    required this.badgeHeight,
  });

  final double mainHeight;
  final double buttonHeight;
  final TextStyle smallestText;
  final double cardRadius;
  final double cardPadding;
  final double badgeHeight;

  /// The main action's colour.
  Color main(FoxColors colors) => switch (this) {
    customer => colors.action,
    captain => colors.pick,
    merchant => colors.action,
  };

  /// The text and the icon on the main action.
  Color onMain(FoxColors colors) => switch (this) {
    customer => colors.onAction,
    captain => colors.onPick,
    merchant => colors.onAction,
  };

  /// The edge of the other buttons.
  Color buttonEdge(FoxColors colors) => switch (this) {
    customer => colors.line,
    captain => colors.outline,
    merchant => colors.line,
  };
}
