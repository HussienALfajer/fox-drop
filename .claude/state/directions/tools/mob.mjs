import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { fileURLToPath } from 'node:url';
/* global S, document, getComputedStyle, innerWidth, jump, phone, setStage */
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const url = 'file:///' + at('../index.html').replaceAll('\\', '/');
const b = await chromium.launch();
await Promise.all([1,2,3,4,5].map(async (d) => {
  const p = await b.newPage({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  p.on('pageerror', (e) => console.log(d, 'ERR', e.message));
  await p.goto(url + '#d' + d); await p.waitForTimeout(1200);
  await p.evaluate(() => { S.auto = false; jump('order'); }); await p.waitForTimeout(500);
  await p.evaluate(() => setStage(6)); await p.waitForTimeout(1800);
  console.log(d, await p.evaluate(() => { const r = phone.getBoundingClientRect(); const s = document.querySelector('.order .scroll'); return JSON.stringify({ w: r.width, h: r.height, overflowX: document.documentElement.scrollWidth - innerWidth, scroll: [s.scrollTop, s.clientHeight, s.scrollHeight], hidden: [...document.querySelectorAll('.order [data-in]')].filter((e) => getComputedStyle(e).opacity < 1).length }); }));
  await p.locator('#phone').scrollIntoViewIfNeeded(); await p.screenshot({ path: at(`./out/mob${d}.png`) });
}));
await b.close();
