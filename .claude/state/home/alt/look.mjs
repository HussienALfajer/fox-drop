// The three directions at rest: day, night, the small phone, an order, all closed; each at the top and further down.
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
const SETS = { day: { state: 'user' }, night: { state: 'user', theme: 'night' }, small: { state: 'user', small: true }, order: { state: 'order' }, big: { state: 'user', small: true, big: true }, shut: { state: 'shut' } };
await Promise.all(Object.entries(SETS).map(async ([n, set]) => {
  const p = await b.newPage({ viewport: { width: 1270, height: 1500 } });
  p.on('pageerror', (e) => console.log('ERR', n, e.message));
  await p.goto(`file:///${O}alt.html`);
  await p.waitForFunction(() => window.__alt);
  const bad = await p.evaluate(async (set) => {
    document.body.innerHTML = '<div id="g" style="display:grid;grid-template-columns:repeat(3,400px);gap:10px 16px;background:#999;padding:10px"></div>';
    const bad = [];
    for (const y of [0, 1]) for (const dir of ['street', 'feed', 'say']) {
      const w = document.createElement('div');
      w.className = 'fit';
      document.getElementById('g').append(w);
      const x = new window.Alt0(w, { ...set, look: { bar: 'light', go: 'hop', dir }, still: true });
      x.fit(set.small ? 360 : 390);
      if (y) x.$('.scroll').scrollTop = dir === 'feed' ? x.h * 5 : 620;
      x.mask();
      for (const e of x.el.querySelectorAll('.body button')) { const r = x.rect(e); if (r.w && (r.h < 47 || r.w < 47)) bad.push(`${dir} small target ${e.dataset.a} ${Math.round(r.w)}x${Math.round(r.h)}`); }
      for (const e of x.el.querySelectorAll('.body b, .body h2, .body h3, .body .fc, .body .tag2')) if (e.scrollWidth > e.clientWidth + 1 && e.clientWidth) bad.push(`${dir} cut «${e.textContent.slice(0, 30)}»`);
    }
    await new Promise((r) => setTimeout(r, 300));
    return [...new Set(bad)];
  }, set);
  if (bad.length) console.log(n, bad.join('\n   '));
  await p.locator('#g').screenshot({ path: `${O}alt-${n}.png` });
}));
await b.close();
