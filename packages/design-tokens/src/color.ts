// WCAG 2.2 contrast (https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html),
// never rounded: 4.499 fails 4.5.
import type { Token } from './tokens.ts';

export type ColorValue = { colorSpace: 'srgb'; components: number[]; alpha?: number; hex: string };

function luminance(hex: string) {
  const [r, g, b] = [1, 3, 5].map((i) => {
    const c = parseInt(hex.slice(i, i + 2), 16) / 255;
    return c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  }) as [number, number, number];
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/** The contrast ratio of two opaque `#RRGGBB` colours, from 1 to 21. */
export function contrast(a: string, b: string) {
  const [light, dark] = [luminance(a), luminance(b)].sort((x, y) => y - x) as [number, number];
  return (light + 0.05) / (dark + 0.05);
}

/** The hex of a resolved colour token; text and grounds are opaque. */
export function hexOf(tokens: Map<string, Token>, tokenPath: string) {
  const token = tokens.get(tokenPath);
  if (token?.type !== 'color') throw new Error(`${tokenPath} is not a colour token`);
  const value = token.value as ColorValue;
  if ((value.alpha ?? 1) !== 1) throw new Error(`${tokenPath} is not opaque`);
  return value.hex;
}
