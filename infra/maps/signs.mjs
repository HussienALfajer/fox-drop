// Writes the sprites of the customer app's map (CU §11.3): one small sign for
// each kind of known place, from the approved drawing, in the design values'
// colours by day and by night, at 1x and 2x. style.mjs calls it.
import { hex, load, MODES } from '@fox-drop/tokens/values';
import { Resvg } from '@resvg/resvg-js';

export const LOOKS = MODES;

/** The design values that the signs are drawn in; a tree is green. */
export const SIGN = 'text';
export const TREE = 'ok';

/** Each sign on a square of 24. */
export const SIGNS = {
  castle: 'M5 20V6h3v3h2.5V6h3v3H16V6h3v14h-5v-4a2 2 0 0 0-4 0v4Z',
  mosque:
    'M4 20v-7h16v7h-5v-2.5a3 3 0 0 0-6 0V20Z M6 12a6 6 0 0 1 5.2-5.9V3.5h1.6v2.6A6 6 0 0 1 18 12Z',
  tree: 'M11 21v-5.1a6.2 6.2 0 1 1 2 0V21Z',
  shop: 'M4 4h16l1 6a3 3 0 0 1-6 0 3 3 0 0 1-6 0 3 3 0 0 1-6 0Z M5 14.5h14V20H5Z',
  care: 'M9 4h6v5h5v6h-5v5H9v-5H4V9h5Z',
  school: 'M12 4L22 9L12 14L2 9Z M6 12.5L12 15.5L18 12.5V17L12 20L6 17Z',
  ring: 'M12 4a8 8 0 1 1 0 16 8 8 0 0 1 0-16Zm0 4.5a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7Z',
};

/** The side of a sign on the screen, and the space around it in the picture. */
const SIDE = 16;
const GAP = 2;

/**
 * An empty square: what stands on the map (the captain, the pin, the buttons)
 * lays it under itself, and the names of places give way to it.
 */
export const ROOM = 'room';

/** The sprite of one look: its picture, and where each sign is in it. */
export function sprite(look, scale) {
  const { tokens } = load();
  const colour = (sign) => hex(tokens, sign === 'tree' ? TREE : SIGN, look);
  const names = [...Object.keys(SIGNS), ROOM];
  const step = SIDE + GAP;
  const [width, height] = [names.length * step, step].map((side) => side * scale);
  const index = Object.fromEntries(
    names.map((name, i) => [
      name,
      {
        x: i * step * scale,
        y: 0,
        width: SIDE * scale,
        height: SIDE * scale,
        pixelRatio: scale,
      },
    ]),
  );
  const paths = Object.entries(SIGNS).map(
    ([name, path], i) =>
      `<path transform="translate(${i * step}) scale(${SIDE / 24})" fill="${colour(name)}" d="${path}"/>`,
  );
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${names.length * step} ${step}">${paths.join('')}</svg>`;
  return { index, png: new Resvg(svg).render().asPng() };
}
