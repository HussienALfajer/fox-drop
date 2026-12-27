// The directions of the two cards, side by side, and the five stages of the order.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const HERE = 'D:/fox-drop/.claude/state/home/';
const b = await chromium.launch();
await Promise.all([['day', 'day', {}], ['night', 'night', {}], ['sb', 'day', { small: true, big: true }]].map(async ([n, theme, set]) => {
  const p = await b.newPage({ viewport: { width: 1830, height: 1760 } });
  p.on('pageerror', (e) => console.log(n, 'ERR', e.message));
  await p.goto(`file:///${HERE}out/index.html`);
  await p.evaluate(() => document.fonts.ready);
  await p.evaluate(({ theme, set }) => {
    document.body.innerHTML = '<div id="g" style="display:flex;flex-wrap:wrap;gap:8px;background:#999;padding:8px"></div>';
    const add = (state, look, y, st) => {
      const h = document.createElement('div');
      document.getElementById('g').append(Object.assign(h, { className: 'fit' }));
      const s = new window.Screen0(h, { theme, ...set, look, state: 'home', still: true });
      if (st !== undefined) s.status = st;
      s.jump(state);
      s.m.items.clear();
      s.$('.scroll').scrollTop = y;
      s.mask();
      s.fit(355);
    };
    for (const c of ['ticket', 'whole', 'poster']) add('user', { card: c, trip: 'scene' }, 470);
    add('ordersNone', { card: 'ticket', trip: 'scene' }, 0);
    add('bellNone', { card: 'ticket', trip: 'scene' }, 0);
    ['scene', 'road', 'talk', 'scene', 'road'].forEach((t, i) => add('order', { card: 'ticket', trip: t }, 0, [1, 3, 4, 2, 0][i]));
  }, { theme, set });
  await p.waitForTimeout(400);
  await p.locator('#g').screenshot({ path: `${HERE}out/ways-${n}.png` });
  await p.close();
}));
await b.close();
