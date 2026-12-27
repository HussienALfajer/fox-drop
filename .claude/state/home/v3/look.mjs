/* global document, window */
// Every state on sheets, with checks: cut text, small targets, sideways overflow, what falls under the tabs.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const HERE = 'D:/fox-drop/.claude/state/home/';
const ALL = ['first', 'locating', 'denied', 'service', 'failed', 'server', 'outside', 'voteBad', 'voted', 'outsideUser', 'outsideNew', 'norest', 'reload', 'home', 'user', 'loading', 'cat', 'catOrder', 'catNone', 'fresh', 'bellNone', 'ordersNone', 'cart', 'order', 'both', 'many', 'shut', 'stop', 'dues', 'hours', 'terms', 'offline', 'warns'];
const b = await chromium.launch();
const only = process.argv[2];
await Promise.all([['day', {}], ['night', { theme: 'night' }], ['small', { small: true }], ['big', { big: true }], ['small-big', { small: true, big: true }]].filter(([n]) => !only || n === only).map(async ([name, set]) => {
  const p = await b.newPage({ viewport: { width: 1820, height: 1000 } });
  p.on('pageerror', (e) => console.log(name, 'ERR', e.message));
  await p.goto(`file:///${HERE}out/index.html`);
  await p.evaluate(() => document.fonts.ready);
  const out = await p.evaluate(async ({ set, ALL }) => {
    document.body.innerHTML = '<div id="g" style="display:grid;grid-template-columns:repeat(7,250px);gap:8px;padding:6px;background:#999"></div>';
    const out = [];
    for (const state of ALL) {
      const h = document.createElement('div');
      h.className = 'fit';
      document.getElementById('g').append(h);
      const s = new window.Screen0(h, { ...set, state, still: true });
      const nav = s.h - s.navH;
      out.push(`${state}: sky ${Math.round(s.H)} fox ${Math.round(s.$('.fig').offsetWidth)}`);
      const lc = s.$('.lc');
      if (lc && s.H + lc.offsetHeight > nav + 1) out.push(`  !! card under tabs by ${Math.round(s.H + lc.offsetHeight - nav)}`);
      for (const e of s.el.querySelectorAll('button')) if (e.checkVisibility({ visibilityProperty: true }) && (e.offsetHeight < 48 || e.offsetWidth < 48)) out.push(`  small ${e.className} ${e.textContent.slice(0, 20)} ${e.offsetWidth}x${e.offsetHeight}`);
      for (const e of s.el.querySelectorAll('button:not(.bn):not(.b1 *), .strip > div, .ell, h2, h3, .mt, .bd, .bn span, .bn b')) if (e.scrollWidth > e.clientWidth + 1 && e.clientWidth && getComputedStyle(e).display !== 'inline') out.push(`  cut ${e.className} «${e.textContent.slice(0, 40)}» ${e.scrollWidth}>${e.clientWidth}`);
      const f = s.rect(s.$('.fig'));
      const l = s.rect(s.$('.loc'));
      if (s.s.label && f.x + f.w * 0.9 > l.x && f.y + f.h * 0.06 < l.y + l.h && f.x < l.x + l.w) out.push(`  fox meets place: fox ${Math.round(f.x + f.w)},${Math.round(f.y)} place ${Math.round(l.x)},${Math.round(l.y + l.h)}`);
      const n = s.$('.cd .tx0 b'), bars = s.$('.bars');
      if (n && ['home', 'cart', 'both', 'dues'].includes(state)) out.push(`  first name ends at ${Math.round(s.rect(n).y + s.rect(n).h)}, seen to ${Math.round(bars.children.length ? (s.s.cart ? s.rect(s.$('.ct')).y : nav) : nav)}`);
      s.fit(250);
    }
    return [...new Set(out)];
  }, { set, ALL });
  console.log(`== ${name}\n${out.join('\n')}`);
  await p.waitForTimeout(400);
  const g = await p.locator('#g').boundingBox();
  await p.setViewportSize({ width: 1820, height: Math.ceil(g.height) });
  for (const [i, y, h] of [[1, 0, g.height / 2], [2, g.height / 2, g.height / 2]]) await p.screenshot({ path: `${HERE}out/${name}-${i}.png`, clip: { x: 0, y, width: 1820, height: h } });
  await p.close();
}));
await b.close();
