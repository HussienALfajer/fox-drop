// Cuts the fox's sign-in scenes into the layers the customer app moves
// (docs/brand/README.md, «How the fox moves»): the drawing without the parts
// that act, each acting part, and the eyes-shut patch. Only things he holds
// are cut out, never the fox. docs/brand/character/ stays the only source.
//
//   node scripts/fox-layers.mjs
//     writes apps/customer/assets/fox/; fox-layers.test.mjs fails when stale
import { mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const SOURCE = 'docs/brand/character/scenes';
export const OUTPUT = 'apps/customer/assets/fox';

// By scene, the shapes that act, by their place in the drawing. `parts` become
// files; `drawn` are left out because the app draws them itself, by how much is
// typed (fox_parts.dart).
export const SCENES = {
  'number-ask': { drawn: [71] },
  'number-short': {},
  'number-not-on-whatsapp': { parts: { badge: [75, 76] } },
  'number-verified': {},
  'code-sent': { drawn: [78, 79, 80, 81, 82, 83] },
  'code-not-arrived': { parts: { arrow: [75] } },
  'code-wrong': { parts: { cross: [72] } },
  'code-attempts-spent': {},
  offline: { parts: { far: [274, 275], near: [276, 277] } },
};

const HEAD = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">\n';

/** The shapes of a drawing, one `<path>` each. */
export const shapes = (svg) => svg.match(/<path [^>]*\/>/g);

/** The layers of a scene, given its drawing: file name -> text. */
export function layersOf(scene, svg) {
  const { parts = {}, drawn = [] } = SCENES[scene];
  const all = shapes(svg);
  const taken = new Set([...Object.values(parts).flat(), ...drawn]);
  const file = (list) => `${HEAD}${list.join('\n')}\n</svg>\n`;
  return new Map([
    [`${scene}.svg`, file(all.filter((_, index) => !taken.has(index)))],
    ...Object.entries(parts).map(([part, indexes]) => [
      `${scene}-${part}.svg`,
      file(indexes.map((index) => all[index])),
    ]),
    [
      `${scene}-eyes-shut.svg`,
      readFileSync(`${SOURCE}/fox-scene-${scene}-eyes-shut.svg`, 'utf8').replace(/\r\n/g, '\n'),
    ],
  ]);
}

function main() {
  mkdirSync(OUTPUT, { recursive: true });
  for (const old of readdirSync(OUTPUT)) rmSync(path.join(OUTPUT, old));
  for (const scene of Object.keys(SCENES)) {
    const svg = readFileSync(`${SOURCE}/fox-scene-${scene}.svg`, 'utf8');
    for (const [name, text] of layersOf(scene, svg)) writeFileSync(path.join(OUTPUT, name), text);
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
