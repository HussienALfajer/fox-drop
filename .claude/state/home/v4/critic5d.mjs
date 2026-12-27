import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1300, height: 1500 }, deviceScaleFactor: 8 });
await p.goto(`file:///${O}index.html`); await p.waitForSelector('#phone .ph');
const out = [];
for (const th of ['day', 'night']) {
  await p.click(`[data-set="theme"][data-v="${th}"]`); await p.click('[data-st="order"]'); await p.waitForTimeout(1200);
  const at = async (q, x, y, w, h) => { await p.evaluate((q) => { for (const a of window.__live.$('.oc').getAnimations({ subtree: true })) { a.pause(); a.currentTime = q * a.effect.getTiming().duration; } }, q); const f = await p.evaluate(() => { const r = window.__live.$('.oc .fx').getBoundingClientRect(); return { x: r.x, y: r.y, w: r.width }; }); console.log(f.w); out.push((await p.screenshot({ clip: { x: f.x + x * f.w, y: f.y + y * f.w, width: w * f.w, height: h * f.w } })).toString('base64')); };
  await at(0, 0.52, 0.3, 0.45, 0.35); await at(0.36, 0.52, 0.3, 0.45, 0.35); await at(0.47, 0.52, 0.2, 0.45, 0.35);
  await p.evaluate(() => window.__live.nextStatus()); await p.waitForTimeout(1200); await at(0, 0.2, 0.65, 0.45, 0.35);
}
await p.click('[data-st="voteBad"]'); await p.waitForTimeout(800);
for (const t of ['night', 'day']) { await p.click(`[data-set="theme"][data-v="${t}"]`); await p.waitForTimeout(800); console.log(t, await p.evaluate(() => { const n = document.querySelector('#phone .note[role=alert]'); const c = getComputedStyle(n); return c.color + ' on ' + c.backgroundColor; })); }
const q = await b.newPage({ viewport: { width: 1640, height: 700 } });
await q.setContent(`<body style="margin:0;display:grid;grid-template-columns:repeat(4,405px);gap:5px;background:#888">${out.map((x) => `<img style="width:405px" src="data:image/png;base64,${x}">`).join('')}`); await q.waitForTimeout(300); await q.screenshot({ path: `${O}critic5-zoom.png` });
await b.close();
