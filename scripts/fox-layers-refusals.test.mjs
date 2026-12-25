import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { describe, it } from 'node:test';

import { layersOf, shapes, SOURCE } from './fox-layers.mjs';

const scene = 'code-wrong';
const drawing = readFileSync(`${SOURCE}/fox-scene-${scene}.svg`, 'utf8');

describe('a drawing that changed is refused, never cut wrongly', () => {
  it('takes the drawing as it is', () => {
    assert.ok(layersOf(scene, drawing).size > 0);
  });

  it('refuses another frame', () => {
    const wide = drawing.replace('viewBox="0 0 1024 1024"', 'viewBox="0 0 1254 1254"');
    assert.throws(() => layersOf(scene, wide), /frame of 1024/);
  });

  it('refuses anything that is not a path, which would be lost', () => {
    for (const extra of ['<circle cx="1" cy="1" r="1"/>', '<g transform="scale(2)"></g>'])
      assert.throws(
        () => layersOf(scene, drawing.replace('</svg>', `${extra}</svg>`)),
        /paths alone/,
        extra,
      );
  });

  it('refuses an acting part whose place in the file moved', () => {
    const [first] = shapes(drawing);
    assert.throws(() => layersOf(scene, drawing.replace(first, '')), /not the part it was/);
  });
});
