import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { after, before, describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';

import { compile } from '@tailwindcss/node';

import { build } from '../build.mjs';
import { dartTokens } from '../formats/dart.mjs';

const root = fileURLToPath(new URL('..', import.meta.url));
const json = (file) => JSON.parse(readFileSync(path.join(root, 'tokens', file), 'utf8'));

// Every token of a DTCG file: [path, token].
function tokens(tree, trail = []) {
  if ('$value' in tree) return [[trail, tree]];
  return Object.entries(tree)
    .filter(([key]) => !key.startsWith('$'))
    .flatMap(([key, child]) => tokens(child, [...trail, key]));
}
const cssName = (token) =>
  /^var\((--[\w-]+)\)$/.exec(token.$extensions['com.figma'].codeSyntax.WEB)[1];
const ref = (value) => /^\{(.+)\}$/.exec(value)?.[1];

// The CSS value a token is written with: a reference is the variable it names.
function cssValue(token, byPath) {
  const target = ref(token.$value);
  if (target) return `var(${cssName(byPath.get(target))})`;
  const value = token.$value;
  if (token.$type === 'color') return value.hex;
  if (token.$type === 'dimension') return `${value.value}${value.unit}`;
  if (token.$type === 'fontFamily') return `'${value}'`;
  return String(value);
}

// The declarations of the first block whose selector is `selector`: name -> [values].
function block(css, selector) {
  const start = css.indexOf(`${selector} {`);
  assert.ok(start >= 0, `a ${selector} block`);
  const body = css.slice(css.indexOf('{', start) + 1, css.indexOf('}', start));
  const declarations = new Map();
  for (const [, name, value] of body.matchAll(/(--[\w-]+):\s*([^;]+);/g))
    declarations.set(name, [...(declarations.get(name) ?? []), value.trim()]);
  return declarations;
}

const palette = tokens(json('palette.json'));
const light = tokens(json('color.light.json'));
const dark = tokens(json('color.dark.json'));
const scale = tokens(json('scale.json'));
const type = tokens(json('type.json'));
const styles = tokens(json('text-styles.json'));
const byPath = new Map(
  [...palette, ...light, ...scale, ...type].map(([trail, token]) => [trail.join('.'), token]),
);

// build(root) writes each output at its place under `root`, as it does under the repository.
let out;
let tokensCss;
let themeCss;
let dartTheme;
let dartIcons;
const generated = (file) => readFileSync(path.join(out, file), 'utf8');
before(async () => {
  out = mkdtempSync(path.join(tmpdir(), 'design-tokens-'));
  await build(out);
  tokensCss = generated('packages/design-tokens/generated/tokens.css');
  themeCss = generated('packages/design-tokens/generated/theme.css');
  dartTheme = generated('packages/core_theme/lib/src/generated/fox_tokens.dart');
  dartIcons = generated('packages/core_ui/lib/src/generated/fox_icons.dart');
});
after(() => rmSync(out, { recursive: true, force: true }));

describe('tokens.css', () => {
  it('holds every palette colour, light role and scale once in :root, with its value', () => {
    const rootBlock = block(tokensCss, ':root');
    const expected = [...palette, ...light, ...scale, ...type];
    for (const [trail, token] of expected)
      assert.deepEqual(
        rootBlock.get(cssName(token)),
        [cssValue(token, byPath).toLowerCase()],
        trail.join('.'),
      );
    assert.equal(rootBlock.size, expected.length);
  });

  it("holds every dark role once under [data-theme='dark'], and nothing else", () => {
    const darkBlock = block(tokensCss, "[data-theme='dark']");
    for (const [trail, token] of dark)
      assert.deepEqual(
        darkBlock.get(cssName(token)),
        [cssValue(token, byPath).toLowerCase()],
        trail.join('.'),
      );
    assert.equal(darkBlock.size, dark.length);
  });

  it('has no rule on the system colour scheme', () => {
    assert.doesNotMatch(tokensCss, /prefers-color-scheme/);
  });
});

describe('theme.css in Tailwind', () => {
  let css;
  const utility = (candidate) => {
    const escaped = candidate.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    return new RegExp(`\\.${escaped}\\s*\\{([^}]*)\\}`).exec(css)?.[1];
  };

  const role = (trail) => trail.slice(1).join('-');
  const candidates = [
    ...light.map(([trail]) => `bg-${role(trail)}`),
    ...scale
      .filter(([trail]) => ['space', 'size'].includes(trail[0]))
      .map(([trail]) => `p-${trail.join('-')}`),
    ...scale.filter(([trail]) => trail[0] === 'radius').map(([trail]) => `rounded-${trail[1]}`),
    ...type.filter(([trail]) => trail[1] === 'weight').map(([trail]) => `font-${trail[2]}`),
    'font-base',
    ...styles.map(([trail]) => `text-${trail.slice(1).join('-')}`),
    // Tailwind's defaults, which the theme clears.
    'text-red-500',
    'bg-white',
    'p-4',
    'w-12',
    'rounded-2xl',
    'shadow-md',
    'font-sans',
    'text-xl',
    'leading-6',
    'tracking-wide',
    'ease-in',
  ];

  before(async () => {
    const compiler = await compile(
      [
        "@import 'tailwindcss/theme.css' layer(theme);",
        "@import 'tailwindcss/utilities.css' layer(utilities) source(none);",
        `@import '${path
          .join(out, 'packages/design-tokens/generated/theme.css')
          .replaceAll('\\', '/')}';`,
      ].join('\n'),
      { base: root, onDependency: () => {} },
    );
    css = compiler.build(candidates);
  });

  it('makes a utility of every colour role, space, size, radius, weight and family', () => {
    for (const [trail, token] of light)
      assert.match(utility(`bg-${role(trail)}`) ?? '', new RegExp(`var\\(${cssName(token)}\\)`));
    for (const [trail, token] of scale.filter(([t]) => ['space', 'size'].includes(t[0])))
      assert.match(
        utility(`p-${trail.join('-')}`) ?? '',
        new RegExp(`var\\(${cssName(token)}\\)`),
        trail.join('.'),
      );
    for (const [trail, token] of scale.filter(([t]) => t[0] === 'radius'))
      assert.match(utility(`rounded-${trail[1]}`) ?? '', new RegExp(`var\\(${cssName(token)}\\)`));
    for (const [trail, token] of type.filter(([t]) => t[1] === 'weight'))
      assert.match(utility(`font-${trail[2]}`) ?? '', new RegExp(`var\\(${cssName(token)}\\)`));
    assert.match(utility('font-base') ?? '', /var\(--font-family-base\)/);
  });

  it('makes a utility of every text style with its size, line height and weight', () => {
    for (const [trail, token] of styles) {
      const body = utility(`text-${trail.slice(1).join('-')}`) ?? '';
      for (const field of ['fontSize', 'lineHeight', 'fontWeight'])
        assert.match(
          body,
          new RegExp(`var\\(${cssName(byPath.get(ref(token.$value[field])))}\\)`),
          `${trail.join('.')} ${field}`,
        );
    }
  });

  it("clears Tailwind's default values", () => {
    for (const candidate of [
      'text-red-500',
      'bg-white',
      'p-4',
      'w-12',
      'rounded-2xl',
      'shadow-md',
      'font-sans',
      'text-xl',
      'leading-6',
      'tracking-wide',
      'ease-in',
    ])
      assert.equal(utility(candidate), undefined, candidate);
    assert.doesNotMatch(css, /--color-red-500|--spacing:/);
  });

  it('never defines a variable as itself', () => {
    for (const [, name, value] of css.matchAll(/(--[\w-]+):\s*([^;]+);/g))
      assert.notEqual(value.trim(), `var(${name})`, name);
    assert.doesNotMatch(themeCss, /(--[\w-]+):\s*var\(\1\)/);
  });
});

// The token a reference leads to, through every alias.
function resolved(token) {
  const target = ref(token.$value);
  return target ? resolved(byPath.get(target)) : token;
}
const android = (token) => token.$extensions['com.figma'].codeSyntax.ANDROID;
// `colorBgCanvas` -> `bgCanvas`: the fields of FoxColors drop the group of their class.
const roleName = (token) => android(token).replace(/^color([A-Z])/, (_, c) => c.toLowerCase());
// `text/body/md-underline` -> `bodyMdUnderline`.
const styleName = (trail) =>
  trail
    .slice(1)
    .flatMap((part) => part.split('-'))
    .map((part, i) => (i === 0 ? part : part[0].toUpperCase() + part.slice(1)))
    .join('');
function dartColour(token) {
  const { hex, alpha = 1 } = resolved(token).$value;
  const aa = Math.round(alpha * 255)
    .toString(16)
    .padStart(2, '0');
  return `Color(0x${`${aa}${hex.slice(1)}`.toUpperCase()})`;
}
// The text from `start` to the first `end` after it.
function between(text, start, end = ');') {
  const from = text.indexOf(start);
  assert.ok(from >= 0, start);
  return text.slice(from, text.indexOf(end, from + start.length));
}
const escape = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');

describe('the Dart theme (core_theme)', () => {
  it('holds every colour role in both modes, by its code name', () => {
    for (const [mode, roles] of [
      ['light', light],
      ['dark', dark],
    ]) {
      const body = between(dartTheme, `static const ${mode} = FoxColors(`);
      for (const [trail, token] of roles)
        assert.match(
          body,
          new RegExp(`\\b${roleName(token)}: ${escape(dartColour(token))},`),
          `${mode} ${trail.join('.')}`,
        );
      assert.equal(body.match(/: Color\(/g).length, roles.length, mode);
    }
  });

  it('declares a field, a copyWith argument and a lerp line for every role', () => {
    for (const [, token] of light) {
      const name = roleName(token);
      assert.match(dartTheme, new RegExp(`final Color ${name};`));
      assert.match(dartTheme, new RegExp(`Color\\? ${name},`));
      assert.match(
        dartTheme,
        new RegExp(`${name}: Color\\.lerp\\(${name}, other\\.${name}, t\\)!,`),
      );
    }
  });

  it('holds every space, radius, stroke and size as a double, by its code name', () => {
    const classes = {
      space: 'FoxSpace',
      radius: 'FoxRadius',
      stroke: 'FoxStroke',
      size: 'FoxSize',
    };
    for (const [trail, token] of scale) {
      const body = between(dartTheme, `abstract final class ${classes[trail[0]]} {`, '}');
      assert.match(
        body,
        new RegExp(
          `static const double ${android(token)} = ${escape(String(token.$value.value))};`,
        ),
        trail.join('.'),
      );
    }
  });

  it('holds every text style with its family, size, weight and line height', () => {
    const value = (reference) => byPath.get(ref(reference)).$value;
    for (const [trail, token] of styles) {
      const body = between(dartTheme, `static const ${styleName(trail)} = TextStyle(`);
      const size = value(token.$value.fontSize).value;
      for (const line of [
        `fontFamily: '${value(token.$value.fontFamily)}',`,
        `fontSize: ${size},`,
        `fontWeight: FontWeight.w${value(token.$value.fontWeight)},`,
        `height: ${value(token.$value.lineHeight).value} / ${size},`,
        'letterSpacing: 0,',
      ])
        assert.ok(body.includes(line), `${trail.join('.')}: ${line}`);
    }
    assert.equal(dartTheme.match(/= TextStyle\(/g).length, styles.length);
  });

  it('underlines body/md-underline, with its offset and thickness as constants', () => {
    const body = between(dartTheme, 'static const bodyMdUnderline = TextStyle(');
    assert.ok(body.includes('decoration: TextDecoration.underline,'));
    assert.match(dartTheme, /static const double bodyMdUnderlineOffset = 4;/);
    assert.match(dartTheme, /static const double bodyMdUnderlineThickness = 1\.5;/);
  });

  it('refuses a token without its code name, and two tokens of the same name', () => {
    const colour = (name) => ({
      path: ['color', 'bg', name ?? 'x'],
      $type: 'color',
      $value: { hex: '#ffffff' },
      original: { $value: { hex: '#ffffff' } },
      $extensions: { 'com.figma': { codeSyntax: name ? { ANDROID: name } : {} } },
    });
    const input = (roles) => ({
      light: roles,
      dark: roles,
      scale: [],
      styles: [],
      byPath: new Map(),
    });
    assert.throws(() => dartTokens(input([colour()])), /color\.bg\.x: no ANDROID code name/);
    assert.throws(
      () => dartTokens(input([colour('colorBgCanvas'), colour('colorBgCanvas')])),
      /bgCanvas: two tokens of the same Dart name/,
    );
  });
});

describe('the Dart icons (core_ui)', () => {
  const iconsJson = json('icons.json').icons;
  const iconName = (name) => name.replace(/-([a-z0-9])/g, (_, c) => c.toUpperCase());

  it('holds every icon of icons.json with its glyph and ember', () => {
    for (const [name, { glyph, ember }] of Object.entries(iconsJson)) {
      const body = between(dartIcons, `static const ${iconName(name)} = FoxIconData(`);
      assert.ok(body.includes(`'${glyph}'`), `${name} glyph`);
      assert.ok(body.includes(`'${ember}'`), `${name} ember`);
      assert.ok(dartIcons.includes(`'${name}': ${iconName(name)},`), `${name} in all`);
    }
    assert.equal(dartIcons.match(/= FoxIconData\(/g).length, Object.keys(iconsJson).length);
    assert.equal(Object.keys(iconsJson).length, 18);
  });
});
