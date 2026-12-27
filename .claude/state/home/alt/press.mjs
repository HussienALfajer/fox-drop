// Everything that can be pressed in the three directions, fast and slow, and the middle of each main movement.
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
let bad = 0;
const ok = (n, v, more = '') => (v || bad++, console.log(v ? 'ok  ' : 'FAIL', n, v ? '' : more));
const p = await b.newPage({ viewport: { width: 1240, height: 1100 } });
p.on('pageerror', (e) => ok(`error ${e.message}`, false));
await p.goto(`file:///${O}alt.html`);
await p.waitForFunction(() => window.__alt);
const S = '#p-street ', F = '#p-feed ', Y = '#p-say ';
const rest = () => p.waitForFunction(() => window.__alt.every((x) => !x.m.items.size && !x.m.timers.length), null, { timeout: 9000 });
const run = (f, a) => p.evaluate(f, a);
ok('no sideways page', await run(() => document.documentElement.scrollWidth <= innerWidth));
/* The street */
await p.click(`${S}.sn[data-n="2"]`); await p.waitForTimeout(130); await p.locator('#p-street').screenshot({ path: `${O}alt-m1.png` }); await rest();
ok('the street changes', (await p.locator(`${S}.street.ride .shp`).count()) === 2 && (await p.textContent(`${S}.street.ride .plate b`)) === 'مشاوي');
ok('one street is left', (await p.locator(`${S}.was`).count()) === 0);
for (const n of [0, 3, 5, '', 1, 4]) { await run((n) => window.__alt[0].press(document.querySelector(`#p-street .sn[data-n="${n}"]`)), n); await p.waitForTimeout(50); } await rest();
ok('fast streets settle', (await p.locator(`${S}.was`).count()) === 0 && (await p.textContent(`${S}.street.ride .plate b`)) === 'فلافل' && !(await run(() => document.querySelector('#p-street .street.ride .shops').style.transform)));
await p.click(`${S}.sn[data-n=""]`); await rest();
await run(() => (document.querySelector('#p-street .street.ride .shops').scrollLeft = -260)); await p.waitForTimeout(60);
ok('he rides with the street', await run(() => document.querySelector('#p-street .rider').classList.contains('go'))); await p.waitForTimeout(500);
ok('and stands with it', await run(() => !document.querySelector('#p-street .rider').classList.contains('go')));
await run(() => (document.querySelector('#p-street .street.ride .shops').scrollLeft = 0)); await p.waitForTimeout(400);
await p.locator(`${S}.shop`).first().click(); await p.waitForTimeout(150); await p.locator('#p-street').screenshot({ path: `${O}alt-m2.png` }); await rest();
ok('a shop opens its page', (await p.textContent(`${S}.rest .who h2`)) === 'شاورما الزاوية');
await run(() => window.__alt[0].hw()); await rest(); ok('and closes into it', (await p.locator(`${S}.layer`).count()) === 0);
/* The feed */
await p.click(`${F}.fp[data-i="0"] .nx`); await p.waitForTimeout(140); await p.locator('#p-feed').screenshot({ path: `${O}alt-m3.png` }); await rest();
ok('the next picture', await run(() => { const x = window.__alt[1]; return Math.abs(x.$('.scroll').scrollTop - x.h) < 1; }));
for (let i = 2; i < 6; i++) { await run((i) => window.__alt[1].glide(i * 844), i); await p.waitForTimeout(60); } await rest();
ok('fast pictures land on one', await run(() => Math.abs(window.__alt[1].$('.scroll').scrollTop - 5 * 844) < 1));
const box = await p.locator('#p-feed').boundingBox();
await p.mouse.move(box.x + 170, box.y + 330); await p.mouse.down(); await p.mouse.move(box.x + 170, box.y + 200, { steps: 6 }); await p.mouse.up(); await rest();
ok('a drag turns one page', await run(() => Math.abs(window.__alt[1].$('.scroll').scrollTop - 6 * 844) < 1), String(await run(() => window.__alt[1].$('.scroll').scrollTop / 844)));
await p.click(`${F}.cp0[data-n="0"]`); await rest();
ok('a category filters the feed', (await p.locator(`${F}.fp`).count()) === 2 && (await p.locator(`${F}.was2`).count()) === 0);
await p.click(`${F}.fp[data-i="0"] [data-a="see"]`); await rest(); ok('the menu opens', (await p.textContent(`${F}.rest .who h2`)) === 'شاورما الزاوية');
await run(() => window.__alt[1].hw()); await rest();
await p.click(`${F}.cp0[data-n=""]`); await rest(); await p.click(`${F}[data-a="again"]`); await rest();
ok('order again fills the cart', (await p.locator(`${F}.cart`).count()) === 1 && (await p.locator(`${F}.fp[data-i="0"] [data-a="cart"]`).count()) === 1);
const lap = await run(() => { const x = window.__alt[1], a = x.rect(x.$('.pn')), c = x.rect(x.$('.ct')), n = x.rect(x.$('.nav')); return [a.y + a.h, c.y, c.y + c.h, n.y].map(Math.round); });
ok('the cart covers nothing', lap[0] <= lap[1] && lap[2] <= lap[3], lap.join()); await p.locator('#p-feed').screenshot({ path: `${O}alt-m6.png` });
/* The sentence */
await p.click(`${Y}.bk[data-k="c"]`); await p.waitForTimeout(420); await p.locator('#p-say').screenshot({ path: `${O}alt-m4.png` });
await p.locator(`${Y}.op`).nth(3).click(); await p.waitForTimeout(110); await p.locator('#p-say').screenshot({ path: `${O}alt-m5.png` }); await rest();
ok('the answer follows the word', (await p.textContent(`${Y}.bk[data-k="c"]`)).trim() === 'مشاوي' && (await p.textContent(`${Y}.ans .t2 b`)) === 'بيت المشاوي');
await p.click(`${Y}.bk[data-k="f"]`); await p.waitForTimeout(380); await p.locator(`${Y}.op`).nth(1).click(); await rest();
ok('no answer says so', (await p.locator(`${Y}.ans.no`).count()) === 1); await p.locator('#p-say').screenshot({ path: `${O}alt-m7.png` });
await p.click(`${Y}[data-a="loose"]`); await rest(); ok('and leads on', (await p.locator(`${Y}.ans.no`).count()) === 0);
await p.click(`${Y}.bk[data-k="c"]`); await p.waitForTimeout(380); await p.locator(`${Y}.op`).nth(0).click(); await rest();
for (let i = 0; i < 9; i++) { await run(() => { const x = window.__alt[2]; x.press([...x.el.querySelectorAll('[data-a="other"]')].at(-1)); }); await p.waitForTimeout(40); } await rest();
ok('fast others settle', (await p.locator(`${Y}.ans`).count()) === 1 && !(await run(() => window.__alt[2].$('.abox').getAttribute('style'))));
await p.click(`${Y}[data-a="seeAns"]`); await rest(); ok('its menu opens', (await p.locator(`${Y}.rest`).count()) === 1); await run(() => window.__alt[2].hw()); await rest();
/* Shared: the place, the heart, the tabs, the pull, the order */
for (const [i, q] of [S, F, Y].entries()) {
  await p.click(`${q}.lo`); await rest(); await p.locator(`${q}.pan [data-l]`).nth(2).click(); await rest();
  ok(`${i} the place changes`, (await p.textContent(`${q}.lo b`)).startsWith('العمل'), await p.textContent(`${q}.lo b`));
  await run((i) => window.__alt[i].toTab(2), i); await rest(); await run((i) => window.__alt[i].toTab(0), i); await rest();
  await run((i) => window.__alt[i].refresh(), i); await p.waitForTimeout(700); ok(`${i} the mark shows on a pull`, await run((i) => +getComputedStyle(window.__alt[i].$('.wait')).opacity > 0.9, i)); if (!i) await p.locator('#p-street').screenshot({ path: `${O}alt-m8.png` }); await rest();
}
const h = p.locator(`${S}.ht`).first(); const was = await h.getAttribute('aria-pressed'); await h.click(); await rest(); ok('the heart answers', (await h.getAttribute('aria-pressed')) !== was);
await p.click('[data-k="state"][data-v="order"]'); await rest();
for (let i = 0; i < 7; i++) { await p.click('#st'); await p.waitForTimeout(60); } await rest();
ok('the order goes on in all', await run(() => window.__alt.every((x) => x.$('.oc .fx').children.length === 1 && x.$('.oc').dataset.st === '3')));
for (const v of ['night']) { await p.click(`[data-k="theme"][data-v="${v}"]`); await rest(); }
await p.screenshot({ path: `${O}alt-page.png`, fullPage: true });
const m = await b.newPage({ viewport: { width: 390, height: 844 } }); await m.goto(`file:///${O}alt-page.html`); await m.waitForFunction(() => window.__alt); ok('fits a phone', await m.evaluate(() => document.documentElement.scrollWidth <= 390), String(await m.evaluate(() => document.documentElement.scrollWidth)));
console.log(bad ? `${bad} failed` : 'all passed');
await b.close();
