import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
const sheet = async (name, arr, w, cols) => { const q = await b.newPage({ viewport: { width: cols * (w + 4), height: 400 } }); await q.setContent(`<body style="margin:0;display:grid;grid-template-columns:repeat(${cols},${w}px);gap:4px;background:#888">${arr.map((x) => `<img style="width:${w}px" src="data:image/png;base64,${x.toString('base64')}">`).join('')}`); await q.waitForTimeout(200); await q.screenshot({ path: `${O}critic5-${name}.png`, fullPage: true }); await q.close(); };
const open = async (opt = {}) => { const p = await b.newPage({ viewport: { width: 1300, height: 1500 }, deviceScaleFactor: 3, ...opt }); p.on('pageerror', (e) => console.log('ERR', e.message)); await p.goto(`file:///${O}index.html`); await p.waitForSelector('#phone .ph'); return p; };
const p = await open();
for (const theme of ['day', 'night']) {
  await p.click(`[data-set="theme"][data-v="${theme}"]`); await p.click('[data-st="order"]'); await p.waitForTimeout(1200);
  const out = [];
  for (let s = 0; s < 4; s++) {
    const f = await p.evaluate(() => { const r = window.__live.$('.oc .fx').getBoundingClientRect(); return { x: r.x - 4, y: r.y - 4, width: r.width + 14, height: r.height + 8 }; });
    if (s < 3) for (const q of s === 0 ? [0, 0.1, 0.25, 0.32, 0.4, 0.47, 0.55, 0.65] : s === 1 ? [0, 0.2, 0.36, 0.7] : [0, 0.25, 0.5, 0.75]) {
      await p.evaluate((q) => { for (const a of window.__live.$('.oc').getAnimations({ subtree: true })) { const t = a.effect.getTiming(); if (t.iterations === Infinity) { a.pause(); a.currentTime = Math.max(0, t.delay) + q * t.duration; } } }, q);
      out.push(await p.screenshot({ clip: f }));
    }
    await p.evaluate(() => { for (const a of window.__live.$('.oc').getAnimations({ subtree: true })) a.play(); window.__live.nextStatus(); }); await p.waitForTimeout(1200);
  }
  await sheet(`near-${theme}`, out, 440, 4);
}
await p.click('[data-set="theme"][data-v="day"]');
// running animations when hidden
const run = () => p.evaluate(() => window.__live.$('.oc')?.getAnimations({ subtree: true }).filter((a) => a.playState === 'running').length);
await p.click('[data-st="order"]'); await p.waitForTimeout(900); console.log('visible', await run());
await p.evaluate(() => { window.__live.$('.scroll').scrollTop = 700; }); await p.waitForTimeout(900); console.log('scrolled off', await run());
await p.evaluate(() => { window.__live.$('.scroll').scrollTop = 0; window.__live.toTab(2); }); await p.waitForTimeout(1200); console.log('other tab', await run(), await p.evaluate(() => { const e = window.__live.$('.doer'); return e && getComputedStyle(e).visibility + e.checkVisibility({ visibilityProperty: true, opacityProperty: true }); }));
await p.evaluate(() => window.__live.toTab(0)); await p.waitForTimeout(900);
// the nav, near
const navs = [];
for (const small of ['', '1']) for (const big of ['', '1']) { await p.click(`[data-set="small"][data-v="${small}"]`); await p.click(`[data-set="big"][data-v="${big}"]`); for (const t of [0, 1, 2, 3]) { await p.evaluate((t) => window.__live.toTab(t), t); await p.waitForTimeout(900);
  console.log(small || 'L', big || 'n', t, await p.evaluate((t) => { const l = window.__live, i = l.$('.ink').getBoundingClientRect(), e = l.el.querySelectorAll('.nav button')[t].lastElementChild, r = document.createRange(); r.selectNodeContents(e); const w = r.getBoundingClientRect(); const cy = i.y + i.height / 2, dy = (w.y + w.height * 0.72 - cy) / (i.height / 2); const chord = i.width * Math.sqrt(Math.max(0, 1 - dy * dy)); return `${e.textContent} word ${w.width.toFixed(1)} chord at baseline ${chord.toFixed(1)}`; }, t));
  await p.evaluate(() => scrollTo(0, 0)); const n = await p.evaluate(() => { const r = window.__live.$('.nav').getBoundingClientRect(); return { x: r.x - 6, y: r.y - 6, width: r.width + 12, height: r.height + 12 }; }); navs.push(await p.screenshot({ clip: n })); } await p.evaluate(() => window.__live.toTab(0)); await p.waitForTimeout(600); }
await sheet('nav', navs, 480, 4);
await p.close();
// system reduced motion
const c = await open({ reducedMotion: 'reduce' });
await c.click('[data-st="order"]'); await c.waitForTimeout(1200);
console.log('OS reduce, running:', await c.evaluate(() => window.__live.$('.oc').getAnimations({ subtree: true }).filter((a) => a.playState === 'running').map((a) => a.animationName).join()));
await c.close();
// pull in several states, real drag
const d = await open({ deviceScaleFactor: 1.5 }); const ps = [];
for (const [set, st] of [[null, 'user'], [null, 'offline'], ['big', 'order'], ['small', 'dues'], ['night', 'all']]) { if (set) await d.click(set === 'night' ? '[data-set="theme"][data-v="night"]' : `[data-set="${set}"][data-v="1"]`); const e = await d.$(`[data-st="${st}"]`); if (e) await e.click(); await d.waitForTimeout(1200); await d.evaluate(() => window.__live.refresh()); await d.waitForTimeout(800); ps.push(await d.locator('#phone').screenshot()); await d.waitForTimeout(2500); }
await sheet('pull', ps, 300, 5);
await d.close(); await b.close();
