/* global document, window */
// The home screen at its own size, at three places of its scroll, by day and by night, and the tabs of a guest.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const HERE = 'D:/fox-drop/.claude/state/home/';
const b = await chromium.launch();
await Promise.all(['day', 'night'].map(async (theme) => {
  const p = await b.newPage({ viewport: { width: 2010, height: 860 } });
  p.on('pageerror', (e) => console.log('ERR', e.message));
  await p.goto(`file:///${HERE}out/index.html`);
  await p.evaluate(() => document.fonts.ready);
  await p.evaluate((theme) => {
    document.body.innerHTML = '<div id="g" style="display:flex;gap:10px;background:#999;padding:8px"></div>';
    for (const [state, y, tab] of [['order', 0], ['both', 560], ['user', 330], ['cat', null], ['catNone', null]]) {
      const h = document.createElement('div');
      h.className = 'fit';
      document.getElementById('g').append(h);
      const s = new window.Screen0(h, { theme, state, still: true });
      if (tab) s.toTab(tab, false);
      if (y !== null) s.$('.scroll').scrollTop = y;
      s.mask();
    }
  }, theme);
  await p.waitForTimeout(300);
  await p.screenshot({ path: `${HERE}out/full-${theme}.png` });
  await p.close();
}));
await b.close();
