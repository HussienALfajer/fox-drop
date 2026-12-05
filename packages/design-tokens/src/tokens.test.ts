import { describe, expect, it } from 'vitest';

import { contrast, hexOf } from './color.ts';
import {
  CONTRAST_PAIRS,
  ORANGE_EXCEPTION,
  ORANGE_EXCEPTION_FLOOR,
  ORANGE_TEXT_STYLES,
} from './contrast-pairs.ts';
import { flatten, loadTokenFiles, MODES, resolveTheme, SURFACES, type Theme } from './tokens.ts';

const files = loadTokenFiles();
const themes = SURFACES.flatMap((surface) =>
  MODES.map((mode) => ({ surface, mode, tokens: resolveTheme(surface, mode) })),
);
const named = (theme: Theme) => `${theme.surface}.${theme.mode}`;

describe('the DTCG files', () => {
  const all = [
    ['primitive', files.primitive],
    ['shared', files.shared],
    ['component', files.component],
    ...Object.entries(files.semantic),
  ] as const;

  it.each(all)('%s: every token has a known type and a value in the 2025.10 form', (_, tree) => {
    for (const token of flatten(tree).values()) {
      expect(['color', 'dimension', 'fontFamily', 'fontWeight', 'shadow', 'typography']).toContain(
        token.type,
      );
      if (typeof token.value === 'string' && token.value.startsWith('{')) continue;
      if (token.type === 'color') {
        const value = token.value as { colorSpace: string; components: number[]; hex: string };
        expect(value.colorSpace).toBe('srgb');
        const fromComponents = value.components
          .map((c) =>
            Math.round(c * 255)
              .toString(16)
              .padStart(2, '0'),
          )
          .join('');
        expect(`#${fromComponents.toUpperCase()}`, token.path).toBe(value.hex);
      }
      if (token.type === 'dimension') expect(token.value).toMatchObject({ unit: 'px' });
    }
  });

  it('every semantic file has the same names and types', () => {
    const shapes = Object.entries(files.semantic).map(([name, tree]) => [
      name,
      [...flatten(tree).values()].map((token) => `${token.path}:${token.type}`).sort(),
    ]);
    const [, first] = shapes[0]!;
    for (const [name, shape] of shapes) expect(shape, String(name)).toEqual(first);
  });

  it('has a semantic file for every surface in both modes', () => {
    expect(Object.keys(files.semantic).sort()).toEqual(
      SURFACES.flatMap((surface) => MODES.map((mode) => `${surface}.${mode}`)).sort(),
    );
  });
});

describe('every theme', () => {
  it.each(themes)('$surface $mode resolves every alias to a value of its own type', (theme) => {
    // resolveTheme throws on a missing alias, a cycle or a type mismatch.
    expect(theme.tokens.size).toBeGreaterThan(100);
  });

  it.each(SURFACES)('%s: light and dark differ only in colour and shadow', (surface) => {
    const light = resolveTheme(surface, 'light');
    const dark = resolveTheme(surface, 'dark');
    for (const [path, token] of light) {
      if (token.type === 'color' || token.type === 'shadow') continue;
      expect(dark.get(path)?.value, path).toEqual(token.value);
    }
  });
});

