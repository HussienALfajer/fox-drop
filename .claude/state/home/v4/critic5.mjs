import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1300, height: 950 }, deviceScaleFactor: 3 });
p.on('pageerror', (e) => console.log('ERR', e.message));
await p.goto(`file:///${O}index.html`);
await p.waitForSelector('#phone .ph');
await p.click('[data-st="order"]'); await p.waitForTimeout(1500);
const shots = {};
for (let s = 0; s < 5; s++) {
  const c = await p.evaluate(() => window.__live.$('.doer')?.className + ' ' + window.__live.$('.oc').innerText.replace(/\n/g, ' | '));
  const info = await p.evaluate(() => window.__live.$('.doer').getAnimations({ subtree: true }).map((a) => [a.animationName, a.effect.getTiming().duration, a.effect.getTiming().delay, a.effect.getTiming().iterations].join(':')).join(' '));
  console.log(s, c, '\n  ', info);
  const box = await p.evaluate(() => { const r = window.__live.$('.oc').getBoundingClientRect(); return { x: r.x, y: r.y, width: r.width, height: 142 }; });
  shots[s] = [];
  for (const q of [0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9, 0.9999]) {
    await p.evaluate((q) => { for (const a of window.__live.$('.oc').getAnimations({ subtree: true })) { a.pause(); const t = a.effect.getTiming(); if (t.iterations === Infinity) a.currentTime = Math.max(0, t.delay) + 6000 * 0 + q * t.duration; } }, q);
    shots[s].push((await p.screenshot({ clip: box })).toString('base64'));
  }
  await p.evaluate(() => { for (const a of window.__live.$('.oc').getAnimations({ subtree: true })) a.play(); window.__live.nextStatus(); });
  await p.waitForTimeout(1500);
}
const q = await b.newPage({ viewport: { width: 1500, height: 900 } });
for (const s in shots) { await q.setContent(`<body style="margin:0;display:grid;grid-template-columns:repeat(4,370px);gap:4px">${shots[s].map((x) => `<div style="overflow:hidden;height:425px"><img style="width:1074px;" src="data:image/png;base64,${x}"></div>`).join('')}`); await q.waitForTimeout(200); await q.screenshot({ path: `${O}critic5-stage${s}.png` }); }
await b.close();
