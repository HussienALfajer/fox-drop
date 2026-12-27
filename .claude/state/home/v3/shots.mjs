// What the owner meets: the page, the two choosers, and the bell page at rest.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
await Promise.all([[1300, 950, 'wide'], [390, 844, 'narrow']].map(async ([w, h, n]) => {
  const p = await b.newPage({ viewport: { width: w, height: h } });
  p.on('pageerror', (e) => console.log('ERR', e.message));
  await p.goto(`file:///${O}page.html`);
  await p.waitForTimeout(1800);
  await p.screenshot({ path: `${O}s-${n}-top.png` });
  for (const k of ['card', 'trip']) { await p.locator(`#w-${k}`).scrollIntoViewIfNeeded(); await p.locator(`#w-${k}`).screenshot({ path: `${O}s-${n}-${k}.png` }); }
  if (n === 'wide') { await p.click('[data-st="bellNone"]'); await p.waitForTimeout(1500); await p.locator('#phone').screenshot({ path: `${O}s-bell.png` }); }
  console.log(n, await p.evaluate(() => document.documentElement.scrollWidth));
}));
await b.close();
