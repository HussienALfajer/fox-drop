// The trial's checks. Usage: node trial.mjs [audit|shots|page]
//   audit  both sets by day and by night: values against the tokens, contrast, small targets, cut text, and what the trial counts
//   shots  the pictures the reviewer looks at (tools/out/t-*.png)
//   page   the trial's own page at three widths
/* global document, getComputedStyle, window, innerHeight, innerWidth */
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { mkdirSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const file = (p) => 'file:///' + at(p).replaceAll('\\', '/');
const T = JSON.parse(readFileSync(at('../tokens.json'), 'utf8'));
const what = process.argv[2] || 'audit';
mkdirSync(at('./out'), { recursive: true });
const b = await chromium.launch();
const VIEWS = [
  ...['far', 's1', 's2', 'pay', 'wait', 's3', 's3n', 's4'].map((v) => ['captain', v, 390, 844]),
  ['restaurant', 'board', 1280, 800],
  ['restaurant', 'new', 1280, 800],
  ['restaurant', 'board', 390, 844, '-phone'],
  ['restaurant', 'new', 390, 844, '-phone'],
  ['panel', 'open', 1440, 900],
  ['panel', 'board', 1440, 900],
];
/* A low-cost phone, and a 1366 x 768 laptop without the browser's own bars */
const SMALL = [...VIEWS.filter((v) => v[0] === 'captain').map((v) => ['captain', v[1], 360, 760, '-small']), ['panel', 'open', 1366, 650, '-small']];

/* Runs in the page. `extra` holds the values the proposal adds. */
const inspect = ([T, mode, extra]) => {
  const roles = Object.assign({}, ...T.roles.map((g) => g.items));
  const rgb = (h) => `rgb(${parseInt(h.slice(1, 3), 16)}, ${parseInt(h.slice(3, 5), 16)}, ${parseInt(h.slice(5, 7), 16)})`;
  const colours = new Set([...Object.values(roles).map((r) => rgb(T.base[r[mode]])), ...extra.colours.map((c) => rgb(T.base[c])), 'rgba(0, 0, 0, 0)', 'rgba(14, 14, 14, 0.5)', 'rgba(14, 14, 14, 0.698)']);
  const type = new Set(Object.values(T.type).map((t) => `${t.size}px ${t.weight}`));
  const corners = new Set([0, ...Object.values(T.radius).map((x) => x.value), ...extra.corners]);
  const spaces = new Set([0, ...Object.values(T.space).map((x) => x.value)]);
  const bad = {};
  const add = (k, e) => (bad[k] ||= new Set()).add(`${e.className?.baseVal ?? e.className}`.trim() || e.tagName);
  const lum = (c) => { const v = c.match(/[\d.]+/g).slice(0, 3).map((x) => x / 255).map((x) => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4)); return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]; };
  const ratio = (x, y) => { const [i, j] = [lum(x), lum(y)].sort((p, q) => q - p); return (i + 0.05) / (j + 0.05); };
  const solid = (x) => getComputedStyle(x).backgroundColor !== 'rgba(0, 0, 0, 0)';
  const seen = (e) => { const r = e.getBoundingClientRect(); return r.width && r.bottom > 0 && r.top < innerHeight && r.right > 0 && r.left < innerWidth; };
  let [n, least, smallest] = [0, 99, 99];
  const orange = [];
  for (const e of document.querySelectorAll('#app *')) {
    const s = getComputedStyle(e);
    if (e.closest('svg') || !e.getClientRects().length) continue;
    n++;
    for (const v of [s.backgroundColor, ...(s.boxShadow.match(/rgba?\([^)]*\)/g) || [])]) if (!colours.has(v)) add(`colour ${v}`, e);
    if (!s.borderRadius.includes('%')) for (const r of s.borderRadius.match(/[\d.]+/g).map(Number)) if (!corners.has(r)) add(`corner ${r}`, e);
    for (const k of ['paddingTop', 'paddingBottom', 'paddingLeft', 'paddingRight', 'rowGap', 'columnGap', 'marginTop', 'marginBottom']) { const v = Math.abs(parseFloat(s[k])); if (v && !spaces.has(v)) add(`${k} ${s[k]}`, e); }
    if (e.tagName === 'BUTTON' && s.backgroundColor === rgb(T.base.orange) && seen(e)) orange.push(e.textContent.trim());
    if (![...e.childNodes].some((c) => c.nodeType === 3 && c.textContent.trim())) continue;
    if (!colours.has(s.color)) add(`text colour ${s.color}`, e);
    if (!type.has(`${s.fontSize} ${s.fontWeight}`)) add(`font ${s.fontSize} ${s.fontWeight}`, e);
    const px = parseFloat(s.fontSize);
    smallest = Math.min(smallest, px);
    if (e.scrollWidth > e.clientWidth + 1 && s.display !== 'inline') add('text cut', e);
    const box = !e.closest('.p-bell') && e.closest('.b, .tag, .p-card, .box, .c-steps li'); /* The bell's count stands on its corner */
    if (box) { const [i, o] = [e.getBoundingClientRect(), box.getBoundingClientRect()]; if (i.left < o.left - 1 || i.right > o.right + 1) add('text outside its box', e); }
    let g = e;
    while (g && !solid(g)) g = g.parentElement;
    const got = ratio(s.color, getComputedStyle(g || document.body).backgroundColor);
    const main = g && getComputedStyle(g).backgroundColor === rgb(T.base.orange);
    if (main ? px < 19 || +s.fontWeight < 700 : got < 4.5) add(`contrast ${got.toFixed(2)} at ${px}`, e);
    least = Math.min(least, got);
  }
  /* Two neighbours in one row that run over each other */
  for (const row of document.querySelectorAll('#app *')) {
    if (row.closest('svg') || getComputedStyle(row).display !== 'flex') continue;
    const kids = [...row.children].filter((k) => k.getClientRects().length && getComputedStyle(k).position === 'static').map((k) => [k, k.getBoundingClientRect(), k.scrollWidth - k.clientWidth]);
    kids.forEach(([k, r], i) => kids.slice(i + 1).forEach(([, q]) => { if (Math.min(r.right, q.right) - Math.max(r.left, q.left) > 0.5 && Math.min(r.bottom, q.bottom) - Math.max(r.top, q.top) > 0.5) add('neighbours overlap', k); }));
    const o = row.getBoundingClientRect();
    if (kids.some(([, r]) => r.left < o.left - 0.5 || r.right > o.right + 0.5) && getComputedStyle(row).overflowX === 'visible') add('row wider than its box', row);
  }
  const small = [...document.querySelectorAll('button')].filter((e) => { const r = e.getBoundingClientRect(); return r.width && !e.matches('.link') && Math.min(r.width, r.height) < extra.touch - 0.5; });
  if (small.length) bad[`target under ${extra.touch}`] = new Set(small.map((e) => `${e.className} ${Math.round(e.getBoundingClientRect().height)}`));
  /* What stands between two scenes: cards seen whole, menu entries seen, the page's own overflow */
  const whole = (sel, frame) => { const f = document.querySelector(frame)?.getBoundingClientRect(); return f && [...document.querySelectorAll(sel)].filter((e) => { const r = e.getBoundingClientRect(); return r.width && r.bottom <= Math.min(f.bottom, innerHeight) + 1; }).length; };
  const all = (sel) => [...document.querySelectorAll(sel)].filter((e) => e.getClientRects().length).length;
  const facts = { least: +least.toFixed(2), smallest, orange: orange.length };
  if (document.querySelector('.pan')) Object.assign(facts, { cards: `${whole('.p-card', '.p-cols')} of ${all('.p-card')}`, menu: `${whole('.p-nav button', '.p-nav')} of ${all('.p-nav button')}` });
  const body = document.querySelector('.c-body');
  if (body) facts.hiddenBelow = Math.max(0, body.scrollHeight - body.clientHeight);
  if (document.documentElement.scrollWidth > innerWidth) add('page wider than the screen', document.body);
  return [n, facts, Object.entries(bad).map(([k, v]) => `${k} <- ${[...v].slice(0, 4).join(' , ')}`)];
};
const EXTRA = { as: { colours: [], corners: [] }, fix: { colours: [], corners: [] } }; /* Nothing outside the tokens since the changes were approved */
const open = async (p, [app, view, width, height], mode, set) => {
  await p.setViewportSize({ width, height });
  await p.goto('about:blank');
  await p.goto(`${file('../trial-screen.html')}#${app},${mode},${set},${view}`);
  await p.evaluate(() => document.fonts.ready);
  await p.waitForTimeout(250);
};
const each = async (views, f) => Promise.all(['as', 'fix'].flatMap((set) => ['day', 'night'].map(async (mode) => {
  const p = await b.newPage();
  const lines = [];
  p.on('pageerror', (e) => lines.push(`ERR ${e.message}`));
  p.on('requestfailed', (r) => lines.push(`MISSING ${r.url()}`));
  for (const v of views) { await open(p, v, mode, set); await f(p, v, mode, set, lines); }
  await p.close();
  return lines;
}))).then((x) => x.flat().forEach((l) => console.log(l)));

