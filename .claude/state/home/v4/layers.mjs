// The five stages, each split at what the fox holds or stands beside. Units: the drawing's own 552.
// A layer is a window over the untouched drawing; at rest the windows together are the drawing itself.
import { readFileSync } from 'node:fs';
const A = [[0, 0], [552, 0], [552, 552], [0, 552]];
const CUTS = {
  waiting: [['fox', [[0, 0], [359, 0], [359, 158.5], [552, 158.5], [552, 552], [0, 552]]], ['paper', [[359, 0], [552, 0], [552, 158.5], [359, 158.5]]]],
  cooking: [
    ['pan', [[374, 250], [381, 246], [396, 242], [414, 229.5], [437, 204], [486, 202], [552, 190], [552, 330], [400, 330], [396, 291], [386, 284], [374, 282]]],
    ['fox', [[0, 0], [338, 0], [338, 200], [345, 243], [372, 243], [374, 262], [375, 276], [386, 284], [396, 291], [400, 330], [552, 330], [552, 552], [0, 552]]],
    ['steam', [[446, 0], [552, 0], [552, 108.5], [470, 108.5], [466, 113.5], [446, 113.5]]],
    ['carrot', [[430.0, 196.0], [428.9, 204.7], [425.5, 212.8], [420.2, 219.7], [413.2, 225.0], [405.2, 228.4], [396.5, 229.5], [387.8, 228.4], [379.8, 225.0], [372.8, 219.7], [367.5, 212.8], [364.1, 204.7], [363.0, 196.0], [364.1, 187.3], [367.5, 179.2], [372.8, 172.3], [379.8, 167.0], [387.8, 163.6], [396.5, 162.5], [405.2, 163.6], [413.2, 167.0], [420.2, 172.3], [425.5, 179.2], [428.9, 187.3]]],
    ['onion', [[420, 135], [440, 122], [462, 118], [466, 114.5], [469, 111], [486, 111], [492, 122], [520, 135], [520, 185], [500, 198], [441, 198], [428, 186], [420, 170]]],
    ['skewer', [[330, 30], [444, 30], [444, 88], [400, 126], [372, 148], [330, 148]]],
    /* The pan's front wall, over the food that lies in it. */
    ['pan front', [[396.5, 257.5], [407.5, 262], [430, 260], [455, 253], [480, 241], [499, 224], [505, 214], [524, 214], [524, 312], [396, 312]]],
  ],
  ready: [['fox', [[0, 0], [360, 0], [388, 120], [398, 180], [368, 208], [366, 234], [386, 262], [388, 280], [552, 284], [552, 552], [0, 552]]], ['sparks', [[368, 208], [398, 180], [552, 180], [552, 284], [388, 280], [386, 262], [366, 234]]]],
  riding: [['fox', [[0, 0], [552, 0], [552, 415], [420, 427], [420, 552], [0, 552]]]],
  'at-door': [
    ['door', [[294, 0], [552, 0], [552, 552], [304, 552], [304, 214], [290, 208], [290, 170], [294, 163], [294, 0]]],
    ['fox', [[0, 0], [294, 0], [294, 163], [290, 170], [290, 208], [303, 214], [303, 235], [316, 231.5], [322, 233], [324, 240], [320, 246], [311, 251], [313, 258], [312, 268], [304, 279], [303, 300], [303, 552], [0, 552]]],
  ],
};
/* Under his finger the drawing has no bell: it is drawn whole again, and the two strokes ring on their own. */
const RING = ['M295 190C297 180 303 171 312 165', 'M305.5 205C307 196 310 189 315 183'];
const BELL = `<path d="M309 212V300" stroke="#fefbf1" stroke-width="10"/>${RING.map((d) => `<path d="${d}" fill="none" stroke="#fefbf1" stroke-width="11" stroke-linecap="round"/>`).join('')}<rect x="316" y="213.5" width="22" height="42.5" rx="7" fill="#fefbf1" stroke="#072654" stroke-width="2.8"/><ellipse cx="325.5" cy="234.5" rx="7" ry="11" fill="#fc6926" stroke="#174aa0" stroke-width="1.6"/><path d="M321 229C322 226 325 225 328 226" stroke="#ffa071" stroke-width="2" fill="none" stroke-linecap="round"/>`;
const wrap = (s) => `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="480" height="480" viewBox="0 0 552 552">${s}</svg>`;
export async function layers({ root, ready, sharp }) {
  const out = {};
  for (const [stage, cuts] of Object.entries(CUTS)) {
    const inner = stage === 'ready' ? `<image width="552" height="552" xlink:href="data:image/png;base64,${(await sharp(Buffer.from(ready.split(',')[1], 'base64')).png().toBuffer()).toString('base64')}"/>` : readFileSync(`${root}docs/brand/character/order-stages/fox-order-${stage}.svg`, 'utf8').replace(/^[\s\S]*?<svg[^>]*>/, '').replace(/<\/svg>\s*$/, '');
    /* The ready drawing is trimmed to its edges: smaller, so its shoes stand where the others' do. */
    const seat = (s) => (stage === 'ready' ? `<g transform="translate(14 4) scale(0.95)">${s}</g>` : s);
    const draw = async (s) => `data:image/webp;base64,${(await sharp(Buffer.from(wrap(seat(s)))).webp({ quality: 90, alphaQuality: 100 }).toBuffer()).toString('base64')}`;
    out[stage] = await Promise.all(cuts.map(async ([n, p]) => [n, await draw(`${{ carrot: '<circle cx="396.5" cy="196" r="40" fill="#fefbf1"/>', pan: '<path d="M350 292L382 272" stroke="#fefbf1" stroke-width="34"/><path d="M350 292L382 272" stroke="#072654" stroke-width="17"/><path d="M350 292L382 272" stroke="#174aa0" stroke-width="11.5"/>', onion: '<circle cx="463" cy="156.5" r="42" fill="#fefbf1"/>' }[n] || ''}<clipPath id="c"><polygon points="${(p || A).map((q) => q.join()).join(' ')}"/></clipPath><g clip-path="url(#c)">${inner}</g>${n === 'door' ? BELL : ''}`)]));
    if (stage === 'riding') for (const [n, d] of [['line1', 'M434 443H474'], ['line2', 'M450 476H502']]) out[stage].push([n, await draw(`<path d="${d}" stroke="#174aa0" stroke-width="9" stroke-linecap="round"/>`)]);
    if (stage === 'at-door') out[stage].push(['knock', await draw(RING.map((d) => `<path d="${d}" fill="none" stroke="#072654" stroke-width="6" stroke-linecap="round"/>`).join(''))]);
    if (stage === 'riding') {
      /* The wheels are round: marks on the tyre and the white ring show them turning, behind the fork and the guard. */
      const marks = (x, y) => [0, 60, 120, 180, 240, 300].map((a) => `<g transform="rotate(${a} ${x} ${y})"><path d="M${x} ${y + 36}V${y + 44}" stroke="#5a86d6" stroke-width="4.5" stroke-linecap="round"/>${a % 120 ? '' : `<path d="M${x} ${y + 21}V${y + 26}" stroke="#174aa0" stroke-width="5"/>`}</g>`).join('');
      out[stage].push(['wheel a', await draw(marks(122, 480))], ['wheel b', await draw(marks(357, 482))]);
    }
  }
  return out;
}
