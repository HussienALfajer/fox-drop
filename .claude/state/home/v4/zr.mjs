import { createRequire } from 'node:module';
import { readFileSync } from 'node:fs';
const sharp = createRequire('D:/fox-drop/node_modules/.pnpm/sharp@0.35.5_@types+node@26.6.6/node_modules/sharp/package.json')('sharp');
const m = readFileSync('out/page.html', 'utf8').match(/"order-ready":"data:image\/webp;base64,([^"]+)"/)[1];
let g = '';
for (let k = 0; k < 552; k += 10) g += `<path d="M${k} 0V552M0 ${k}H552" stroke="#000" stroke-width="${k % 50 ? 0.2 : 0.7}"/>${k % 50 ? '' : `<text x="${k}" y="10" font-size="11">${k}</text><text y="${k}" font-size="11">${k}</text>`}`;
await sharp(Buffer.from(m, 'base64')).resize(1104).flatten({ background: '#8fd08f' }).composite([{ input: Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="1104" height="1104" viewBox="0 0 552 552">${g}</svg>`) }]).png().toFile('out/zr.png');
