/* global window, document */
// Pressing as an impatient person does, and the guest's whole way from outside the zone to the restaurants.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const HERE = 'D:/fox-drop/.claude/state/home/';
const b = await chromium.launch();
let bad = 0;
const ok = (n, v, x = '') => (v || bad++, console.log(v ? 'ok  ' : 'FAIL', n, x));
const open = async (file = 'index', vp = { width: 1300, height: 950 }) => {
  const p = await b.newPage({ viewport: vp });
  p.on('pageerror', (e) => ok('page error', false, e.message));
  await p.goto(`file:///${HERE}out/${file}.html`);
  await p.waitForSelector('#phone .ph');
  return p;
};
const st = (p) => p.evaluate(() => { const l = window.__live; return { layers: l.layers.length, ghosts: l.el.querySelectorAll('.gh,.sh,.gone').length, hidden: [...l.el.querySelectorAll('button[data-a]')].filter((x) => x.style.visibility === 'hidden' && !x.classList.contains('loc')).length, view: l.s.view, user: l.s.user, label: l.s.label, cart: l.s.cart, tab: l.tab, sign: !!l.signEl }; });
const run = (p, f, a) => p.evaluate(f, a);
const rest = (p) => p.waitForFunction(() => !window.__live.m.on, null, { timeout: 8000 }).catch(() => ok('comes to rest', false));
const press = (p, q) => p.evaluate((q) => window.__live.press(window.__live.$(q)), q);
await Promise.all([
  (async () => {
    const p = await open();
    const g = () => p.evaluate(() => { const l = window.__live, y = (q) => { const e = l.$(q); return e ? l.rect(e) : null; }; return { cat: l.s.cat, q: l.s.q.join(), y: Math.round(l.$('.scroll').scrollTop), cats: Math.round(y('.cats').y), find: Math.round(y('.find').y + y('.find').h), rows: l.el.querySelectorAll('.part > div:last-child .row').length, old: l.el.querySelectorAll('.old').length, P: +l.P.toFixed(2), ring: Math.round(y('.ring').x - y('.cat[aria-pressed=true] > span').x) }; });
    await p.click('[data-st="user"]'); await rest(p);
    const ad = () => run(p, () => { const r = [...window.__live.el.querySelectorAll('.bns')].at(-1); return Math.round(Math.abs(r.scrollLeft) / (r.firstChild.offsetWidth + 12) * 100) / 100; });
    const seen = [await ad()]; for (let i = 0; i < 4; i++) { await run(p, () => window.__live.turn([...window.__live.el.querySelectorAll('.bns')].at(-1))); await rest(p); await p.waitForTimeout(80); seen.push(await ad()); }
    ok('banners go round', seen.join() === '0,1,2,0,1', seen.join());
    await p.waitForTimeout(5600); ok('and by themselves', await ad() === 2, String(await ad()));
    await run(p, () => window.__live.hold(true)); const h0 = await ad(); await p.waitForTimeout(5000); ok('a finger holds them', await ad() === h0); await run(p, () => window.__live.hold(false));
    await press(p, '.cat[data-n="0"]'); await rest(p);
    let s = await g(); ok('category holds the row under the search', s.cat === 0 && Math.abs(s.cats - s.find) < 3 && s.rows === 2 && !s.old && s.ring === -4, JSON.stringify(s));
    await press(p, '.cat[data-n="2"]'); await rest(p); const s2 = await g(); ok('another one changes the list only', s2.cat === 2 && s2.y === s.y && s2.rows === 2, JSON.stringify(s2));
    ok('the food is back in its place', await run(p, () => !window.__live.el.querySelector('.cat svg[style*="rotate: "], .cat [class^="p-"][style*="translate: 0"]')));
    await press(p, '.chip[data-k="free"]'); await rest(p); s = await g(); ok('a filter without results says so', s.rows === 0 && await p.locator('#phone .none').isVisible(), JSON.stringify(s));
    await p.click('#phone .none [data-a="unsift"]'); await rest(p); s = await g(); ok('and is taken away in one press', s.rows === 2 && s.y === s2.y, JSON.stringify(s));
    await run(p, () => window.__live.hw()); await rest(p); s = await g(); ok('the phone back button returns to all', s.cat === null && s.rows === 9 && s.y === s2.y, JSON.stringify(s));
    await press(p, '.cat[data-n="7"]'); await rest(p); await press(p, '.chip[data-k="open"]'); await rest(p);
    const back = () => p.evaluate(() => { const l = window.__live, a = l.rect(l.$('.cat[data-n=""] > span')); return a.x > 0 && a.x + a.w <= l.w; });
    ok('the ring goes back under it', await run(p, () => !window.__live.$('.ring').classList.contains('top')));
    ok('all stays in sight with the last category chosen', await back());
    await p.click('#phone .cat[data-n=""]'); await rest(p); s = await g(); ok('leaving a category clears its filters', s.cat === null && s.q === '' && s.rows === 9 && s.ring === -4, JSON.stringify(s));
    await press(p, '.cat[data-n="5"]'); await rest(p); await press(p, '.nav button[data-n="0"]'); await p.waitForTimeout(700); await rest(p); s = await g(); ok('the home tab clears it too', s.cat === null && s.y === 0, JSON.stringify(s));
    await press(p, '.chip[data-k="open"]'); await rest(p); ok('open now has no paused restaurant', await run(p, () => !window.__live.$('.list').textContent.includes('متوقف')));
    await p.click('[data-st="catOrder"]'); await rest(p);
    const gap = () => run(p, () => Math.round(window.__live.rect(window.__live.$('.part h3')).y - window.__live.rect(window.__live.$('.cats')).y)); const g0 = await gap();
    await run(p, () => window.__live.set({ warns: ['net'] })); await rest(p); const g1 = await gap(); await run(p, () => window.__live.set({ warns: [] })); await rest(p);
    ok('a message arriving moves row and list together', g0 === g1 && g0 === await gap(), `${g0} ${g1}`);
    await p.click('[data-st="user"]'); await rest(p);
    for (let i = 0; i < 12; i++) { await run(p, (i) => window.__live.choose([0, 3, 2, null, 5, 1][i % 6]), i); await p.waitForTimeout(35); if (i % 4 === 1) await press(p, '.chip[data-k="open"]'); }
    await run(p, () => window.__live.choose(2)); await rest(p); s = await g(); ok('fast categories and filters settle', !s.old && s.ring === -4 && (s.cat === 2), JSON.stringify(s));
    const o = await p.evaluate(() => [...window.__live.el.querySelectorAll('.part > div, .list > div')].every((e) => !e.style.opacity || e.style.opacity === '1')); ok('nothing is left faint', o);
    await p.click('[data-st="both"]'); await rest(p); s = await g(); ok('card in sight, no thin bar', s.P === 0);
    await run(p, () => (window.__live.$('.scroll').scrollTop = 460)); await p.waitForTimeout(60); await rest(p); s = await g(); ok('card gone, thin bar beside the cart', s.P === 1);
    await run(p, () => window.__live.toTab(1)); await rest(p); await run(p, () => window.__live.toTab(0)); await rest(p);
    await run(p, () => (window.__live.$('.scroll').scrollTop = 0)); await p.waitForTimeout(60); await rest(p); s = await g(); ok('back up, the card again', s.P === 0);
    for (let i = 0; i < 5; i++) await run(p, () => window.__live.nextStatus()); await rest(p);
    ok('status runs through on the card', await run(p, () => window.__live.$('.oc .stt').children.length === 1 && window.__live.$('.stg').children[1].firstChild.at === 1 && window.__live.$('.stg').children[2].firstChild.at === 0));
    await p.click('[data-st="user"]'); await rest(p);
    await run(p, () => { const l = window.__live, b = l.$('.ac .ag1'); for (let i = 0; i < 5; i++) l.again(b); }); await rest(p);
    ok('order again answers at the button', (await st(p)).cart.v === 215 && await run(p, () => window.__live.$('.ac .ag1').textContent.includes('في السلة')));
    await run(p, () => window.__live.press(window.__live.el.querySelectorAll('.ac .ag1')[1])); await rest(p);
    ok('a full cart is asked about', (await st(p)).layers === 1 && (await st(p)).cart.v === 215);
    await p.screenshot({ path: `${HERE}out/ask-cart.png` });
    await p.click('#phone [data-a="fresh"]'); await rest(p); const z = await st(p); ok('then the new cart', z.cart.v === 85 && await p.locator('#phone .miss p').isVisible() && !z.layers && !z.hidden, JSON.stringify(z));
    await p.locator('#phone .miss').scrollIntoViewIfNeeded(); await p.locator('#phone').screenshot({ path: `${HERE}out/miss.png` });
    await press(p, '.sx [data-a="all"]'); await rest(p); ok('see all opens its list', (await p.locator('#phone .pg .row').count()) === 5); await run(p, () => window.__live.hw()); await rest(p);
    await press(p, '.bell'); await rest(p); ok('bell opens for a customer', (await st(p)).layers === 1);
    await p.click('[data-st="home"]'); await rest(p); await press(p, '.bell'); await rest(p); ok('bell asks a guest to sign in', (await st(p)).sign);
    for (const [q, t] of [['bellNone', 'لا إشعارات بعد'], ['ordersNone', 'لم تطلب شيئاً بعد']]) { await p.click(`[data-st="${q}"]`); await rest(p); ok(`${q} has its fox`, await p.locator('#phone .none img').isVisible() && (await p.locator('#phone .none').innerText()).includes(t)); await p.click('#phone .none .b1'); await rest(p); const e = await st(p); ok('and its way out', !e.tab && !e.layers); }
    await p.click('[data-st="order"]'); await rest(p);
    for (let i = 0; i < 7; i++) { await run(p, () => window.__live.nextStatus()); await p.waitForTimeout(50); } await rest(p);
    ok('fast states settle on one fox', await run(p, () => { const l = window.__live, f = l.$('.oc .fx'); return f.children.length === 1 && !f.firstChild.getAttribute('style') && l.$('.oc .stt').children.length === 1; }));
    for (let i = 0; i < 5; i++) { await run(p, () => window.__live.nextStatus()); await rest(p); const [n, on] = await run(p, () => [window.__live.$('.doer').className, document.querySelector('#phone .doer').getAnimations({ subtree: true }).filter((a) => a.playState === 'running').length]); ok(`${n} goes on`, on >= 2, String(on)); }
    await p.click('[data-set="calm"][data-v="1"]'); ok('less motion: he stands still', await run(p, () => document.querySelector('#phone .doer').getAnimations({ subtree: true }).length === 0)); await p.click('[data-set="calm"][data-v=""]');
    for (const go of ['hop', 'pop', 'ink']) { await p.click(`#side [data-key="go"][data-v="${go}"]`); await rest(p); for (let i = 0; i < 11; i++) { await run(p, (i) => window.__live.toTab([1, 3, 0, 2][i % 4]), i); await p.waitForTimeout(45); } await run(p, () => window.__live.toTab(2)); await rest(p); const z = await run(p, () => { const l = window.__live, a = l.rect(l.$('.ink')), b = l.rect(l.el.querySelectorAll('.nav button')[2]); return [Math.round(a.w), Math.abs(a.x + a.w / 2 - b.x - b.w / 2) < 1, [...l.el.querySelectorAll('.nav button')].map((x) => +x.style.getPropertyValue('--on')).join('')]; }); ok(`${go}: fast tabs land`, z[0] === 66 && z[1] && z[2] === '0010', z.join()); await run(p, () => window.__live.toTab(0)); await rest(p); }
    await run(p, () => window.__live.refresh()); await p.waitForTimeout(900); const pl = await run(p, () => { const l = window.__live, w = l.rect(l.$('.wait')), c = l.rect(l.$('.loc')); return [Math.round(w.y + w.h), Math.round(c.y), Math.round(w.y)]; }); await p.locator('#phone').screenshot({ path: `${HERE}out/pull.png` }); ok('the mark stands clear above the scene', pl[0] <= pl[1] && pl[2] >= 42, pl.join()); await rest(p); ok('and the scene goes back', await run(p, () => window.__live.pull === 0 && getComputedStyle(window.__live.$('.wait')).opacity === '0'));
    await p.click('[data-st="offline"]'); await rest(p); await press(p, '.strip [data-a="online"]'); await rest(p); ok('the message leaves when it ends', await run(p, () => window.__live.T === 0 && !window.__live.$('.strip').children.length));
    await p.close();
  })(),
  (async () => {
    const p = await open();
    await press(p, '.cd .open'); await p.waitForFunction(() => { const c = window.__live.$('.pg').getBoundingClientRect(); const a = window.__live.layers[0].from.getBoundingClientRect(); return c.top < a.top - 60; });
    const [mid, mid2] = await run(p, () => { const l = window.__live, y = () => l.$('.pg').getBoundingClientRect().top; const a = y(); l.back(); return [a, y()]; });
    ok('back mid-opening does not jump', Math.abs(mid - mid2) < 1, `${mid.toFixed(0)}>${mid2.toFixed(0)}`);
    await rest(p);
    let s = await st(p); ok('closed clean', !s.layers && !s.ghosts && !s.hidden, JSON.stringify(s));
    for (let i = 0; i < 8; i++) { await press(p, '.cd .open'); await p.waitForTimeout(40); await run(p, () => window.__live.back()); await p.waitForTimeout(30); }
    await rest(p); s = await st(p); ok('8 fast open/close', !s.layers && !s.hidden, JSON.stringify(s));
    for (let i = 0; i < 9; i++) await run(p, (i) => window.__live.toTab(i % 4), i), await p.waitForTimeout(35);
    await run(p, () => window.__live.toTab(0)); await rest(p);
    const ink = await run(p, () => [window.__live.$('.ink').offsetWidth, document.querySelectorAll('#phone .tab').length]);
    ok('fast tabs settle', ink[0] === 66 && ink[1] === 0, ink.join());
    await run(p, () => window.__live.go('user'));
    await p.waitForTimeout(600);
    const hp = () => run(p, () => window.__live.$('.ht').getAttribute('aria-pressed'));
    ok('the heart answers at once', await run(p, () => { const l = window.__live, h = l.$('.ht'); l.heart(h); return h.getAttribute('aria-pressed') === 'false' && !l.el.querySelector('.ht .ld'); })); await rest(p);
    await run(p, () => { const l = window.__live, h = l.$('.ht'); for (let i = 0; i < 6; i++) l.heart(h); }); await rest(p); ok('6 taps on the heart end where they should', await hp() === 'false');
    await run(p, () => { const l = window.__live; l.ok = false; l.heart(l.$('.ht')); }); await rest(p); ok('a refused heart goes back and says so', await hp() === 'false');
    await run(p, () => { window.__live.ok = true; });
    await press(p, '.cd .open'); await rest(p);
    await run(p, () => { const l = window.__live; for (let i = 0; i < 5; i++) l.press(l.$('.add')); });
    await rest(p); s = await st(p); ok('5 fast adds', s.cart.n === 5 && s.cart.v === 425, JSON.stringify(s.cart));
    await p.close();
  })(),
  (async () => {
    const p = await open();
    await p.click('[data-st="outside"]'); await rest(p);
    await p.click('#phone .b1[data-a="vote"]'); await rest(p);
    ok('vote answered at the button', await p.locator('#phone .thx').isVisible());
    await p.click('#phone [data-a="sign"]'); await rest(p);
    await p.locator('#phone').screenshot({ path: `${HERE}out/way-1.png` });
    await p.click('#phone [data-a="code"]'); await p.waitForFunction(() => window.__live.s.user); await p.waitForTimeout(300);
    await p.locator('#phone').screenshot({ path: `${HERE}out/way-2.png` });
    await rest(p);
    let s = await st(p); ok('back at the same place, signed in', s.user && s.view === 'outside' && !s.sign && s.layers === 1, JSON.stringify(s));
    await p.locator('#phone').screenshot({ path: `${HERE}out/way-3.png` });
    ok('the addresses open by themselves', (await st(p)).layers === 1);
    await p.locator('#phone').screenshot({ path: `${HERE}out/way-4.png` });
    await p.click('#phone [data-l^="البيت"]'); await rest(p);
    s = await st(p); ok('home at the saved address', s.view === 'home' && !s.layers && s.label.startsWith('البيت'), JSON.stringify(s));
    await p.locator('#phone').screenshot({ path: `${HERE}out/way-5.png` });
    await p.click('[data-st="outside"]'); await p.click('[data-set="ok"][data-v=""]'); await rest(p);
    await p.click('#phone [data-a="vote"]'); await rest(p);
    ok('a failed vote says so', await p.locator('#phone .note[role=alert]').isVisible());
    for (const [q, a] of [['dues', 'office'], ['terms', 'terms']]) { await p.click(`[data-st="${q}"]`); await rest(p); await p.click(`#phone .strip [data-a="${a}"]`); await rest(p); ok(`${a} opens`, (await st(p)).layers === 1); await p.click('#phone .pan [data-a="back"]'); await rest(p); ok(`${a} closes`, (await st(p)).layers === 0); }
    await p.click('[data-st="first"]'); await rest(p);
    await p.click('#phone [data-a="here"]'); await rest(p);
    ok('location leads home', (await st(p)).view === 'home');
    await p.close();
  })(),
  (async () => {
    const p = await open('page', { width: 390, height: 844 });
    ok('page fits a real phone', await run(p, () => document.documentElement.scrollWidth <= innerWidth), String(await run(p, () => document.documentElement.scrollWidth)));
    await p.screenshot({ path: `${HERE}out/on-phone.png` });
    await p.close();
    const q = await open();
    await q.screenshot({ path: `${HERE}out/desk.png` });
    await q.close();
  })(),
]);
const f = await open();
const ms = await f.evaluate(async () => { const l = window.__live, d = []; let t = performance.now(), go = true; const loop = (n) => { d.push(n - t); t = n; go && requestAnimationFrame(loop); }; requestAnimationFrame(loop); l.press(l.$('.cd .open')); await new Promise((r) => setTimeout(r, 700)); go = false; d.shift(); d.sort((a, b) => a - b); return [d.length, d[d.length >> 1].toFixed(1), d.at(-1).toFixed(1)]; }).catch((e) => e.message);
console.log('frames, median ms, worst ms:', ms);
console.log(bad ? `${bad} failed` : 'all passed');
await b.close();
