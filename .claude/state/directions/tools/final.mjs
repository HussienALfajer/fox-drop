// The final direction's checks. Usage: node final.mjs <shots|strip|audit|tour|page>
//   page   the reference page: recipes against what is drawn, overflow, missing pictures
//   shots  every state on two phone sizes, by day and by night
//   strip  frames of the main transitions, slowed down
//   audit  every colour, text size, corner and space on the screens is a token, and every text is readable
//   tour   the guided order, normal and with reduced motion
/* global CSSAnimation, S, TOKENS, document, getComputedStyle, jump, setSpeed, setStage, syncCart, window */
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { mkdirSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const url = 'file:///' + at('../phone-final.html').replaceAll('\\', '/');
const KEYS = ['final-day', 'final-night'];
const what = process.argv[2] || 'shots';
mkdirSync(at('./out'), { recursive: true });
const b = await chromium.launch();
const open = async (d, o) => {
  const p = await b.newPage(o);
  p.on('pageerror', (e) => console.log(KEYS[d], 'ERR', e.message));
  p.on('requestfailed', (r) => console.log(KEYS[d], 'MISSING', r.url()));
  await p.goto(`${url}#d${d + 1}`);
  await p.waitForTimeout(1400);
  await p.evaluate(() => { S.auto = false; });
  return p;
};

/* Every state the prototype can show, in the order a customer meets them. */
const add = () => { const q = document.querySelectorAll('.rest .q-p'); q[0].click(); q[1].click(); };
const WALK = [
  ['home', async () => {}],
  ['home2', (p) => p.evaluate(() => { document.querySelector('.home .scroll').scrollTop = 420; }), 300],
  ['rest', (p) => p.evaluate(() => { S.rid = 'sh'; jump('rest'); }), 600],
  ['cart', async (p) => { await p.evaluate(() => { document.querySelector('.rest .scroll').scrollTop = document.querySelector('.rest .m-bar').offsetTop; }); await p.evaluate(add); }, 1700],
  ['home-cart', (p) => p.evaluate(() => document.querySelector('.rest [data-act=back]').click()), 1600],
  ['swap', async (p) => { await p.evaluate(() => document.querySelector('.half[data-r=br]').click()); await p.waitForTimeout(1500); await p.evaluate(() => document.querySelector('.rest .q-p').click()); }, 1100],
  ['fresh', (p) => p.evaluate(() => document.querySelector('.m-sheet .b1').click()), 1500],
  ['o0', async (p) => { await p.evaluate(() => { S.cart = {}; S.rid = 'sh'; jump('order'); }); }, 700],
  ['cancel', (p) => p.evaluate(() => { const s = document.querySelector('.order .scroll'); s.scrollTop = s.scrollHeight; }), 300],
  ['order', async (p) => { await p.evaluate(() => { document.querySelector('.order .scroll').scrollTop = 0; setStage(1, true); }); }, 2500],
  ['home-live', (p) => p.evaluate(() => document.querySelector('.order [data-act=back]').click()), 1400],
  ['home-both', (p) => p.evaluate(() => { S.cart = { s1: 1, s2: 1 }; syncCart(); }), 1200],
  ['o4', async (p) => { await p.evaluate(() => { S.cart = {}; syncCart(); }); await p.waitForTimeout(500); await p.evaluate(() => document.querySelector('.live').click()); await p.waitForTimeout(1500); await p.evaluate(() => setStage(4)); }, 3200],
  ['o5', async (p) => { await p.waitForTimeout(2400); await p.evaluate(() => setStage(5)); }, 1300],
  ['o6', (p) => p.evaluate(() => setStage(6)), 2200],
];
const GALLERY = ['home', 'home-cart', 'home-live', 'home-both', 'rest', 'cart', 'order', 'o4', 'o6'];

const shots = async (d, size, viewport) => {
  const p = await open(d, { viewport, deviceScaleFactor: 1.5 });
  for (const [name, go, pause = 0] of WALK) {
    await go(p);
    await p.waitForTimeout(pause);
    await p.locator('#phone').screenshot({ path: at(`./out/${size}-${KEYS[d]}-${name}.jpg`), type: 'jpeg', quality: 88 });
    /* The page rounds its pictures itself, so the phone's own corners stay out of them. */
    if (size === 'w' && GALLERY.includes(name)) {
      await p.evaluate(() => { document.querySelector('#phone').style.borderRadius = 0; });
      await p.locator('#phone').screenshot({ path: at(`../shots/${KEYS[d]}-${name}.jpg`), type: 'jpeg', quality: 88 });
      await p.evaluate(() => { document.querySelector('#phone').style.borderRadius = ''; });
    }
    const over = await p.evaluate(() => {
      const f = document.querySelector('#phone').getBoundingClientRect();
      return [...document.querySelectorAll('#phone .scr:last-of-type *')].filter((e) => { const r = e.getBoundingClientRect(); return r.width && !e.closest('svg, .pic, .sc, .bit, .cats, .perks') && (r.left < f.left - 1 || r.right > f.right + 1); }).slice(0, 3).map((e) => e.className);
    });
    if (over.length) console.log(KEYS[d], size, name, 'OVERFLOW', over.join(' | '));
  }
  await p.close();
};
const sheet = (size, k) => {
  const names = WALK.map((x) => x[0]);
  const cells = names.map((_, i) => `[${i}]scale=300:-2[a${i}]`).join(';');
  const rows = [0, 5, 10].map((o, r) => `${names.slice(o, o + 5).map((_, i) => `[a${o + i}]`).join('')}hstack=5[r${r}]`).join(';');
  execFileSync('ffmpeg', ['-v', 'error', '-y', ...names.flatMap((n) => ['-i', at(`./out/${size}-${k}-${n}.jpg`)]), '-filter_complex', `${cells};${rows};[r0][r1][r2]vstack=3`, at(`./out/${size}-${k}.png`)]);
};

const strip = async (d) => {
  const p = await open(d, { viewport: { width: 390, height: 844 }, deviceScaleFactor: 0.6 });
  const film = async (name, f) => {
    await p.evaluate(() => setSpeed(0.14));
    const t0 = Date.now();
    await p.evaluate(f);
    for (let k = 0; k < 9; k++) {
      await p.waitForTimeout(Math.max(0, t0 + 180 + k * 480 - Date.now()));
      await p.locator('#phone').screenshot({ path: at(`./out/y${d}-${name}-${k}.png`) });
    }
    await p.evaluate(() => { setSpeed(1); document.getAnimations().forEach((a) => a instanceof CSSAnimation || a.finish()); });
    await p.waitForTimeout(1300);
  };
  await film('tab', () => document.querySelectorAll('.nav button')[2].click());
  await p.waitForTimeout(1200);
  await film('open', () => document.querySelector('.row[data-r=br]').click());
  await p.evaluate(add);
  await p.waitForTimeout(1500);
  await film('back', () => document.querySelector('.rest [data-act=back]').click());
  await film('cart', () => document.querySelector('.home .cartbar').click());
  await p.evaluate(() => { setStage(1, true); document.querySelector('.order [data-act=back]').click(); });
  await p.waitForTimeout(1300);
  await film('live', () => document.querySelector('.live').click());
  await p.close();
  const rows = ['tab', 'open', 'back', 'cart', 'live'];
  execFileSync('ffmpeg', ['-v', 'error', '-y', ...rows.flatMap((n) => [...Array(9).keys()].flatMap((k) => ['-i', at(`./out/y${d}-${n}-${k}.png`)])), '-filter_complex', `${rows.map((_, r) => `${[...Array(9).keys()].map((k) => `[${r * 9 + k}:v]`).join('')}hstack=9[r${r}]`).join(';')};${rows.map((_, r) => `[r${r}]`).join('')}vstack=${rows.length}`, at(`./out/y-${KEYS[d]}.png`)]);
};

/* Runs inside the page: what is on the screen against the tokens. */
const inspect = (mode) => {
  const T = TOKENS;
  const rgb = (h) => `rgb(${parseInt(h.slice(1, 3), 16)}, ${parseInt(h.slice(3, 5), 16)}, ${parseInt(h.slice(5, 7), 16)})`;
  const roles = T.roles.flatMap((g) => Object.values(g.items));
  const colours = new Set([...roles.map((r) => rgb(r[`${mode}Hex`])), 'rgba(0, 0, 0, 0)', 'rgba(14, 14, 14, 0.5)', 'rgba(14, 14, 14, 0.698)']); /* The last two are the scrims */
  const vals = (o) => Object.values(o).map((x) => x.value);
  const text = new Set(Object.values(T.type).map((t) => `${t.size}px ${t.weight}`));
  const corners = new Set([0, ...vals(T.radius)]);
  const spaces = new Set([0, ...vals(T.space)]);
  const bad = {};
  let [n, read] = [0, 0];
  const add2 = (k, e) => (bad[k] ||= new Set()).add(String(e.className?.baseVal ?? e.className) || e.tagName);
  const lum = (c) => { const v = c.match(/\d+/g).slice(0, 3).map((x) => x / 255).map((x) => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4)); return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]; };
  const ratio = (x, y) => { const [i, j] = [lum(x), lum(y)].sort((p, q) => q - p); return (i + 0.05) / (j + 0.05); };
  /* Numbers that belong to one drawing, named in final.css. */
  const DRAWN = '.npill, .tk-g, .lv-p, .lv-p *, .c-ring, .c-plate, .sc, .sc *, .num, .num *, .cap-f, .cap-f *, .money *, .mapb *, .ptr, .bit, .isle, .toast, .steps, .steps *, .row > .pic, .hero > .pic';
  for (const e of document.querySelectorAll('#phone, #phone *')) {
    if (e.closest('svg.ob, img, .isle, .bit, .ptr, .steps') || !e.getClientRects().length) continue;
    const s = getComputedStyle(e);
    if (s.visibility === 'hidden') continue;
    n++;
    const paint = (k, v) => { for (const c of v.match(/rgba?\([^)]*\)/g) || []) if (!colours.has(c) && !(k === 'shadow' && c.startsWith('rgba(14, 14, 14'))) add2(`${k} ${c}`, e); };
    if (e.closest('svg')) { if (!['svg', 'g'].includes(e.tagName)) { if (s.fill !== 'none') paint('fill', s.fill); if (s.stroke !== 'none') paint('stroke', s.stroke); } continue; }
    paint('ground', s.backgroundColor);
    if (s.boxShadow !== 'none') paint('shadow', s.boxShadow);
    if (!e.matches(DRAWN)) {
      if (!s.borderRadius.includes('%')) for (const r of s.borderRadius.match(/[\d.]+/g).map(Number)) if (!corners.has(r) && e.id !== 'phone') add2(`corner ${r}`, e);
      for (const k of ['paddingTop', 'paddingBottom', 'paddingLeft', 'paddingRight', 'rowGap', 'columnGap', 'marginTop', 'marginBottom']) {
        const v = Math.abs(parseFloat(s[k]));
        /* Space that also clears the phone's own edges or a bar standing over the content. */
        const edge = k.startsWith('padding') && e.matches('.scroll, .nav, .m-sheet section');
        if (v && !spaces.has(v) && !edge) add2(`${k} ${s[k]}`, e);
      }
    }
    if (![...e.childNodes].some((c) => c.nodeType === 3 && c.textContent.trim())) continue;
    paint('text', s.color);
    if (!text.has(`${s.fontSize} ${s.fontWeight}`)) add2(`font ${s.fontSize} ${s.fontWeight}`, e);
    const r = e.getBoundingClientRect();
    const pile = document.elementsFromPoint(r.left + r.width / 2, r.top + r.height / 2).filter((x) => !x.closest('svg, img'));
    const solid = (x) => getComputedStyle(x).backgroundColor !== 'rgba(0, 0, 0, 0)';
    const own = pile.indexOf(e);
    if (own < 0 || pile.slice(0, own).some((x) => solid(x) && !e.contains(x))) continue;
    const g = pile.slice(own).find(solid);
    if (!g) continue;
    read++;
    const got = ratio(s.color, getComputedStyle(g).backgroundColor);
    const px = parseFloat(s.fontSize);
    const orange = getComputedStyle(g).backgroundColor === rgb('#ff6e31');
    if (orange ? px < 19 || +s.fontWeight < 700 : got < 4.5) add2(`contrast ${got.toFixed(2)} at ${s.fontSize}`, e);
  }
  const small = [...document.querySelectorAll('#phone button, #phone [role=button]')].filter((e) => { const r = e.getBoundingClientRect(); const s = getComputedStyle(e); return r.width && s.visibility !== 'hidden' && (r.height < 47.5 || r.width < 47.5) && !(e.closest('.perks') && r.height >= 36); }).map((e) => `${e.className || e.textContent.trim()} ${Math.round(e.getBoundingClientRect().width)}x${Math.round(e.getBoundingClientRect().height)}`);
  if (small.length) bad['touch under 48'] = new Set(small);
  return [`${n} elements, ${read} texts read`, Object.entries(bad).map(([k, v]) => `${k} <- ${[...v].slice(0, 6).join(' , ')}`)];
};
const audit = async (d) => {
  const p = await open(d, { viewport: { width: 390, height: 1900 } });
  for (const [name, go, pause = 0] of WALK) {
    await go(p);
    await p.waitForTimeout(pause);
    const [n, bad] = await p.evaluate(inspect, d ? 'night' : 'day');
    console.log(KEYS[d], name, n, bad.length ? '\n     ' + bad.join('\n     ') : 'every value a token');
  }
  await p.close();
};

