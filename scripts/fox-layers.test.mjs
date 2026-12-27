import assert from 'node:assert/strict';
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { describe, it } from 'node:test';

import { AWAITED, layersOf, OUTPUT, SCENES, shapes, SOURCE } from './fox-layers.mjs';

const source = (scene) => readFileSync(`${SOURCE}/fox-scene-${scene}.svg`, 'utf8');

describe('the fox’s layers', () => {
  it('are up to date with the drawings (node scripts/fox-layers.mjs writes them)', () => {
    const wanted = new Map(
      Object.keys(SCENES).flatMap((scene) => [...layersOf(scene, source(scene))]),
    );
    assert.deepEqual(readdirSync(OUTPUT).sort(), [...wanted.keys()].sort());
    for (const [file, text] of wanted)
      assert.ok(readFileSync(`${OUTPUT}/${file}`, 'utf8') === text, `${file} is stale`);
  });

  it('hold every shape of the drawing once, in its order, all in one frame', () => {
    for (const [scene, { parts = {}, drawn = [] }] of Object.entries(SCENES)) {
      const all = shapes(source(scene));
      const layers = layersOf(scene, source(scene));
      const taken = [...Object.values(parts).flat(), ...drawn];
      assert.equal(new Set(taken).size, taken.length, `${scene}: a shape is in two parts`);
      assert.deepEqual(
        shapes(layers.get(`${scene}.svg`)),
        all.filter((_, index) => !taken.includes(index)),
        scene,
      );
      for (const [part, indexes] of Object.entries(parts))
        assert.deepEqual(
          shapes(layers.get(`${scene}-${part}.svg`)),
          indexes.map((index) => all[index]),
          `${scene}-${part}`,
        );
      for (const [file, text] of layers) assert.match(text, /viewBox="0 0 1024 1024"/, file);
    }
  });

  it('blink in every scene that has its eyes drawn shut, and in no other', () => {
    for (const [scene, { blinks = true }] of Object.entries(SCENES)) {
      assert.equal(existsSync(`${SOURCE}/fox-scene-${scene}-eyes-shut.svg`), blinks, scene);
      assert.equal(layersOf(scene, source(scene)).has(`${scene}-eyes-shut.svg`), blinks, scene);
    }
  });

  it('wait only for drawings that are not there yet', () => {
    for (const name of AWAITED)
      assert.ok(
        !existsSync(`docs/brand/character/${name}.svg`),
        `${name} has come: cut it, and take it off AWAITED`,
      );
  });
});
