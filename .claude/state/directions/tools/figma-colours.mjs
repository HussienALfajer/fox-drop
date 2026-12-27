// Every computed interface colour of the Figma direction must be a value of the Figma palette, and every text must be readable on what is painted behind it.
/* global S, document, getComputedStyle, jump, setSpeed, setStage */
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { fileURLToPath } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const url = 'file:///' + at('../phone-figma.html').replaceAll('\\', '/');
/* The 40 opaque values of «Palette» in the file «Fox Drop · Tokens», as read, by the theme that may use them. */
const BOTH = ['#fffaed', '#ff6e31', '#ffffff', '#0e0e0e', '#1e7b3c', '#5cc98a'];
const DAY = [...BOTH, '#03428e', '#eadfc9', '#e0d2b4', '#5b6b8c', '#f6efe1', '#c4281c', '#fdecea', '#9a5b00', '#fff1d0', '#e5f4ea', '#ffedb0', '#ffddbf', '#ffc09c', '#c9d9f6'];
const NIGHT = [...BOTH, '#1c1c1c', '#363636', '#262626', '#b8b2a6', '#ff8088', '#3a1216', '#f2b441', '#33250a', '#0f2a1a', '#3a2e10', '#3d2617', '#46200f', '#15233a'];
const rgb = (h) => `rgb(${parseInt(h.slice(1, 3), 16)}, ${parseInt(h.slice(3, 5), 16)}, ${parseInt(h.slice(5, 7), 16)})`;
const audit = (list) => {
  const ok = new Set([...list, 'rgba(0, 0, 0, 0)']);
  const bad = {};
  let [n, read, unread] = [0, 0, 0];
  const add = (k, v) => (bad[k] ||= new Set()).add(v);
  const seen = (e, what, v) => { n++; for (const c of v.match(/rgba?\([^)]*\)|color\([^)]*\)/g) || []) if (!ok.has(c)) add(`${what} ${c}`, e.className?.baseVal ?? e.className ?? e.tagName); };
  const lum = (c) => { const v = c.match(/\d+/g).slice(0, 3).map((x) => x / 255).map((x) => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4)); return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]; };
  const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
  for (const e of document.querySelectorAll('#phone, #phone *')) {
    if (e.closest('svg.ob, img, .isle, .bit, .ptr, .steps') || !e.getClientRects().length) continue;
    const s = getComputedStyle(e);
    if (s.visibility === 'hidden') continue;
    if (e.closest('svg')) { if (!['svg', 'g'].includes(e.tagName)) { if (s.fill !== 'none') seen(e, 'fill', s.fill); if (s.stroke !== 'none') seen(e, 'stroke', s.stroke); } continue; }
    seen(e, 'ground', s.backgroundColor);
    if (parseFloat(s.borderTopWidth)) seen(e, 'border', s.borderTopColor);
    if (parseFloat(s.borderInlineStartWidth)) seen(e, 'border', s.borderInlineStartColor);
    if (s.boxShadow !== 'none') seen(e, 'line', s.boxShadow);
    if (![...e.childNodes].some((c) => c.nodeType === 3 && c.textContent.trim())) continue;
    seen(e, 'text', s.color);
    const r = e.getBoundingClientRect();
    const pile = document.elementsFromPoint(r.left + r.width / 2, r.top + r.height / 2).filter((x) => !x.closest('svg, img'));
    const solid = (x) => getComputedStyle(x).backgroundColor !== 'rgba(0, 0, 0, 0)';
    const own = pile.indexOf(e);
    let shown = 1; for (let x = e; x; x = x.parentElement) shown *= +getComputedStyle(x).opacity;
    if (own < 0 || shown < 0.05 || pile.slice(0, own).some((x) => solid(x) && !e.contains(x))) { unread++; continue; }
    const g = pile.slice(own).find(solid);
    if (!g) continue;
    read++;
    const px = parseFloat(s.fontSize);
    const need = px >= 24 || (px >= 18.66 && +s.fontWeight >= 700) ? 3 : 4.5;
    const got = ratio(s.color, getComputedStyle(g).backgroundColor);
    if (got < need) add(`contrast ${got.toFixed(2)} under ${need}`, `${e.className || e.tagName}:${e.textContent.trim().slice(0, 16)} ${px}/${s.fontWeight}`);
  }
  return [`${n} colours, ${read} texts read, ${unread} covered or outside:`, Object.entries(bad).map(([k, v]) => `${k} <- ${[...v].slice(0, 5).join(' , ')}`)];
};
const b = await chromium.launch();
await Promise.all([1, 2].map(async (d) => {
  const p = await b.newPage({ viewport: { width: 390, height: 1900 } });
  p.on('pageerror', (e) => console.log(d, 'ERR', e.message));
  await p.goto(`${url}#d${d}`);
  await p.waitForTimeout(1000);
  await p.evaluate(() => { S.auto = false; });
  const list = (d === 1 ? DAY : NIGHT).map(rgb);
  const look = async (name) => { await p.waitForTimeout(900); const [n, bad] = await p.evaluate(audit, list); console.log(d === 1 ? 'day' : 'night', name, n, bad.length ? '\n     ' + bad.join('\n     ') : 'all from the palette, all readable'); };
  await look('home');
  /* The copies that move while a card opens are outside the screens: their text must keep the palette too. */
  for (const q of ['.a-hero', '.a-half', '.a-row[data-r=br]']) {
    await p.evaluate((x) => { jump('home'); setSpeed(0.2); document.querySelector(`.home ${x}`).click(); }, q);
    await p.waitForTimeout(350);
    const [n, off] = await p.evaluate((ok) => { const all = [...document.querySelectorAll('#phone .ov *')].filter((e) => !e.closest('svg') && [...e.childNodes].some((c) => c.nodeType === 3 && c.textContent.trim())); return [all.length, all.map((e) => getComputedStyle(e).color).filter((c) => !ok.includes(c))]; }, list);
    console.log(d === 1 ? 'day' : 'night', 'opening', q, n, 'moving texts', off.length ? `OUTSIDE THE PALETTE ${[...new Set(off)]}` : 'all from the palette');
    await p.evaluate(() => setSpeed(1));
    await p.waitForTimeout(1500);
  }
  for (const r of ['sh', 'ms', 'br', 'pz']) { await p.evaluate((x) => { S.rid = x; jump('rest'); }, r); await look(`rest ${r}`); }
  await p.evaluate(() => { jump('home'); document.querySelector('.a-row[data-r=kn]').click(); });
  await look('rest kn');
  await p.evaluate(() => { S.rid = 'sh'; jump('rest'); const q = document.querySelectorAll('.rest .q-p'); q[0].click(); q[1].click(); });
  await look('cart');
  await p.evaluate(() => { S.cart = {}; jump('order'); });
  for (const n of [0, 1, 4, 5, 6]) { await p.evaluate((x) => setStage(x, true), n); await look(`order ${n}`); }
}));
await b.close();
