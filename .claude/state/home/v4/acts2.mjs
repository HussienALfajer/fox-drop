// Each stage at eight moments of its loop, near, by day and by night. The first moment is the drawing itself.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1720, height: 2300 }, deviceScaleFactor: 1 });
p.on('pageerror', (e) => console.log('ERR', e.message));
await p.goto(`file:///${O}index.html`);
await p.evaluate(() => {
  document.body.innerHTML = '<div id="g" class="ph" style="width:1720px;height:auto;position:static;border-radius:0;display:grid;grid-template-columns:repeat(4,1fr);gap:6px;padding:6px"></div>';
  const T = { waiting: 3200, cooking: 2000, ready: 2400, riding: 1100, 'at-door': 2800 };
  for (const st of [1, 3, 4]) for (let i = 0; i < 8; i++) {
    const g = document.getElementById('g');
    g.insertAdjacentHTML('beforeend', `<span style="position:relative;height:430px;background:${i % 2 ? '#fddcc0' : '#f9d0ae'}"><span class="fx" style="width:420px;height:420px">${tripFox(st)}</span></span>`);
    for (const a of g.lastElementChild.getAnimations({ subtree: true })) (a.pause(), (a.currentTime = (T[TRIP[st]] * [0.1, 0.2, 0.3, 0.38, 0.47, 0.55, 0.65, 0.8][i])));
  }
});
await p.waitForTimeout(400);
await p.locator('#g').screenshot({ path: `${O}acts-near.png` });
await b.close();
