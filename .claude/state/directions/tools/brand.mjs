// The comparison page at three widths, and both phones playing the whole order together from its own button.
/* global document, innerWidth, scrollTo */
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { fileURLToPath } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
/* `node brand.mjs` checks the logo page (images b*), `node brand.mjs figma` the Figma page (images f*). */
const figma = process.argv[2] === 'figma';
const f0 = figma ? 'f' : 'b';
const url = 'file:///' + at(figma ? '../figma.html' : '../brand.html').replaceAll('\\', '/');
const b = await chromium.launch();
const open = async (width, height, o = {}) => {
  const p = await b.newPage({ viewport: { width, height }, ...o });
  p.on('pageerror', (e) => console.log(width, 'ERR', e.message));
  p.on('requestfailed', (r) => console.log(width, 'MISSING', r.url()));
  await p.goto(url);
  await p.waitForTimeout(1800);
  return p;
};
const look = async (w, h) => {
  const p = await open(w, h);
  await p.screenshot({ path: at(`./out/${f0}${w}-top.png`) });
  const H = await p.evaluate(() => document.documentElement.scrollHeight);
  for (let y = 0; y < H; y += h * 0.8) { await p.evaluate((v) => scrollTo(0, v), y); await p.waitForTimeout(260); }
  await p.waitForTimeout(1100);
  await p.evaluate(() => scrollTo(0, document.querySelector('.bold').getBoundingClientRect().top + document.documentElement.scrollTop));
  await p.waitForTimeout(700);
  await p.screenshot({ path: at(`./out/${f0}${w}-bold.png`) });
  await p.evaluate(() => scrollTo(0, 0));
  await p.waitForTimeout(300);
  await p.screenshot({ path: at(`./out/${f0}${w}.png`), fullPage: true });
  console.log(w, 'sideways overflow', await p.evaluate(() => document.documentElement.scrollWidth - innerWidth));
  await p.close();
};
const play = async (reduced) => {
  const p = await open(1440, 900, { reducedMotion: reduced ? 'reduce' : 'no-preference' });
  await p.click('#play');
  const f = p.frames().slice(1);
  if (!reduced) { await p.waitForTimeout(9000); await p.screenshot({ path: at(`./out/${f0}-play.png`) }); }
  const t = Date.now();
  const ends = await Promise.all(f.map((x) => x.waitForFunction('S.scr === "order" && S.stage === 6', null, { timeout: 50000 }).then(() => Date.now() - t, () => 'NEVER')));
  await p.waitForTimeout(1500);
  console.log('play', reduced ? 'reduced' : 'normal', 'both reached delivery', ends.join(' / '), 'button', await p.textContent('#play'));
  await p.screenshot({ path: at(`./out/${f0}-end${reduced ? '-r' : ''}.png`) });
  await p.close();
};
await Promise.all([look(1440, 900), look(1000, 800), look(390, 800), play(false), play(true)]);
await b.close();
