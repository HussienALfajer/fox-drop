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
    ok('fast tabs settle', ink[0] === 56 && ink[1] === 0, ink.join());
    await run(p, () => window.__live.go('user'));
    await p.waitForTimeout(600);
    await run(p, () => { const l = window.__live, h = l.$('.ht'); for (let i = 0; i < 6; i++) l.heart(h); }); await rest(p);
    ok('6 taps on the heart are one ask', await run(p, () => window.__live.$('.ht').getAttribute('aria-pressed')) === 'false');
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
    for (const [q, a] of [['dues', 'office'], ['terms', 'terms']]) { await p.click(`[data-st="${q}"]`); await rest(p); await p.click(`#phone [data-a="${a}"]`); await rest(p); ok(`${a} opens`, (await st(p)).layers === 1); await p.click('#phone .pan [data-a="back"]'); await rest(p); ok(`${a} closes`, (await st(p)).layers === 0); }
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
