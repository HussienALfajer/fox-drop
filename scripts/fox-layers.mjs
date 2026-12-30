// Cuts the fox's drawings, and the foods', into the layers the customer app
// moves (docs/brand/README.md, «How the fox moves»): a scene without the parts
// that act, each acting part, and the eyes-shut patch; a stage of the running
// order at what he holds or stands beside; a food at its named groups. He
// himself is never cut. docs/brand/ stays the only source.
//
//   node scripts/fox-layers.mjs
//     writes apps/customer/assets/; fox-layers.test.mjs fails when stale
import { createHash } from 'node:crypto';
import { mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const BRAND = 'docs/brand';
export const SOURCE = `${BRAND}/character/scenes`;
export const OUTPUT = 'apps/customer/assets/fox';
export const FOOD_OUTPUT = 'apps/customer/assets/food';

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
  'zone-voted': { blinks: false },
  'no-restaurants': { blinks: false },
  'no-results': { blinks: false },
  'no-notifications': { blinks: false },
  'no-orders': { blinks: false },
  gone: { blinks: false },
  'empty-cart': { blinks: false },
  expired: { blinks: false },
};

const range = (from, to) => Array.from({ length: to - from + 1 }, (_, index) => from + index);

// The stages of the running order, in the drawing's own frame of 552. A layer
// holds whole `shapes` of the drawing, by their place in it; `rest` takes all
// that no other layer has. A shape that runs under two layers, such as the
// cream edge around everything, is in both, each showing its side of a line
// (`cut`); the sides lap over each other, so no gap opens when one moves, except
// the sparks of `ready`, which come apart from him, each side with its own edge.
// The `edge` is that cream as it is drawn, for the fox who stands still
// (`copies`). `under` and `over` complete what the drawing hides: `over` goes on
// top of the shape it names. `seal` stands for the drawing's shapes and their
// order: one made again is refused, not cut in the wrong place.
const HAND = [
  [368, 263.4],
  [371.6, 267.8],
  [372.8, 273.8],
  [377, 275.4],
  [380.4, 277.4],
  [382.4, 280.4],
];
const FINGER = [
  [312, 234],
  [316.6, 233.4],
  [319, 232.8],
  [321, 233.4],
  [322.9, 235.4],
  [323.6, 238.5],
  [323, 241.4],
  [321.5, 244],
  [319, 245.8],
  [316.6, 246],
  [313.4, 247.2],
  [310.5, 250.2],
  [313, 257],
  [312, 268],
];
// The foot of the cream around his paper, and the top of the one around the hand
// under it.
const PAPER_FOOT = [
  [457, 134],
  [453.5, 147],
  [452, 155],
  [448, 159.5],
  [442, 161],
  [420, 162],
  [395, 163.5],
  [374, 164],
  [367, 163],
  [362.5, 159.5],
  [359, 153],
];
const PALM = [
  [360, 167],
  [363, 162.5],
  [368, 160],
  [376, 159],
  [386, 160.5],
  [398, 161.5],
  [412, 160],
  [428, 158],
  [440, 158],
  [448, 160.5],
  [453.5, 165],
];
// The cream around the bell goes on under his face and his arm, further than he
// leans.
const BELL_SIDE = [
  [303, 284],
  [296, 275],
  [289, 262],
  [284, 240],
  [277, 215],
  [276, 190],
  [279, 178],
  [285, 168],
  [290, 161],
  [296, 151],
];
const PAN_INK = [300, 301, 314, 320, 321];
const PAN = [315, 319, 322, ...range(325, 330)];
const DOOR_FRAME = [103, 104, 178, 179, 180];
export const STAGES = {
  waiting: {
    seal: 'c3d4b7c95814',
    layers: {
      edge: { copies: [0] },
      fox: {
        rest: true,
        cut: [[[0], `0 0 359 0 359 172 ${PALM.join(' ')} 552 172 552 552 0 552`]],
      },
      paper: { shapes: [325, 326], cut: [[[0], `359 0 552 0 552 134 ${PAPER_FOOT.join(' ')}`]] },
    },
  },
  cooking: {
    seal: 'bfd2f12ae549',
    layers: {
      // The cream around each food lies under everything, as in the drawing.
      'skewer-edge': { shapes: range(1, 6) },
      'onion-edge': { shapes: [7] },
      'carrot-edge': { shapes: [8, 9] },
      'steam-edge': { shapes: [10] },
      pan: {
        shapes: PAN,
        // The handle goes on inside his hand.
        under:
          '<path d="M350 292L382 272" stroke="#fefbf1" stroke-width="34"/>' +
          '<path d="M350 292L382 272" stroke="#072654" stroke-width="17"/>' +
          '<path d="M350 292L382 272" stroke="#174aa0" stroke-width="11.5"/>',
        cut: [
          [[0], '374 190 552 190 552 330 396 330 396 291 386 284 374 282'],
          [
            PAN_INK,
            '364 262 374 250 381 246 396 242 414 229.5 437 204 486 202 552 190 552 330 400 330 396 291 386 284 374 282',
          ],
        ],
      },
      fox: {
        rest: true,
        cut: [
          [
            [0],
            `0 0 338 0 338 200 345 243 378 243 378 262 ${HAND.slice(1).join(' ')} 383.4 283.5 390 283 399 290 403 330 552 330 552 552 0 552`,
          ],
          [
            PAN_INK,
            `0 0 338 0 338 200 345 243 362 250 362 261 ${HAND.join(' ')} 383.4 286 383 291 381 297 374 302 372 330 552 330 552 552 0 552`,
          ],
        ],
      },
      skewer: { shapes: range(331, 352) },
      onion: { shapes: range(353, 358) },
      carrot: { shapes: range(359, 372) },
      steam: { shapes: [373, 374] },
      // The pan again, its near wall alone, over the food that lies in it.
      'pan-wall': {
        cut: [
          [
            [0, ...PAN_INK, ...PAN],
            '396.5 257.5 407.5 262 430 260 455 253 480 241 499 224 505 214 524 214 524 312 396.5 312',
          ],
        ],
      },
    },
  },
  ready: {
    seal: 'cdfcd0a2fe5c',
    layers: {
      edge: { copies: [0] },
      // The cream around the sparks touches his in two narrow places. Each side
      // is rounded there, the way the rest of its edge is.
      sparks: {
        shapes: [167, 168, 169],
        cut: [
          [
            [0],
            '552 175 398 175 376 200 365 210 360 217 363.4 231 363.4 235 365.4 239.5 369 242.8 374 244.3 377 244.3 376 252 381 262 382.4 267.4 383 271 385 274.5 388 277.6 393 281 400 285 552 295',
          ],
        ],
      },
      fox: {
        rest: true,
        cut: [
          [
            [0],
            '0 0 398 0 398 175 376 200 365 210 356 222 362.3 230.5 365.2 236 367.6 242.5 373 246 375 260 382.6 267.6 385.5 272 387.6 277.3 393 281 400 285 552 295 552 552 0 552',
          ],
        ],
      },
    },
  },
  riding: {
    seal: '51ca2ab50752',
    layers: {
      fox: { rest: true },
      edge: { shapes: [291, 293] },
      'line-1': { shapes: [292] },
      'line-2': { shapes: [294] },
    },
  },
  'at-door': {
    seal: 'abf7ab3f5679',
    layers: {
      edge: { copies: [0] },
      // The small hole of that cream, by the bell, would blink as he leans over it.
      fill: { under: '<path fill="#fefbf1" d="M286 208H308V231H286Z"/>' },
      door: {
        shapes: [...range(2, 36), ...DOOR_FRAME, ...range(282, 290)],
        cut: [
          [[0], `300 0 552 0 552 552 304 552 304 294 ${BELL_SIDE.join(' ')}`],
          [[1], '300 0 552 0 552 552 314 552 314 262 313.4 256 313.4 212 300 208'],
        ],
        // The bell goes on under his finger.
        over: {
          282:
            '<path fill="#fefbf1" d="M311 231.5H316V250H311Z"/>' +
            '<path fill="#faf1e2" d="M316 231.5H326V250H316Z"/>' +
            '<path fill="none" stroke="#072a64" stroke-width="2.6" d="M315.3 230L315.4 240L315.8 251"/>' +
            '<ellipse cx="325.6" cy="234.8" rx="7" ry="10.8" fill="#fc702e" stroke="#073883" stroke-width="1.7"/>',
        },
      },
      fox: {
        rest: true,
        cut: [
          [
            [0],
            `0 0 299 0 299 146 294 150 291 160 291 168 295 172 295 206 308 212 308 233 ${FINGER.join(' ')} 305 285 300 300 300 552 0 552`,
          ],
          [
            [1],
            `0 0 294 0 294 163 290 170 290 208 303 214 303 234 ${FINGER.join(' ')} 306 300 303 552 0 552`,
          ],
        ],
      },
      ring: { shapes: [326, 327] },
    },
  },
};

