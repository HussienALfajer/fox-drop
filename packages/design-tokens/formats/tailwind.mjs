// theme.css: a Tailwind v4 theme of the tokens only. Every default namespace the tokens replace,
// and those with no token (shadows, motion), is cleared, so a class outside the tokens does not
// exist. The palette has no class: a design uses a role, never a raw colour (rules.md "Tokens").
//
// Two blocks, because a theme variable named like its token (`--radius-sm`, `--color-bg-canvas`)
// and valued `var(` of itself would be a cycle in Tailwind's theme layer. The unlayered :root of
// tokens.css would hide it by the cascade (not inside a shadow root's :host); it is avoided
// rather than relied on:
// - `@theme`: the colour roles, radii and weights, valued as in tokens.css's :root. Utilities read
//   the variable (`var(--color-bg-canvas)`), so [data-theme='dark'] in tokens.css, unlayered, wins
//   over Tailwind's theme layer.
// - `@theme inline`: spacing, the family and the text styles, named apart from their tokens; the
//   utilities hold the token's variable (`var(--space-16)`).
// Strokes have no Tailwind namespace: they stay in tokens.css.

import { HEADER, cssName, cssValue } from './css.mjs';

const CLEARED = [
  '--color-*',
  '--spacing',
  '--spacing-*',
  '--radius-*',
  '--text-*',
  '--font-*',
  '--font-weight-*',
  '--leading-*',
  '--tracking-*',
  '--shadow-*',
  '--inset-shadow-*',
  '--drop-shadow-*',
  '--text-shadow-*',
  '--blur-*',
  '--ease-*',
  '--animate-*',
  '--perspective-*',
];

const ref = (value) => /^\{(.+)\}$/.exec(value)?.[1];

/** The text of theme.css from the light tokens and the text styles. */
export function themeCss({ light, styles, byPath }) {
  const group = (name) => light.filter((token) => token.path[0] === name);
  const sub = (name) => group('font').filter((token) => token.path[1] === name);

  const byValue = [
    ...group('color').map(
      (token) => `--color-${token.path.slice(1).join('-')}: ${cssValue(token, byPath)};`,
    ),
    ...group('radius').map((token) => `--radius-${token.path[1]}: ${cssValue(token, byPath)};`),
    ...sub('weight').map((token) => `--font-weight-${token.path[2]}: ${cssValue(token, byPath)};`),
  ];

  const variable = (path) => {
    const token = byPath.get(path);
    if (!token) throw new Error(`{${path}} names no token`);
    return `var(${cssName(token)})`;
  };
  const inline = [
    ...[...group('space'), ...group('size')].map(
      (token) => `--spacing-${token.path.join('-')}: var(${cssName(token)});`,
    ),
    ...sub('family').map((token) => `--font-${token.path[2]}: var(${cssName(token)});`),
    ...styles.flatMap((style) => {
      const name = `--text-${style.path.slice(1).join('-')}`;
      const value = style.original.$value;
      return [
        `${name}: ${variable(ref(value.fontSize))};`,
        `${name}--line-height: ${variable(ref(value.lineHeight))};`,
        `${name}--font-weight: ${variable(ref(value.fontWeight))};`,
      ];
    }),
  ];

  const body = (lines) => lines.map((line) => `  ${line}`).join('\n');
  return [
    HEADER,
    `@theme {\n${body(CLEARED.map((name) => `${name}: initial;`))}\n\n${body(byValue)}\n}`,
    `@theme inline {\n${body(inline)}\n}`,
  ].join('\n\n');
}