describe('contrast (WCAG 2.2, owner exception 2026-12-05)', () => {
  const cases = themes.flatMap((theme) =>
    CONTRAST_PAIRS.map((pair) => ({ theme: named(theme), ...pair, tokens: theme.tokens })),
  );

  it.each(cases)('$theme: $fg on $bg', ({ theme, fg, bg, min, tokens }) => {
    const ratio = contrast(hexOf(tokens, fg), hexOf(tokens, bg));
    const excepted = ORANGE_EXCEPTION.some((each) => each.fg === fg && each.bg === bg);
    const orange = [fg, bg].some((path) => hexOf(tokens, path) === '#FF6E31');
    if (excepted && orange && ratio < min) {
      expect(ratio, `${theme} ${fg} on ${bg}`).toBeGreaterThanOrEqual(ORANGE_EXCEPTION_FLOOR);
      return;
    }
    expect(ratio, `${theme} ${fg} on ${bg}`).toBeGreaterThanOrEqual(min);
  });

  it('lists no exception that every theme passes without it', () => {
    for (const { fg, bg } of ORANGE_EXCEPTION) {
      const pair = CONTRAST_PAIRS.find((each) => each.fg === fg && each.bg === bg);
      expect(pair, `${fg} on ${bg} is in CONTRAST_PAIRS`).toBeDefined();
      const failing = themes.filter(
        ({ tokens }) => contrast(hexOf(tokens, fg), hexOf(tokens, bg)) < pair!.min,
      );
      expect(failing.length, `${fg} on ${bg}`).toBeGreaterThan(0);
    }
  });

  it('keeps the orange exception to the six pairs the owner allowed (closed list)', () => {
    // White on orange, and orange on ivory or on the white card (the same
    // 2.79:1, as in the decided home frames' «اطلب الآن»). A seventh pair
    // needs the owner's decision first.
    expect(ORANGE_EXCEPTION.map(({ fg, bg }) => `${fg} on ${bg}`).sort()).toEqual([
      'color.text.action on color.bg.canvas',
      'color.text.action on color.bg.surface',
      'color.text.on-accent on color.bg.accent',
      'color.text.on-action on color.bg.action',
      'color.text.on-status on color.stage.new',
      'nav.bead-foreground-selected on nav.bead-background-selected',
    ]);
  });

  it('tests every text colour on every ground it may sit on', () => {
    const texts = [...themes[0]!.tokens.keys()].filter((path) => path.startsWith('color.text.'));
    for (const text of texts)
      expect(
        CONTRAST_PAIRS.some((pair) => pair.fg === text),
        text,
      ).toBe(true);
  });
});

describe('type (phase 5 scale)', () => {
  const tokens = themes[0]!.tokens;
  const styles = [...tokens.values()].filter((token) => token.type === 'typography');
  const value = (path: string) =>
    tokens.get(path)!.value as { fontSize: { value: number }; fontWeight: number };

  it.each(styles)('$path: at least 12, in a bundled CoFo weight', ({ value: style }) => {
    const { fontFamily, fontSize, fontWeight } = style as {
      fontFamily: string;
      fontSize: { value: number };
      fontWeight: number;
    };
    expect(fontFamily).toBe('CoFo Sans Pro Arabic');
    expect(fontSize.value).toBeGreaterThanOrEqual(12);
    expect([400, 500, 700, 900]).toContain(fontWeight);
  });

  it.each(ORANGE_TEXT_STYLES)('%s, text that may sit on orange, is at least 15 Bold', (path) => {
    const { fontSize, fontWeight } = value(path);
    expect(fontSize.value).toBeGreaterThanOrEqual(15);
    expect(fontWeight).toBeGreaterThanOrEqual(700);
  });

  it('lists the style of every component whose text colour is in the orange exception', () => {
    const excepted = new Set(ORANGE_EXCEPTION.map(({ fg }) => `{${fg}}`));
    const component = flatten(files.component);
    const onOrange = [...component.values()]
      .filter((token) => token.type === 'typography')
      .map((token) => token.path)
      .filter((path) => {
        const foreground = component.get(path.replace(/\.text$/, '.foreground'));
        return typeof foreground?.value === 'string' && excepted.has(foreground.value);
      });
    expect(onOrange.length).toBeGreaterThan(0);
    expect([...ORANGE_TEXT_STYLES].sort()).toEqual(onOrange.sort());
  });
});

describe('owner decisions', () => {
  it('the restaurant, captain and admin dark modes share one set of text colours (2026-12-05)', () => {
    const texts = (surface: (typeof SURFACES)[number]) =>
      [...resolveTheme(surface, 'dark')]
        .filter(([path]) => path.startsWith('color.text.') && path !== 'color.text.on-chrome')
        .map(([path, token]) => [path, token.value]);
    expect(texts('captain')).toEqual(texts('admin'));
    expect(texts('restaurant')).toEqual(texts('admin'));
  });

  it('every app opens on the ivory canvas in light', () => {
    for (const surface of SURFACES)
      expect(hexOf(resolveTheme(surface, 'light'), 'color.bg.canvas')).toBe('#FFFAED');
  });
});