/** The heads of the order's thin bar and of the cart's bar. They are not cut. */
export const HEADS = [
  'smile',
  'cooking',
  'delivering',
  'riding',
  'happy',
  'asleep',
  'celebrate',
  'sorry',
  'wink',
];

/** The rider on the order's map, from his back to his front. They are not cut either. */
const RIDER = ['n', 'nnw', 'nw', 'wnw', 'w', 'wsw', 'sw', 'ssw', 's'];

export const FOODS = [
  'shawarma',
  'burger',
  'kebab',
  'pizza',
  'falafel',
  'knafeh',
  'chicken',
  'juice',
];

const read = (file) => readFileSync(`${BRAND}/${file}.svg`, 'utf8').replace(/\r\n/g, '\n');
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
      ? [[`${scene}-eyes-shut.svg`, read(`character/scenes/fox-scene-${scene}-eyes-shut`)]]
      : []),
  ]);
}

/** The shapes of a drawing in groups that are only turned and moved. */
export function placedShapes(svg) {
  const shapes = [];
  const groups = [];
  for (const [tag] of svg.replace(/^[\s\S]*?<svg[^>]*>/, '').matchAll(/<[^>]+>/g)) {
    if (/^<g transform="[^"]*">$/.test(tag)) groups.push(tag);
    else if (tag === '</g>') groups.pop();
    else if (/^<path [^>]*\/>$/.test(tag))
      shapes.push(`${groups.join('')}${tag}${'</g>'.repeat(groups.length)}`);
    else if (tag !== '</svg>') throw new Error(`the drawing holds more than paths: ${tag}`);
  }
  return shapes;
}

