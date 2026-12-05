import { readFileSync } from 'node:fs';

import { describe, expect, it } from 'vitest';

import {
  cssName,
  dartName,
  DART_FILE,
  CSS_FILE,
  generateCss,
  generateDart,
  sourceHash,
} from './generate.ts';

const committed = (file: string) => readFileSync(file, 'utf8').replaceAll('\r\n', '\n');

describe('names', () => {
  it('maps a token path to a CSS custom property and a Dart field', () => {
    expect(cssName('color.text.on-accent')).toBe('--fd-color-text-on-accent');
    expect(dartName('color.text.on-accent')).toBe('textOnAccent');
    expect(dartName('typography.body-strong')).toBe('bodyStrong');
  });
});

describe('the committed outputs', () => {
  it.each([
    ['CSS', CSS_FILE],
    ['Dart', DART_FILE],
  ])('%s is current: run pnpm generate:tokens and commit it', (_, file) => {
    expect(committed(file)).toContain(`Source hash: ${sourceHash()}`);
  });

  it('the CSS is the generator output, unchanged', () => {
    expect(committed(CSS_FILE)).toBe(generateCss());
  });

  it('the Dart is the generator output, as dart format left it', () => {
    // dart format only moves whitespace and adds trailing commas.
    const bare = (dart: string) => dart.replace(/[\s,]/g, '');
    expect(bare(committed(DART_FILE))).toBe(bare(generateDart()));
  });

  it('takes the CSS font stack from the tokens', () => {
    expect(generateCss()).toContain(
      "--fd-font-family: 'CoFo Sans Pro Arabic', 'Noto Sans', sans-serif;",
    );
  });
});

describe('generateCss (the admin panel and the owner portal)', () => {
  const css = generateCss();

  it('puts light on :root and dark under data-theme', () => {
    expect(css).toMatch(/:root \{[^}]*--fd-color-bg-canvas: #FFFAED;/);
    expect(css).toMatch(/:root\[data-theme='dark'\] \{[^}]*--fd-color-bg-canvas: #000000;/);
  });

  it('writes the type, shape and component tokens once, on :root', () => {
    expect(css).toContain('--fd-typography-body-font-size: 14px;');
    expect(css).toContain('--fd-radius-card: 16px;');
    expect(css).toContain('--fd-button-main-background: #FF6E31;');
    expect(css.match(/--fd-radius-card:/g)).toHaveLength(1);
  });
});

describe('generateDart (the three Flutter apps)', () => {
  const dart = generateDart();

  it('has the colours of every app surface in both modes', () => {
    for (const surface of ['customer', 'restaurant', 'captain'])
      for (const mode of ['Light', 'Dark'])
        expect(dart).toContain(`static const ${surface}${mode} = FoxColors(`);
    expect(dart).not.toContain('adminLight');
  });

  it('writes colours as ARGB literals', () => {
    expect(dart).toMatch(/bgCanvas: Color\(0xFFFFFAED\)/);
    expect(dart).toMatch(/Color\(0x17031A40\)/);
  });
});