if (what === 'audit') {
  await each([...VIEWS, ...SMALL], async (p, [app, view, , , size = ''], mode, set, lines) => {
    const touch = app === 'panel' && set === 'fix' ? 24 : 48; /* A mouse: WCAG 2.5.8 asks for 24 */
    const [n, facts, bad] = await p.evaluate(inspect, [T, mode, { ...EXTRA[set], touch }]);
    lines.push(`${set} ${mode} ${app}${size} ${view}: ${n} elements ${JSON.stringify(facts)}${bad.length ? '\n     ' + bad.join('\n     ') : ''}`);
  });
} else if (what === 'shots') {
  await each([...VIEWS, SMALL.at(-1), ['captain', 's3', 360, 760, '-small']],(p, [app, view, , , size = ''], mode, set) => p.screenshot({ path: at(`./out/t-${app}${size}-${view}-${mode}-${set}.png`) }));
} else {
  await Promise.all([[1440, 'day'], [1000, 'night'], [390, 'day']].map(async ([width, mode]) => {
    const p = await b.newPage({ viewport: { width, height: 900 } });
    p.on('pageerror', (e) => console.log(width, 'ERR', e.message));
    p.on('requestfailed', (r) => console.log(width, 'MISSING', r.url()));
    await p.goto(file('../trial.html'));
    await p.waitForTimeout(1500);
    if (mode === 'night') await p.click('[data-k=mode][data-v=night]');
    await p.waitForTimeout(900);
    const wide = await p.evaluate(() => [document.documentElement.scrollWidth - document.documentElement.clientWidth, [...document.querySelectorAll('main *')].filter((e) => { const r = e.getBoundingClientRect(); return r.width && !e.closest('.t-view') && (r.left < -1 || r.right > window.innerWidth + 1); }).slice(0, 4).map((e) => e.className || e.tagName)]);
    console.log(`page ${width} ${mode}`, JSON.stringify(wide));
    await p.addStyleTag({ content: '.t-top, .t-side .t-view { position: relative !important; top: 0 !important; }' }); /* Nothing stuck over a tall picture */
    for (const s of await p.locator('header, main > section').all()) {
      /* A frame that has not been on the screen has not finished its change of colour */
      for (const f of await s.locator('.t-view').all()) { await f.scrollIntoViewIfNeeded(); await p.waitForTimeout(400); }
      await s.screenshot({ path: at(`./out/t-page-${width}-${(await s.getAttribute('id')) || 'top'}.png`) });
    }
    await p.close();
  }));
}
await b.close();
