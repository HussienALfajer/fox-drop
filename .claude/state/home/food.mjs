// The categories' movements near, at eight moments; and the order's fox in each stage.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const HERE = 'D:/fox-drop/.claude/state/home/';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1000, height: 1100 }, deviceScaleFactor: 1.5 });
p.on('pageerror', (e) => console.log('ERR', e.message));
await p.goto(`file:///${HERE}out/index.html`);
await p.evaluate(() => {
  const T = [0, 0.14, 0.28, 0.42, 0.56, 0.7, 0.85, 1];
  document.body.innerHTML = '<div class="ph" data-theme="day" style="width:1000px;height:auto;border-radius:0;position:static;display:grid;grid-template-columns:repeat(8,1fr);gap:8px;padding:8px" id="g"></div>';
  const g = document.getElementById('g');
  for (const k of Object.keys(FOODS)) for (const t of T) {
    g.insertAdjacentHTML('beforeend', `<div class="cat" style="width:auto;display:grid;place-items:center"><span style="background:var(--color-tint-peach);display:grid;place-items:center;width:72px;height:72px;border-radius:20px">${art(k, true)}</span></div>`);
    if (t < 1) playFood(g.lastElementChild.querySelector('svg'), k, t);
  }
  for (let st = 0; st < 5; st++) for (const t of T) {
    g.insertAdjacentHTML('beforeend', `<span class="fx" style="width:100px;height:90px;overflow:hidden;background:var(--color-tint-peach)"><img src="${FOX[`order-${TRIP[st]}`]}" alt=""></span>`);
    act(g.lastElementChild.firstChild, st, t);
  }
});
await p.waitForTimeout(200);
await p.locator('#g').screenshot({ path: `${HERE}out/food.png` });
await b.close();
