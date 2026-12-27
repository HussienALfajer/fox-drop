// Screens of the five directions, taken side by side in one browser, joined into sheets.
/* global S, document, jump, setStage */
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { mkdirSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const url = 'file:///' + at('../index.html').replaceAll('\\', '/');
mkdirSync(at('../shots'), { recursive: true });
mkdirSync(at('./out'), { recursive: true });
const b = await chromium.launch();
const mobile = process.argv.includes('mobile');
await Promise.all(
  [1, 2, 3, 4, 5].map(async (d) => {
    const p = await b.newPage({ viewport: mobile ? { width: 360, height: 760 } : { width: 1400, height: 1010 }, deviceScaleFactor: 1.5 });
    p.on('pageerror', (e) => console.log(d, 'ERR', e.message));
    await p.goto(url + '#d' + d);
    await p.waitForTimeout(1500);
    const phone = p.locator('#phone');
    const snap = (n, keep) => phone.screenshot({ path: at(keep && !mobile ? `../shots/d${d}-${n}.jpg` : `./out/d${d}-${n}.jpg`), type: 'jpeg', quality: 88 });
    const ev = (f, a) => p.evaluate(f, a);
    await ev(() => { S.auto = false; });
    await snap('home', 1);
    await ev(() => { document.querySelector('.home .scroll').scrollTop = 420; });
    await p.waitForTimeout(300);
    await snap('home2');
    await ev(() => jump('rest'));
    await p.waitForTimeout(500);
    await snap('rest', 1);
    await ev(() => { document.querySelector('.rest .scroll').scrollTop = 420; const q = document.querySelectorAll('.rest .q-p'); q[0].click(); q[1].click(); });
    await p.waitForTimeout(1700);
    await snap('cart');
    await ev(() => { jump('order'); });
    await p.waitForTimeout(700);
    await snap('o0');
    await ev(() => setStage(1, true));
    await p.waitForTimeout(700);
    await snap('order', 1);
    await ev(() => setStage(4));
    await p.waitForTimeout(2600);
    await snap('o4');
    await p.waitForTimeout(2600);
    await ev(() => { document.querySelector('.order .scroll').scrollTop = 300; setStage(5); });
    await p.waitForTimeout(900);
    await snap('o5');
    await ev(() => { document.querySelector('.order .scroll').scrollTop = 0; setStage(6); });
    await p.waitForTimeout(1900);
    await snap('o6');
    if (d === 1) await p.screenshot({ path: at(`./out/page${mobile ? '-m' : ''}.png`), fullPage: true });
  }),
);
await b.close();
for (const k of ['home', 'home2', 'rest', 'cart', 'o0', 'order', 'o4', 'o5', 'o6']) {
  const dir = ['home', 'rest', 'order'].includes(k) && !mobile ? '../shots' : './out';
  execFileSync('ffmpeg', ['-v', 'error', '-y', ...[1, 2, 3, 4, 5].flatMap((d) => ['-i', at(`${dir}/d${d}-${k}.jpg`)]), '-filter_complex', '[0]scale=500:-2,crop=500:880:0:0[a];[1]scale=500:-2,crop=500:880:0:0[b];[2]scale=500:-2,crop=500:880:0:0[c];[3]scale=500:-2,crop=500:880:0:0[d];[4]scale=500:-2,crop=500:880:0:0[e];[a][b][c][d][e]hstack=5,scale=2000:-1', at(`./out/${mobile ? 'm-' : ''}${k}.png`)]);
}
