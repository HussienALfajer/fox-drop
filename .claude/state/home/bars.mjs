// The bar in its colours and movements, by day, by night, small and with large text; the pull; the error's ground.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1640, height: 2400 } });
p.on('pageerror', (e) => console.log('ERR', e.message));
await p.goto(`file:///${O}index.html`);
await p.evaluate(() => document.fonts.ready);
console.log(await p.evaluate(() => {
  document.body.innerHTML = '<div id="g" style="display:grid;grid-template-columns:repeat(4,400px);gap:8px;background:#999;padding:8px"></div>';
  const bad = [];
  const add = (set, state, h, f) => {
    const w = document.createElement('div');
    w.style.cssText = `height:${h}px;position:relative;overflow:hidden`;
    w.innerHTML = '<div class="fit"></div>';
    document.getElementById('g').append(w);
    const s = new window.Screen0(w.firstChild, { ...set, state, still: true });
    f?.(s, w);
    s.fit(390);
    return s;
  };
  const low = (s, w) => { s.$('.scroll').scrollTop = 300; s.mask(); w.firstChild.style.position = 'absolute'; setTimeout(() => { w.firstChild.style.cssText += ';position:absolute;bottom:0'; }); };
  for (const set of [{}, { theme: 'night' }, { small: true, big: true }, { small: true }]) for (const bar of ['blue', 'light', 'dark', 'peach']) add({ ...set, look: { bar, go: 'ink' } }, 'user', 130, (s, w) => {
    s.toTab({ blue: 0, light: 1, dark: 2, peach: 3 }[bar], false);
    low(s, w);
    for (const e of s.el.querySelectorAll('.nav button')) {
      const w = s.rect(e.lastElementChild), k = s.rect(s.$('.ink')), r = k.h / 2;
      const y = Math.abs(w.y + w.h * 0.72 - k.y - r), wide = k.w - 2 * r + 2 * Math.sqrt(r * r - y * y);
      if (w.w > wide - 3) bad.push(`edge ${JSON.stringify(set)} ${e.textContent} ${w.w.toFixed(1)} in ${wide.toFixed(1)}`);
 const t = e.lastElementChild; if (s.rect(t).w > s.rect(s.$('.ink')).w - 8 || t.scrollWidth > t.clientWidth + 1) bad.push(`${JSON.stringify(set)} ${t.textContent} ${Math.round(s.rect(t).w)} in ${Math.round(s.rect(s.$('.ink')).w)}`); }
  });
  for (const go of ['ink', 'hop', 'pop']) for (const q of [0.2, 0.4, 0.6, 0.85]) add({ look: { bar: 'blue', go } }, 'user', 130, (s, w) => { s.toTab(2); s.m.tick(0); for (let t = 0; t < 440 * q; t += 4) s.m.tick(4); low(s, w); });
  for (const [set, x] of [[{}, 0], [{}, 40], [{}, 64], [{ theme: 'night' }, 64]]) add(set, 'user', 330, (s) => { s.pull = x; s.fill(x); s.place(); });
  for (const set of [{}, { theme: 'night' }, { small: true, big: true }]) add(set, 'voteBad', 700);
  add({ theme: 'night' }, 'order', 700);
  return bad.join('\n');
}));
await p.waitForTimeout(400);
await p.locator('#g').screenshot({ path: `${O}bars.png` });
await b.close();
