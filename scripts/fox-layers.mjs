// Cuts the fox's drawings into the layers the customer app moves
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
// typed (fox_parts.dart). `starts` says where each of them begins, parts first:
// a drawing made again in another order is refused, not cut in the wrong place.
export const SCENES = {
  'number-ask': { drawn: [71], starts: ['M741.23 310.763'] },
  'number-short': {},
  'number-not-on-whatsapp': {
    parts: { badge: [75, 76] },
    starts: ['M817.236 445.711', 'M802.231 473.996'],
  },
  'number-verified': {},
  'code-sent': {
    drawn: [78, 79, 80, 81, 82, 83],
    starts: [
      'M698.56 560.481',
      'M767.823 560.42',
      'M630.251 560.445',
      'M490.301 560.931',
      'M561.507 560.546',
      'M421.44 560.934',
    ],
  },
  'code-not-arrived': { parts: { arrow: [75] }, starts: ['M810.35 296.7'] },
  'code-wrong': { parts: { cross: [71] }, starts: ['M818.336 398.404'] },
  'code-attempts-spent': {},
  'code-expired': {},
  // Its badge stays: the badge's edge is one shape with the edge of him.
  'code-not-sent': {},
  'app-not-verified': {},
  // The app writes on their board (fox_board.dart), which is in one place.
  'details-ask': {},
  'details-missing': {},
  offline: {
    parts: { far: [274, 275], near: [276, 277], still: [278, 279] },
    starts: [
      'M512.351 16.255',
      'M545.71 16.389',
      'M516.772 68.253',
      'M542.277 68.487',
      'M515.901 116.667',
      'M538.609 116.516',
    ],
  },
  // The home's: he only comes and leaves, and never blinks.
  locate: { blinks: false },
  'location-off': { blinks: false },
  'outside-zone': { blinks: false },
  'emergency-stop': { blinks: false },
  asleep: { blinks: false },
  morning: { blinks: false },
  noon: { blinks: false },
  evening: { blinks: false },
  night: { blinks: false },
  'sign-in': { blinks: false },
};

// Approved pictures that wait for Figma's Vectorize (D.18b, step 1). When one
// is in docs/brand/character/, its name moves from here to the lists above, and
// `awaited` goes from its scene in the app.
export const AWAITED = [
  'scenes/fox-scene-zone-voted',
  'scenes/fox-scene-no-restaurants',
  'scenes/fox-scene-no-results',
  'scenes/fox-scene-no-notifications',
  'scenes/fox-scene-no-orders',
];

const HEAD = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">\n';

/** The shapes of a drawing, one `<path>` each. */
export const shapes = (svg) => svg.match(/<path [^>]*\/>/g);

/** The layers of a scene, given its drawing: file name -> text. */
export function layersOf(scene, svg) {
  const { parts = {}, drawn = [], starts = [], blinks = true } = SCENES[scene];
  // Anything else in the file would be lost without a word.
  if (
    !/^<svg [^>]*viewBox="0 0 1024 1024"[^>]*><\/svg>$/.test(
      svg.replace(/<path [^>]*\/>|\n|\r/g, ''),
    )
  )
    throw new Error(`${scene}: the drawing is not paths alone in a frame of 1024`);
  const all = shapes(svg);
  const acting = [...Object.values(parts).flat(), ...drawn];
  acting.forEach((index, place) => {
    if (!all[index]?.includes(` d="${starts[place]}`))
      throw new Error(`${scene}: shape ${index} is not the part it was; look at the drawing again`);
  });
  const taken = new Set(acting);
  const file = (list) => `${HEAD}${list.join('\n')}\n</svg>\n`;
  return new Map([
    [`${scene}.svg`, file(all.filter((_, index) => !taken.has(index)))],
    ...Object.entries(parts).map(([part, indexes]) => [
      `${scene}-${part}.svg`,
      file(indexes.map((index) => all[index])),
    ]),
    ...(blinks
      ? [
          [
            `${scene}-eyes-shut.svg`,
            readFileSync(`${SOURCE}/fox-scene-${scene}-eyes-shut.svg`, 'utf8').replace(
              /\r\n/g,
              '\n',
            ),
          ],
        ]
      : []),
  ]);
}

function main() {
  // All of them first: a drawing that is refused leaves the folder as it was.
  const files = Object.keys(SCENES).flatMap((scene) => [
    ...layersOf(scene, readFileSync(`${SOURCE}/fox-scene-${scene}.svg`, 'utf8')),
  ]);
  mkdirSync(OUTPUT, { recursive: true });
  for (const old of readdirSync(OUTPUT)) rmSync(path.join(OUTPUT, old));
  for (const [name, text] of files) writeFileSync(path.join(OUTPUT, name), text);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
