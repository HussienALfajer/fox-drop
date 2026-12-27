import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { fileURLToPath } from 'node:url';
/* global S, document, orderTotal */
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const url = 'file:///' + at('../index.html').replaceAll('\\', '/');
const b = await chromium.launch();
await Promise.all([1,2,3,4,5].flatMap((d) => [
  (async () => {
    const p = await b.newPage({ viewport: { width: 1400, height: 1010 } }); const err = [];
    p.on('pageerror', (e) => err.push(e.message)); p.on('requestfailed', (r) => err.push(r.url()));
    await p.goto(url + '#d' + d); await p.waitForTimeout(700);
    await p.click('#play');
    await p.waitForFunction(() => S.scr === 'order' && S.stage === 6, null, { timeout: 55000 }).catch(() => err.push('TOUR DID NOT END'));
    await p.waitForTimeout(1500);
    console.log('tour', d, await p.evaluate(() => [S.scr, S.stage, document.querySelector('#play').textContent, document.querySelectorAll('.ov,.fly,.ptr').length, orderTotal()].join()), err.join('|'));
    await p.close();
  })(),
  (async () => {
    const p = await b.newPage({ viewport: { width: 360, height: 760 }, reducedMotion: 'reduce' }); const err = [];
    p.on('pageerror', (e) => err.push(e.message));
    await p.goto(url + '#d' + d); await p.waitForTimeout(700);
    const c = await p.evaluate(async () => { const w = (n) => new Promise((r) => setTimeout(r, n)); S.auto = false;
      const n = !document.querySelector('#rm').hidden; document.querySelector('.home [data-r=sh]').click(); await w(1200); const a = S.scr;
      const q = document.querySelectorAll('.rest .q-p'); q[0].click(); q[1].click(); await w(800);
      let clip = 0; document.querySelectorAll('.rest .it').forEach((i) => { const x = i.querySelector('.qty')?.getBoundingClientRect(); const y = i.querySelector('.pr')?.getBoundingClientRect(); const range = document.createRange(); if (!x || !y) return; range.selectNodeContents(i.querySelector('.pr')); const z = range.getBoundingClientRect(); if (z.left < x.right && x.left < z.right && z.top < x.bottom && x.top < z.bottom) clip++; });
      document.querySelector('.rest .cartbar').click(); await w(1200); return ['notice ' + n, a, S.scr, 'price overlaps ' + clip].join(', '); });
    console.log('calm', d, c, err.join('|')); await p.close();
  })(),
]));
await b.close();
