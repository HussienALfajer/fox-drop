import { createRequire } from 'node:module';
import { readFileSync } from 'node:fs';
const sharp = createRequire('D:/fox-drop/node_modules/.pnpm/sharp@0.35.5_@types+node@26.6.6/node_modules/sharp/package.json')('sharp');
const D = 'D:/fox-drop/docs/brand/character/order-stages/fox-order-';
const O = 'D:/fox-drop/.claude/state/home/out/';
// name, x, y, side of the square, in the drawing's 552 units
const L = [['cooking', 290, 170, 150], ['at-door', 200, 180, 150], ['at-door', 200, 330, 200], ['waiting', 280, 130, 100], ['riding', 380, 380, 140]];
const S = 700;
const tiles = await Promise.all(L.map(async ([n, x, y, w], i) => {
  const src = readFileSync(`${D}${n}.svg`, 'utf8');
  const inner = src.replace(/^[\s\S]*?<svg[^>]*>/, '').replace(/<\/svg>\s*$/, '');
  let g = '';
  for (let k = Math.ceil(x / 10) * 10; k < x + w; k += 10) g += `<path d="M${k} ${y}V${y + w}" stroke="#000" stroke-width="${k % 50 ? 0.15 : 0.5}"/>${k % 20 ? '' : `<text x="${k}" y="${y + 5}" font-size="5">${k}</text>`}`;
  for (let k = Math.ceil(y / 10) * 10; k < y + w; k += 10) g += `<path d="M${x} ${k}H${x + w}" stroke="#000" stroke-width="${k % 50 ? 0.15 : 0.5}"/>${k % 20 ? '' : `<text x="${x}" y="${k}" font-size="5">${k}</text>`}`;
  return { input: await sharp(Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${S}" height="${S}" viewBox="${x} ${y} ${w} ${w}"><rect x="${x}" y="${y}" width="${w}" height="${w}" fill="#8fd08f"/>${inner}${g}</svg>`)).png().toBuffer(), left: (i % 3) * S, top: ((i / 3) | 0) * S };
}));
const ready = await sharp('D:/fox-drop/.claude/state/home/fox/order-ready.png').metadata();
console.log(ready.width, ready.height, readFileSync(`${D}cooking.svg`).length);
await sharp({ create: { width: S * 3, height: S * 2, channels: 3, background: '#fff' } }).composite(tiles).png().toFile(`${O}zoom.png`);
