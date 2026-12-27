// The two orange directions: screens on two sizes, transition frames, the full tour and the empty cart.
/* global CSSAnimation, S, document, jump, setSpeed, setStage */
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { mkdirSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
/* `logo` and `figma` are the pairs shown in embedded phones; without either, the two orange mixes. */
const logo = process.argv[3];
const url = 'file:///' + at({ logo: '../phone.html', figma: '../phone-figma.html' }[logo] || '../orange.html').replaceAll('\\', '/');
const WIDE = logo ? { width: 390, height: 844 } : { width: 1400, height: 1010 };
const GALLERY = logo ? ['home', 'rest', 'cart', 'order', 'o4', 'o6', 'cancel'] : ['home', 'rest', 'order'];
mkdirSync(at('../shots'), { recursive: true });
mkdirSync(at('./out'), { recursive: true });
const KEYS = { logo: ['logo-calm', 'logo-bold'], figma: ['figma-day', 'figma-night'] }[logo] || ['calm', 'bold'];
const SHOTS = ['home', 'home2', 'rest', 'cart', 'o0', 'order', 'o4', 'o5', 'o6', 'empty'];
const what = process.argv[2] || 'shots';
const b = await chromium.launch();
const open = async (d, o) => {
  const p = await b.newPage(o);
  p.on('pageerror', (e) => console.log(KEYS[d], 'ERR', e.message));
  p.on('requestfailed', (r) => console.log(KEYS[d], 'MISSING', r.url()));
  await p.goto(`${url}#d${d + 1}`);
  await p.waitForTimeout(1500);
  return p;
};
const shots = async (d, size, viewport) => {
  const p = await open(d, { viewport, deviceScaleFactor: 1.5 });
  const wide = size === 'w';
  const ev = (f, a) => p.evaluate(f, a);
  const snap = async (n) => {
    const keep = wide && GALLERY.includes(n);
    if (keep && logo) await p.locator('#phone').screenshot({ path: at(`./out/c-${KEYS[d]}-${n}.png`) });
    await p.locator('#phone').screenshot({ path: at(`./out/${size}-${KEYS[d]}-${n}.jpg`), type: 'jpeg', quality: 88 });
    if (keep) await p.locator('#phone').screenshot({ path: at(`../shots/${KEYS[d]}-${n}.jpg`), type: 'jpeg', quality: 88 });
    const over = await ev(() => { const f = document.querySelector('#phone').getBoundingClientRect(); return [...document.querySelectorAll('#phone .scr:last-of-type *')].filter((e) => { const r = e.getBoundingClientRect(); return r.width && e.closest('.scroll') && !e.closest('svg,.pic,.sc,.bit') && (r.left < f.left - 21 || r.right > f.right + 21); }).slice(0, 3).map((e) => e.className); });
    if (over.length) console.log(KEYS[d], size, n, 'OVERFLOW', over.join('|'));
  };
  await ev(() => { S.auto = false; });
  await snap('home');
  await ev(() => { document.querySelector('.home .scroll').scrollTop = 420; });
  await p.waitForTimeout(300);
  await snap('home2');
  await ev(() => document.querySelector('.a-mid').click());
  await p.waitForTimeout(1300);
  await snap('empty');
  await p.keyboard.press('Escape');
  await p.waitForTimeout(500);
  if (await ev(() => !!document.querySelector('.m-sheet'))) console.log(KEYS[d], 'SHEET STAYS');
  await ev(() => jump('rest'));
  await p.waitForTimeout(500);
  await snap('rest');
  await ev(() => { document.querySelector('.rest .scroll').scrollTop = 420; const q = document.querySelectorAll('.rest .q-p'); q[0].click(); q[1].click(); });
  await p.waitForTimeout(1700);
  await snap('cart');
  await ev(() => { S.cart = {}; jump('order'); });
  await p.waitForTimeout(700);
  await snap('o0');
  if (logo === 'figma') {
    await ev(() => { const s = document.querySelector('.order .scroll'); s.scrollTop = s.scrollHeight; });
    await p.waitForTimeout(300);
    await snap('cancel');
    await ev(() => { document.querySelector('.order .scroll').scrollTop = 0; });
  }
  await ev(() => setStage(1, true));
  await p.waitForTimeout(2500);
  await snap('order');
  await ev(() => setStage(4));
  await p.waitForTimeout(3200);
  await snap('o4');
  await p.waitForTimeout(2400);
  await ev(() => setStage(5));
  await p.waitForTimeout(1300);
  await snap('o5');
  await ev(() => setStage(6));
  await p.waitForTimeout(2200);
  await snap('o6');
  if (!d && !logo) await p.screenshot({ path: at(`./out/${size}-page.png`), fullPage: true });
  await p.close();
};
const strip = async (d) => {
  const p = await open(d, { viewport: WIDE, deviceScaleFactor: 0.8 });
  const film = async (name, f) => {
    await p.evaluate(() => setSpeed(0.14));
    const t0 = Date.now();
    await p.evaluate(f);
    for (let k = 0; k < 9; k++) {
      await p.waitForTimeout(Math.max(0, t0 + 180 + k * 480 - Date.now()));
      await p.locator('#phone').screenshot({ path: at(`./out/x${d}-${name}-${k}.png`) });
    }
    await p.evaluate(() => { setSpeed(1); document.getAnimations().forEach((a) => a instanceof CSSAnimation || a.finish()); });
    await p.waitForTimeout(900);
  };
  await film('hero', () => document.querySelector('.home .a-hero').click());
  await p.evaluate(() => document.querySelector('.rest [data-act=back]').click());
  await p.waitForTimeout(1300);
  await film('open', () => document.querySelector('.a-row[data-r=br]').click());
  await p.evaluate(() => { const x = document.querySelectorAll('.rest .q-p'); x[0].click(); x[1].click(); });
  await p.waitForTimeout(1500);
  await film('cart', () => { S.auto = false; document.querySelector('.rest .cartbar').click(); });
  await p.evaluate(() => setStage(5));
  await p.waitForTimeout(1500);
  await film('done', () => setStage(6));
  await p.close();
  const rows = ['hero', 'open', 'cart', 'done'];
  execFileSync('ffmpeg', ['-v', 'error', '-y', ...rows.flatMap((n) => [...Array(9).keys()].flatMap((k) => ['-i', at(`./out/x${d}-${n}-${k}.png`)])), '-filter_complex', `${rows.map((_, r) => `${[...Array(9).keys()].map((k) => `[${r * 9 + k}:v]`).join('')}hstack=9[r${r}]`).join(';')};[r0][r1][r2][r3]vstack=4,scale=2000:-1`, at(`./out/x-${KEYS[d]}.png`)]);
};
const tour = async (d, reduced) => {
  const p = await open(d, { viewport: WIDE, reducedMotion: reduced ? 'reduce' : 'no-preference' });
  await p.evaluate(() => document.querySelector('#play').click());
  await p.waitForFunction(() => S.scr === 'order' && S.stage === 6, null, { timeout: 55000 }).catch(() => console.log(KEYS[d], 'TOUR DID NOT END'));
  await p.waitForTimeout(1500);
  console.log('tour', KEYS[d], reduced ? 'reduced' : 'normal', await p.evaluate(() => [S.scr, S.stage, document.querySelectorAll('.ov,.fly,.ptr').length].join()));
  await p.close();
};
if (what === 'shots') {
  const sizes = { w: WIDE, m: { width: 360, height: 760 } };
  await Promise.all([0, 1].flatMap((d) => Object.entries(sizes).map(([s, v]) => shots(d, s, v))));
  for (const s of ['w', 'm'])
    KEYS.forEach((k) => execFileSync('ffmpeg', ['-v', 'error', '-y', ...SHOTS.flatMap((n) => ['-i', at(`./out/${s}-${k}-${n}.jpg`)]), '-filter_complex', `${SHOTS.map((_, i) => `[${i}]scale=400:-2[a${i}]`).join(';')};${[0, 5].map((o) => `${[0, 1, 2, 3, 4].map((i) => `[a${o + i}]`).join('')}hstack=5[r${o}]`).join(';')};[r0][r5]vstack=2`, at(`./out/${s}-${k}.png`)]));
} else await Promise.all(what === 'strip' ? [0, 1].map(strip) : [tour(0), tour(1), tour(0, true), tour(1, true)]);
await b.close();
