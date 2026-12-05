import { describe, expect, it } from 'vitest';

import { contrast } from './color.ts';

// Phase 5's table (05-visual-direction.md), computed from the same hex values.
describe('contrast', () => {
  it.each([
    ['#03428E', '#FFFAED', 9.27],
    ['#5B6576', '#FFFFFF', 5.89],
    ['#FFFFFF', '#FF6E31', 2.79],
    ['#FF6E31', '#FFFAED', 2.68],
    ['#FFFAED', '#0D0D0D', 18.65],
  ])('%s on %s is %d:1', (fg, bg, ratio) => {
    expect(contrast(fg, bg)).toBeCloseTo(ratio, 2);
  });

  it('is the same both ways and 21 for black on white', () => {
    expect(contrast('#000000', '#FFFFFF')).toBeCloseTo(21, 5);
    expect(contrast('#FFFFFF', '#000000')).toBe(contrast('#000000', '#FFFFFF'));
  });
});