export const sealOf = (shapes) =>
  createHash('sha256')
    .update(
      shapes.map((shape) => /^(.*)<path.* d="(M\S+ \S+)/.exec(shape).slice(1).join('')).join('\n'),
    )
    .digest('hex')
    .slice(0, 12);

/** The layers of a stage of the order, given its drawing: file name -> text. */
export function stageLayersOf(stage, svg) {
  const { seal, layers } = STAGES[stage];
  const all = placedShapes(svg);
  if (!svg.includes('viewBox="0 0 552 552"') || sealOf(all) !== seal)
    throw new Error(
      `${stage}: its shapes are not the ones that were cut (${sealOf(all)}); look at the drawing again`,
    );
  const whole = new Set(Object.values(layers).flatMap(({ shapes = [] }) => shapes));
  return new Map(
    Object.entries(layers).map(
      ([name, { shapes = [], copies = [], rest, cut = [], under = '', over = {} }]) => {
        const windows = new Map(
          cut.flatMap(([indexes, points], side) =>
            indexes.map((index) => [index, { id: `side-${side}`, points }]),
          ),
        );
        const held = new Set([
          ...shapes,
          ...copies,
          ...windows.keys(),
          ...(rest ? all.keys().filter((index) => !whole.has(index)) : []),
        ]);
        const lines = [
          ...cut.map(
            ([, points], side) =>
              `<clipPath id="side-${side}"><path d="M${points.replaceAll(',', ' ')}Z"/></clipPath>`,
          ),
          ...(under ? [under] : []),
          ...[...held]
            .sort((a, b) => a - b)
            .flatMap((index) => [
              windows.has(index)
                ? `<g clip-path="url(#${windows.get(index).id})">${all[index]}</g>`
                : all[index],
              ...(over[index] ? [over[index]] : []),
            ]),
        ];
        return [
          `order-${stage}-${name}.svg`,
          `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 552 552">\n${lines.join('\n')}\n</svg>\n`,
        ];
      },
    ),
  );
}

/**
 * The layers of a food, given its drawing, in the order they lie: each group
 * with a name is one, and what lies between two of them is a `still` one.
 */
export function foodLayersOf(food, svg) {
  const layers = [];
  const groups = [];
  let named = null;
  for (const [tag] of svg.replace(/^[\s\S]*?<svg[^>]*>/, '').matchAll(/<[^>]+>/g)) {
    if (tag === '</svg>') break;
    if (tag === '</g>') {
      if (groups.pop() === named) named = null;
      continue;
    }
    const id = /^<g id="([^"]+)"/.exec(tag)?.[1];
    if (tag.startsWith('<g')) {
      const group = { id, open: tag.replace(/ id="[^"]*"/, '') };
      groups.push(group);
      if (id) named = group;
      continue;
    }
    const name = named?.id ?? null;
    if (layers.at(-1)?.name !== name) layers.push({ name, lines: [] });
    layers.at(-1).lines.push(
      `${groups
        .map(({ open }) => open)
        .filter((open) => open !== '<g>')
        .join('')}${tag}${'</g>'.repeat(groups.filter(({ open }) => open !== '<g>').length)}`,
    );
  }
  let still = 0;
  return new Map(
    layers.map(({ name, lines }) => [
      `${food}-${name ?? `still-${++still}`}.svg`,
      `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">\n${lines.join('\n')}\n</svg>\n`,
    ]),
  );
}

/** Every file of the app's two folders, from the drawings as they are now. */
export function allLayers() {
  return {
    [OUTPUT]: new Map([
      ...Object.keys(SCENES).flatMap((scene) => [
        ...layersOf(scene, read(`character/scenes/fox-scene-${scene}`)),
      ]),
      ...Object.keys(STAGES).flatMap((stage) => [
        ...stageLayersOf(stage, read(`character/order-stages/fox-order-${stage}`)),
      ]),
      ...HEADS.map((head) => [`head-${head}.svg`, read(`character/heads/fox-head-${head}`)]),
      ...RIDER.map((side) => [`ride-${side}.svg`, read(`character/ride/fox-ride-${side}`)]),
    ]),
    [FOOD_OUTPUT]: new Map(
      FOODS.flatMap((food) => [...foodLayersOf(food, read(`food/food-${food}`))]),
    ),
  };
}

function main() {
  // All of them first: a drawing that is refused leaves the folders as they were.
  for (const [folder, files] of Object.entries(allLayers())) {
    mkdirSync(folder, { recursive: true });
    for (const old of readdirSync(folder)) rmSync(path.join(folder, old));
    for (const [name, text] of files) writeFileSync(path.join(folder, name), text);
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
