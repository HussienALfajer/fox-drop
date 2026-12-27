// Frames from inside each transition: open a restaurant, go back, turn the cart into the order.
/* global CSSAnimation, S, document, setSpeed */
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const url = 'file:///' + at('../index.html').replaceAll('\\', '/');
const b = await chromium.launch();
const FIRST = ['.a-row[data-r=br]', '.b-card[data-r=sh]', '.c-sl[data-r=sh]', '.e-shop[data-r=sh]', '.f-row[data-r=br]'];
await Promise.all(
  FIRST.map(async (q, i) => {
    const d = i + 1;
    const p = await b.newPage({ viewport: { width: 1400, height: 1010 }, deviceScaleFactor: 0.8 });
    p.on('pageerror', (e) => console.log(d, 'ERR', e.message));
    await p.goto(url + '#d' + d);
    await p.waitForTimeout(1300);
    const phone = p.locator('#phone');
    const film = async (name, start) => {
      await p.evaluate(() => setSpeed(0.14));
      const t0 = Date.now();
      await p.evaluate(start.f, start.a);
      for (let k = 0; k < 9; k++) {
        const due = t0 + 180 + k * 480;
        await p.waitForTimeout(Math.max(0, due - Date.now()));
        await phone.screenshot({ path: at(`./out/s${d}-${name}-${k}.png`) });
      }
      await p.evaluate(() => { setSpeed(1); document.getAnimations().forEach((a) => a instanceof CSSAnimation || a.finish()); });
      await p.waitForTimeout(5200 - Math.min(5000, Date.now() - t0) + 500);
    };
    await film('open', { f: (q) => document.querySelector(q).click(), a: q });
    await film('back', { f: () => document.querySelector('.rest [data-act=back]').click() });
    await p.evaluate((q) => document.querySelector(q).click(), q);
    await p.waitForTimeout(1200);
    await p.evaluate(() => { const x = document.querySelectorAll('.rest .q-p'); x[0].click(); x[1].click(); });
    await p.waitForTimeout(1500);
    await film('cart', { f: () => { S.auto = false; document.querySelector('.rest .cartbar').click(); } });
    console.log(d, await p.evaluate(() => [S.scr, S.busy, document.querySelectorAll('.ov').length].join()));
  }),
);
await b.close();
for (const d of [1, 2, 3, 4, 5])
  execFileSync('ffmpeg', ['-v', 'error', '-y', ...['open', 'back', 'cart'].flatMap((n) => [...Array(9).keys()].flatMap((k) => ['-i', at(`./out/s${d}-${n}-${k}.png`)])), '-filter_complex', `${[0, 1, 2].map((r) => `${[...Array(9).keys()].map((k) => `[${r * 9 + k}:v]`).join('')}hstack=9[r${r}]`).join(';')};[r0][r1][r2]vstack=3,scale=2000:-1`, at(`./out/strip${d}.png`)]);
