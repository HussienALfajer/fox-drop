import assert from 'node:assert/strict';
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { describe, it } from 'node:test';

import {
  allLayers,
  AWAITED,
  foodLayersOf,
  FOODS,
  layersOf,
  placedShapes,
  SCENES,
  shapes,
  SOURCE,
  stageLayersOf,
  STAGES,
} from './fox-layers.mjs';

const source = (scene) => readFileSync(`${SOURCE}/fox-scene-${scene}.svg`, 'utf8');

describe('the fox’s layers', () => {
  it('are up to date with the drawings (node scripts/fox-layers.mjs writes them)', () => {
    for (const [folder, wanted] of Object.entries(allLayers())) {
      assert.deepEqual(readdirSync(folder).sort(), [...wanted.keys()].sort());
      for (const [file, text] of wanted)
        assert.ok(readFileSync(`${folder}/${file}`, 'utf8') === text, `${file} is stale`);
    }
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

describe('the running order’s layers', () => {
  const drawing = (stage) =>
    readFileSync(`docs/brand/character/order-stages/fox-order-${stage}.svg`, 'utf8');

  it('hold every shape of the drawing: whole in one layer, or cut between two', () => {
    for (const [stage, { layers }] of Object.entries(STAGES)) {
      const all = placedShapes(drawing(stage));
      // A layer of copies repeats a shape for the fox who stands still.
      const files = [...stageLayersOf(stage, drawing(stage))]
        .filter(([name]) => !layers[name.slice(`order-${stage}-`.length, -4)].copies)
        .map(([, text]) => text);
      const whole = new Set(Object.values(layers).flatMap(({ shapes = [] }) => shapes));
      const cut = new Set(
        Object.values(layers).flatMap((layer) => (layer.cut ?? []).flatMap(([indexes]) => indexes)),
      );
      for (const [index, shape] of all.entries()) {
        const uncut = files.filter((text) => text.split('\n').includes(shape)).length;
        const sides = files.filter((text) => text.includes(`)">${shape}</g>`)).length;
        assert.equal(uncut, cut.has(index) && !whole.has(index) ? 0 : 1, `${stage}: ${index}`);
        assert.ok(sides === 0 ? !cut.has(index) : cut.has(index), `${stage}: ${index}`);
        if (!whole.has(index) && cut.has(index)) assert.ok(sides >= 2, `${stage}: ${index}`);
      }
    }
  });

  it('refuse a drawing whose shapes changed place', () => {
    for (const stage of Object.keys(STAGES)) {
      const lines = drawing(stage).split('\n');
      const at = lines.findIndex((line) => line.startsWith('<path'));
      [lines[at], lines[at + 1]] = [lines[at + 1], lines[at]];
      assert.throws(() => stageLayersOf(stage, lines.join('\n')), /look at the drawing again/);
      assert.throws(
        () => stageLayersOf(stage, drawing(stage).replace(/<path[^>]*\/>/, '')),
        /look at the drawing again/,
      );
    }
  });
});

describe('the foods’ layers', () => {
  it('are the drawing again, one over the other, with one layer for each named group', () => {
    for (const food of FOODS) {
      const svg = readFileSync(`docs/brand/food/food-${food}.svg`, 'utf8');
      const layers = foodLayersOf(food, svg);
      const drawn = (text) => text.match(/<(?:path|rect|circle|ellipse) [^>]*\/>/g);
      assert.deepEqual([...layers.values()].flatMap(drawn), drawn(svg), food);
      const named = [...svg.matchAll(/<g id="([^"]+)"/g)].map(([, id]) => `${food}-${id}.svg`);
      assert.ok(named.length > 0, food);
      assert.deepEqual(
        [...layers.keys()].filter((name) => !name.includes('-still-')),
        named,
      );
    }
  });
});
