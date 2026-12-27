import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1300, height: 950 } });
p.on('pageerror', (e) => console.log('ERR', e.message));
await p.goto(`file:///${O}index.html`);
await p.waitForSelector('#phone .ph');
console.log((await p.evaluate(() => document.body.innerText)).slice(0, 9000));
await p.screenshot({ path: `${O}critic5-page.png`, fullPage: true });
// contrast of nav words by colour, and theme
console.log(await p.evaluate(async () => {
  const out = [], L = (c) => { const v = c.match(/[\d.]+/g).slice(0, 3).map((x) => (x /= 255) <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4); return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]; };
  for (const theme of ['day', 'night']) for (const bar of ['blue', 'light', 'dark', 'peach']) { const w = document.createElement('div'); w.innerHTML = '<div></div>'; document.body.append(w); const s = new window.Screen0(w.firstChild, { theme: theme === 'night' ? 'night' : undefined, look: { bar, go: 'ink' }, state: 'user', still: true }); s.fit(390); await new Promise((r) => setTimeout(r, 60)); const n = s.$('.nav'); const bs = [...n.querySelectorAll('button')]; out.push([theme, bar, 'ink', getComputedStyle(s.$('.ink')).backgroundColor, ...bs.slice(0, 2).map((x) => getComputedStyle(x.lastElementChild).color + ' ' + getComputedStyle(x.lastElementChild).fontSize + ' h' + x.offsetHeight + ' w' + x.offsetWidth), 'navbg', getComputedStyle(n).backgroundColor, [...n.children].map((x) => x.className + getComputedStyle(x).backgroundColor).join(';')].join(' | ')); w.remove(); }
  return out.join('\n');
}));
await b.close();