const tour = async (d, reduced) => {
  const p = await open(d, { viewport: { width: 390, height: 844 }, reducedMotion: reduced ? 'reduce' : 'no-preference' });
  const t = Date.now();
  await p.evaluate(() => document.querySelector('#play').click());
  await p.waitForFunction(() => S.scr === 'order' && S.stage === 6, null, { timeout: 55000 }).catch(() => console.log(KEYS[d], 'TOUR DID NOT END'));
  const took = ((Date.now() - t) / 1000).toFixed(1);
  await p.waitForTimeout(1500);
  console.log('tour', KEYS[d], reduced ? 'reduced' : 'normal', `${took} s`, await p.evaluate(() => [S.scr, S.stage, document.querySelectorAll('.ov, .fly, .ptr').length].join()));
  await p.close();
};
/* The reference page: every recipe against what is drawn, no sideways overflow, no missing picture, and one image per section. */
const page = async (width, mode) => {
  const p = await b.newPage({ viewport: { width, height: 900 } });
  const id = `page ${width} ${mode}`;
  p.on('pageerror', (e) => console.log(id, 'ERR', e.message));
  p.on('requestfailed', (r) => console.log(id, 'MISSING', r.url()));
  await p.goto('file:///' + at('../final.html').replaceAll('\\', '/'));
  await p.waitForTimeout(1800);
  if (mode === 'night') { await p.click('#x-mode [data-v=night]'); await p.waitForTimeout(1200); }
  const out = await p.evaluate(async () => {
    document.querySelectorAll('img').forEach((i) => (i.loading = 'eager'));
    await Promise.all([...document.images].map((i) => i.decode().catch(() => {})));
    const w = document.documentElement.clientWidth;
    const wide = [...document.querySelectorAll('main *')].filter((e) => { const r = e.getBoundingClientRect(); return r.width && (r.left < -1 || r.right > w + 1) && !e.closest('.x-reel, .x-scroll, svg, .x-stage, .x-foot'); }).slice(0, 5).map((e) => e.className || e.tagName);
    const cut = [...document.querySelectorAll('.x-stage *')].filter((e) => { const s = e.closest('.x-stage').getBoundingClientRect(); const r = e.getBoundingClientRect(); return r.width && !e.closest('svg, .cats, .pic, .c-ring, .tk-s') && (r.left < s.left - 1 || r.right > s.right + 1); }).slice(0, 5).map((e) => e.className || e.tagName);
    return { recipes: document.querySelectorAll('.x-recipe tr').length, wrong: window.CHECK().map((x) => x.join(' ')), scroll: document.documentElement.scrollWidth - w, wide, cut, broken: [...document.images].filter((i) => !i.naturalWidth).map((i) => i.src.slice(-40)) };
  });
  console.log(id, JSON.stringify(out));
  for (const s of await p.locator('main > section').all()) {
    const name = await s.getAttribute('id');
    if (name === 'parts') {
      const parts = await s.locator('.x-part').all();
      for (const [i, a] of parts.entries()) await a.screenshot({ path: at(`./out/p${width}-${mode}-part${String(i).padStart(2, '0')}.png`) });
    } else await s.screenshot({ path: at(`./out/p${width}-${mode}-${name}.png`) });
  }
  await p.close();
};
if (what === 'page') await Promise.all([page(1440, 'day'), page(1440, 'night'), page(1000, 'day'), page(390, 'day')]);
else if (what === 'shots') {
  const sizes = { w: { width: 390, height: 844 }, m: { width: 360, height: 760 } };
  await Promise.all([0, 1].flatMap((d) => Object.entries(sizes).map(([s, v]) => shots(d, s, v))));
  for (const s of ['w', 'm']) KEYS.forEach((k) => sheet(s, k));
} else if (what === 'strip') await Promise.all([strip(0), strip(1)]);
else if (what === 'audit') await Promise.all([audit(0), audit(1)]);
else await Promise.all([tour(0), tour(1), tour(0, true), tour(1, true)]);
await b.close();
