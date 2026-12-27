// Every stage of the order in every direction, and every card when closed, busy or without a photo: cut text and pictures.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
await Promise.all([['n', {}], ['sb', { small: true, big: true }]].map(async ([n, set]) => {
  const p = await b.newPage({ viewport: { width: 1700, height: 2000 } });
  p.on('pageerror', (e) => console.log('ERR', e.message));
  await p.goto(`file:///${O}index.html`);
  await p.evaluate(() => document.fonts.ready);
  console.log(n, await p.evaluate((set) => {
    document.body.innerHTML = '<div id="g" style="display:grid;grid-template-columns:repeat(5,330px);gap:6px;background:#999;padding:6px"></div>';
    const bad = [];
    const add = (state, look, st, y, x) => {
      const h = Object.assign(document.createElement('div'), { className: 'fit' });
      const w = document.createElement('div');
      w.style.cssText = 'height:360px;overflow:hidden';
      w.append(h);
      document.getElementById('g').append(w);
      const s = new window.Screen0(h, { ...set, look, state: 'home', still: true });
      if (st !== null) s.status = st;
      s.jump(state);
      const f = s.$('.scroll');
      if (y) f.scrollTop = 0, f.scrollTop = s.rect(s.$('.cd')).y - (set.small ? 100 : 140);
      if (x) s.$('.cd').parentElement.scrollLeft = -x;
      s.mask();
      for (const e of s.el.querySelectorAll('.oc, .oc span, .oc small, .cd span:not(.pic):not(.cv):not(.no), .cd b')) if (e.scrollWidth > e.clientWidth + 1 && e.clientWidth && getComputedStyle(e).display !== 'inline' && !e.closest('.sw') ) bad.push(`${state} ${look.trip}/${look.card} ${st} .${e.className} ${e.textContent.slice(0, 30)} ${e.scrollWidth}>${e.clientWidth}`);
      const i = s.$('.oc .fx'), o = s.$('.o-scene .band');
      if (i && o && s.rect(i).y < s.rect(o).y) bad.push(`fox above band ${st}`);
      s.fit(330);
    };
    for (const trip of ['scene', 'road', 'talk']) for (let st = 0; st < 5; st++) add('order', { card: 'ticket', trip }, st);
    for (const card of ['ticket', 'whole', 'poster']) for (const [state, x] of [['shut', 0], ['user', 0], ['user', 520], ['user', 1040], ['home', 2000]]) add(state, { card, trip: 'scene' }, null, 1, x);
    return [...new Set(bad)].join('\n');
  }, set));
  await p.waitForTimeout(300);
  await p.locator('#g').screenshot({ path: `${O}stages-${n}.png` });
}));
await b.close();
