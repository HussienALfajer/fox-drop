// `pnpm generate:tokens`: writes the values as Dart, as CSS and as the owner's
// page. `outputs` is a pure function, so a test finds a stale committed file.
import { mkdirSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { page } from './page.mjs';
import { MODES, allRoles, check, hex, load, springCourse } from './tokens.mjs';

const NOTICE = 'Generated from packages/tokens/tokens.json by pnpm generate:tokens. Do not edit.';

const each = (object, line) =>
  Object.entries(object)
    .map(([name, value]) => line(name, value))
    .join('\n');

// ------------------------------------------------------------------------ CSS

function css(tokens) {
  const { font, scrim, float } = tokens;
  const family = [font.family, ...font.fallback]
    .map((name) => (name.includes(' ') ? `'${name}'` : name))
    .join(', ');
  const colours = (mode) => `  color-scheme: ${mode === 'day' ? 'light' : 'dark'};
${each(allRoles(tokens), (role) => `  --color-${role}: ${hex(tokens, role, mode)};`)}
  --color-scrim: ${tokens.base[scrim.base]}${scrim[mode]};
  --shadow-float: 0 ${float.y}px ${float.blur}px ${float.spread}px ${tokens.base[float.base]}${float[mode]};`;
  const sizes = (group) =>
    each(tokens[group], (name, value) => `  --${group}-${name}: ${value}px;`);
  const prefix = {
    main: 'color',
    'on-main': 'color',
    'main-height': 'size',
    'button-height': 'size',
    'button-edge': 'color',
    'smallest-text': 'type',
    'card-radius': 'radius',
    'card-padding': 'space',
    'badge-height': 'size',
  };
  const app = (values) =>
    each(values, (key, name) => `  --app-${key}: var(--${prefix[key]}-${name});`);
  const { customer, panel } = tokens.apps;
  const differences = Object.fromEntries(
    Object.entries(panel).filter(([key, name]) => customer[key] !== name),
  );
  return `/* ${NOTICE} */
:root,
[data-theme='day'] {
${colours('day')}
}
[data-theme='night'] {
${colours('night')}
}
:root {
  --font-family: ${family};
${each(font.weights, (name, weight) => `  --weight-${name}: ${weight};`)}
${each(
  tokens.type,
  (name, { size, line, weight }) =>
    `  --type-${name}: ${font.weights[weight]} ${size}px/${line}px var(--font-family);`,
)}
${['space', 'radius', 'size', 'stroke'].map(sizes).join('\n')}
${each(tokens.duration, (name, ms) => `  --duration-${name}: ${ms}ms;`)}
${each(tokens.curve, (name, points) => `  --curve-${name}: cubic-bezier(${points.join(', ')});`)}
${each(tokens.spring, (name, spring) => {
  const { ms, points } = springCourse(spring);
  return `  --spring-${name}-duration: ${ms}ms;\n  --spring-${name}-curve: linear(${points.join(', ')});`;
})}
}
/* What differs per app. Declared again wherever a theme starts, since a
   variable keeps the colour it had where it was declared. */
:root,
[data-theme] {
${app(customer)}
}
[data-app='panel'],
[data-app='panel'] [data-theme] {
${app(differences)}
}
`;
}

// ----------------------------------------------------------------------- Dart

const camel = (name) => name.replace(/-([a-z0-9])/g, (_, letter) => letter.toUpperCase());

function dart(tokens) {
  const roles = Object.keys(allRoles(tokens));
  const colour = (base, alpha = 'ff') => `Color(0x${alpha}${tokens.base[base].slice(1)})`;
  const { font, scrim, float } = tokens;
  const mode = (name) => `  static const ${name} = FoxColors(
${each(allRoles(tokens), (role, value) => `    ${camel(role)}: ${colour(value[name])},`)}
    scrim: ${colour(scrim.base, scrim[name])},
    float: BoxShadow(offset: Offset(0, ${float.y}), blurRadius: ${float.blur}, spreadRadius: ${float.spread}, color: ${colour(float.base, float[name])}),
  );`;
  const numbers = (title, group, what) => `/// ${what}
abstract final class ${title} {
${each(tokens[group], (name, value) => `  static const double ${camel(name)} = ${value};`)}
}`;
  const apps = Object.entries(tokens.apps).filter(([name]) => name !== 'panel');
  const byApp = (key) =>
    apps.map(([name, values]) => `    ${name} => colors.${camel(values[key])},`).join('\n');
  return `// dart format off
// ${NOTICE}
import 'package:material_ui/material_ui.dart';

/// The colours by role; read them with \`Theme.of(context).extension<FoxColors>()\`.
@immutable
class FoxColors extends ThemeExtension<FoxColors> {
  const FoxColors({
${[...roles, 'scrim', 'float'].map((role) => `    required this.${camel(role)},`).join('\n')}
  });

${MODES.map(mode).join('\n\n')}

${[...roles, 'scrim'].map((role) => `  final Color ${camel(role)};`).join('\n')}
  final BoxShadow float;

  /// The values are [day] and [night] only: there is nothing to change in a copy.
  @override
  FoxColors copyWith() => this;

  @override
  FoxColors lerp(FoxColors? other, double t) {
    if (other == null) return this;
    return FoxColors(
${[...roles, 'scrim'].map((role) => `      ${camel(role)}: Color.lerp(${camel(role)}, other.${camel(role)}, t)!,`).join('\n')}
      float: BoxShadow.lerp(float, other.float, t)!,
    );
  }
}

/// The text styles, without a colour.
abstract final class FoxType {
  static const String family = '${font.family}';

  /// Draws «₺» alone, which [family] lacks.
  static const String signFamily = '${font.sign}';
${each(font.weights, (name, weight) => `  static const FontWeight ${camel(name)} = FontWeight.w${weight};`)}

${each(
  tokens.type,
  (name, { size, line, weight }) =>
    `  static const TextStyle ${camel(name)} = TextStyle(fontFamily: family, fontFamilyFallback: [signFamily], fontSize: ${size}, height: ${line} / ${size}, fontWeight: FoxType.${camel(weight)}, letterSpacing: 0, leadingDistribution: TextLeadingDistribution.even);`,
)}
}

${numbers('FoxSpace', 'space', 'The spaces between and inside things.')}

${numbers('FoxRadius', 'radius', 'The corners.')}

${numbers('FoxSize', 'size', 'The heights of what is pressed, and the sizes of pictures and icons.')}

${numbers('FoxStroke', 'stroke', 'The widths of edges and of the icons’ lines.')}

/// The motion: fixed times with their curve, and springs.
abstract final class FoxMotion {
${each(tokens.duration, (name, ms) => `  static const Duration ${camel(name)} = Duration(milliseconds: ${ms});`)}
${each(tokens.curve, (name, points) => `  static const Curve ${camel(name)} = Cubic(${points.join(', ')});`)}
${each(tokens.spring, (name, { stiffness, damping }) => `  static const SpringDescription ${camel(name)} = SpringDescription(mass: 1, stiffness: ${stiffness}, damping: ${damping});`)}
}

/// What differs per app (docs/process/design-method.md §2).
enum FoxApp {
${apps
  .map(
    ([name, values]) =>
      `  ${name}(mainHeight: FoxSize.${camel(values['main-height'])}, buttonHeight: FoxSize.${camel(values['button-height'])}, smallestText: FoxType.${camel(values['smallest-text'])}, cardRadius: FoxRadius.${camel(values['card-radius'])}, cardPadding: FoxSpace.${camel(values['card-padding'])}, badgeHeight: FoxSize.${camel(values['badge-height'])})`,
  )
  .join(',\n')};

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
${byApp('main')}
  };

  /// The text and the icon on the main action.
  Color onMain(FoxColors colors) => switch (this) {
${byApp('on-main')}
  };

  /// The edge of the other buttons.
  Color buttonEdge(FoxColors colors) => switch (this) {
${byApp('button-edge')}
  };
}
`;
}

// -------------------------------------------------------------------- command

/** Each generated file's text by its path in the repository. */
export function outputs({ tokens, ar }) {
  const sheet = css(tokens);
  return {
    'packages/tokens/generated/tokens.css': sheet,
    'packages/tokens/generated/values.html': page({ tokens, ar, css: sheet }),
    'packages/core_ui/lib/src/generated/tokens.dart': dart(tokens),
  };
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const values = load();
  const faults = check(values.tokens, values.ar);
  if (faults.length > 0) {
    console.error(`Nothing was written:\n${faults.map((fault) => `- ${fault}`).join('\n')}`);
    process.exit(1);
  }
  const root = fileURLToPath(new URL('../../../', import.meta.url));
  for (const [file, text] of Object.entries(outputs(values))) {
    mkdirSync(path.dirname(path.join(root, file)), { recursive: true });
    writeFileSync(path.join(root, file), text);
    console.log(`wrote ${file}`);
  }
}
