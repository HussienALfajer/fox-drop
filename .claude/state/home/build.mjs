// Puts the drawing together: out/index.html (the brand's typeface from this machine) and out/page.html (a web font, for sending).
import { layers } from './layers.mjs';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
const ROOT = 'D:/fox-drop/';
const HERE = `${ROOT}.claude/state/home/`;
const V2 = `${ROOT}.claude/state/signin/v2/src/`;
const sharp = createRequire(`${ROOT}node_modules/.pnpm/sharp@0.35.5_@types+node@26.6.6/node_modules/sharp/package.json`)('sharp');
const read = (p) => readFileSync(p, 'utf8');
const svg = (s) => `data:image/svg+xml;base64,${Buffer.from(s).toString('base64')}`;
async function cut(file, tight = false) {
  const { data, info } = await sharp(file).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  for (let i = 0; i < data.length; i += 4) {
    const most = Math.max(data[i], data[i + 2]);
    const over = data[i + 1] - most;
    if (over <= 8) continue;
    const a = Math.max(0, 1 - over / 170);
    data[i + 3] = a < 0.06 ? 0 : Math.round(a * 255);
    data[i + 1] = most;
    if (a > 0 && a < 1) for (const c of [0, 1, 2]) data[i + c] = Math.min(data[i + c], [2, 37, 88][c] + 40);
  }
  let pic = sharp(data, { raw: info });
  /* A whole figure fills its square, as the approved stages do. */
  if (tight) pic = sharp(await pic.png().toBuffer()).trim({ background: { r: 0, g: 0, b: 0, alpha: 0 } });
  const out = await pic.resize(720, 720, { fit: 'contain', position: 'bottom', background: { r: 0, g: 0, b: 0, alpha: 0 } }).webp({ quality: 90 }).toBuffer();
  return `data:image/webp;base64,${out.toString('base64')}`;
}
const FOX = {};
for (const n of ['locate', 'location-off', 'offline', 'outside-zone', 'emergency-stop', 'asleep', 'morning', 'noon', 'evening', 'night', 'sign-in', 'number-ask', 'number-verified', 'code-attempts-spent']) FOX[n] = svg(read(`${ROOT}docs/brand/character/scenes/fox-scene-${n}.svg`));
for (const n of ['zone-voted', 'no-restaurants']) FOX[n] = existsSync(`${HERE}fox/${n}.png`) ? await cut(`${HERE}fox/${n}.png`) : FOX['outside-zone'];
for (const n of ['waiting', 'cooking', 'riding', 'at-door']) FOX[`order-${n}`] = svg(read(`${ROOT}docs/brand/character/order-stages/fox-order-${n}.svg`));
for (const n of ['smile', 'cooking', 'delivering', 'riding', 'happy']) FOX[`head-${n}`] = svg(read(`${ROOT}docs/brand/character/heads/fox-head-${n}.svg`));
FOX['order-ready'] = await cut(`${HERE}fox/order-ready.png`, true);
for (const n of ['no-results', 'no-notifications', 'no-orders']) FOX[n] = existsSync(`${HERE}fox/${n}.png`) ? await cut(`${HERE}fox/${n}.png`) : FOX['outside-zone'];
const STAGE = await layers({ root: ROOT, ready: FOX['order-ready'], sharp });
const PHOTO = {};
for (const n of ['shawarma', 'burger', 'kebab', 'pizza']) if (existsSync(`${HERE}photo/${n}.png`)) PHOTO[n] = `data:image/webp;base64,${(await sharp(`${HERE}photo/${n}.png`).resize(780).webp({ quality: 78 }).toBuffer()).toString('base64')}`;
const ICONS = {};
for (const [, n, line, ember, gap] of read(`${ROOT}packages/core_ui/lib/src/icons.dart`).split('const FoxGlyph(')[0].matchAll(/^ {2}(\w+)\(\s*'([^']+)',?(?:\s*ember:\s*'([^']+)',)?(?:\s*\/\/[^\n]*)*(?:\s*gap:\s*'([^']+)',)?/gm)) ICONS[n] = { line, ember, gap };
const T = JSON.parse(read(`${ROOT}packages/tokens/tokens.json`));
const TOKENS = { curve: T.curve, spring: T.spring, duration: T.duration };
const big = Object.entries(T.type).map(([k, v]) => `--type-${k}:${T.font.weights[v.weight]} ${v.size * 1.3}px/${v.line * 1.3}px var(--font-family);`).join('');
const art = read(`${ROOT}.claude/state/directions/art.js`).split('/* A drawn sample map')[0].split('const IC = {')[0];
const mapSvg = read(`${ROOT}.claude/state/directions/art.js`).match(/const mapSvg = [\s\S]*?<\/svg>`;/)[0].replace(/<g class="rider">[\s\S]*<\/g><\/svg>`;/, '</svg>`;').replace(/<path class="route-bg"[\s\S]*?\n/, '').replace(/<g transform="translate\(300 65\)">[\s\S]*?<\/svg>/, '</svg>');
const city = read(`${V2}phone.js`).match(/const CITY = \(\(\) => \{[\s\S]*?\n\}\)\(\);/)[0];
const data = `const TOKENS=${JSON.stringify(TOKENS)};const ICONS=${JSON.stringify(ICONS)};const FOX=${JSON.stringify(FOX)};const PHOTO=${JSON.stringify(PHOTO)};const STAGE=${JSON.stringify(STAGE)};const MARK=${JSON.stringify(svg(read(`${ROOT}docs/brand/logo/mark/mark-orange.svg`)))};\n(()=>{${art};window.art=art;})();\n${mapSvg}\n${city}`;
const faces = [['Book', 400], ['Medium', 500], ['Bold', 700]];
const up = '../../../../packages/core_ui/fonts/';
const local = `<style>${faces.map(([n, w]) => `@font-face{font-family:'CoFo Sans Pro Arabic';font-weight:${w};src:url('${up}CoFoSansProArabic-${n}.ttf')}@font-face{font-family:'FoxDrop Lira';font-weight:${w};unicode-range:U+20BA;src:url('${up}FoxDropLira-${n}.ttf')}`).join('')}</style>`;
const web = '<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Rubik:wght@400;500;700&display=swap">';
const tokens = read(`${ROOT}packages/tokens/generated/tokens.css`);
const make = (font, family, alt = false) => {
  const parts = {
    '<!--FONT-->': font,
    '/*TOKENS*/': `${tokens.replace(/--font-family: [^;]+;/, `--font-family: ${family}, 'Segoe UI', Tahoma, sans-serif;`)}\n.ph.big{${big}}`,
    '/*SCREEN*/': read(`${HERE}src/screen.css`),
    '/*PAGE*/': read(`${HERE}src/page.css`) + (alt ? read(`${HERE}alt/alt.css`) : ''),
    '/*DATA*/': data,
    '/*JS*/': (alt ? ['src/motion', 'src/data', 'src/parts', 'src/screen', 'alt/alt', 'alt/page'] : ['src/motion', 'src/data', 'src/parts', 'src/screen', 'src/page']).map((n) => read(`${HERE}${n}.js`)).join('\n'),
  };
  let page = read(`${HERE}${alt ? 'alt' : 'src'}/index.html`);
  for (const [k, v] of Object.entries(parts)) page = page.replace(k, () => v);
  return page;
};
mkdirSync(`${HERE}out`, { recursive: true });
writeFileSync(`${HERE}out/index.html`, make(local, "'FoxDrop Lira', 'CoFo Sans Pro Arabic'"));
writeFileSync(`${HERE}out/page.html`, make(web, 'Rubik'));
writeFileSync(`${HERE}out/alt.html`, make(local, "'FoxDrop Lira', 'CoFo Sans Pro Arabic'", true));
writeFileSync(`${HERE}out/alt-page.html`, make(web, 'Rubik', true));
console.log('built', Math.round(read(`${HERE}out/page.html`).length / 1024), 'KB, icons', Object.keys(ICONS).join(' '));
