// Proves the palette: every computed interface colour in both directions, and each colour's share of the screenshots.
/* global S, document, getComputedStyle, jump, setStage */
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const url = 'file:///' + at('../phone.html').replaceAll('\\', '/');
const b = await chromium.launch();
const audit = () => {
  const ok = new Set(['rgb(255, 110, 49)', 'rgb(3, 66, 142)', 'rgb(255, 250, 237)', 'rgba(0, 0, 0, 0)']);
  const bad = {};
  let n = 0;
  const seen = (e, what, v) => { n++; for (const c of v.match(/rgba?\([^)]*\)|color\([^)]*\)/g) || []) if (!ok.has(c)) (bad[`${what} ${c}`] ||= new Set()).add(e.className?.baseVal ?? e.className ?? e.tagName); };
  for (const e of document.querySelectorAll('#phone, #phone *')) {
    /* Drawings and the fox stand in for photos and artwork: they are not interface colours. */
    if (e.closest('svg.ob, img, .isle, .bit, .ptr, .steps') || !e.getClientRects().length) continue;
    const s = getComputedStyle(e);
    if (s.visibility === 'hidden') continue;
    if (e.closest('svg')) { if (s.fill !== 'none' && e.tagName !== 'svg' && e.tagName !== 'g') seen(e, 'fill', s.fill); if (s.stroke !== 'none' && e.tagName !== 'svg' && e.tagName !== 'g') seen(e, 'stroke', s.stroke); continue; }
    seen(e, 'ground', s.backgroundColor);
    if ([...e.childNodes].some((c) => c.nodeType === 3 && c.textContent.trim())) {
      seen(e, 'text', s.color);
      /* What is really painted behind the text, siblings included. On orange, text must be blue and large: 24 px, or bold from 18.66 px. */
      const r = e.getBoundingClientRect();
      const pile = document.elementsFromPoint(r.left + r.width / 2, r.top + r.height / 2).filter((x) => !x.closest('svg, img'));
      const solid = (x) => getComputedStyle(x).backgroundColor !== 'rgba(0, 0, 0, 0)';
      const own = pile.indexOf(e);
      let shown = 1; for (let x = e; x; x = x.parentElement) shown *= +getComputedStyle(x).opacity;
      /* Covered by the floating bar, faded out or outside the window: nobody reads it here. */
      if (own < 0 || shown < 0.05 || pile.slice(0, own).some((x) => solid(x) && !e.contains(x))) { seen.unread = (seen.unread || 0) + 1; continue; }
      const g = pile.slice(own).find(solid);
      const px = parseFloat(s.fontSize);
      const ground = g && getComputedStyle(g).backgroundColor;
      const who = `${e.className || e.tagName}:${e.textContent.trim().slice(0, 14)} ${px}`;
      if (ground) seen.texts = (seen.texts || 0) + 1;
      if (ground === s.color) (bad['text the colour of its ground'] ||= new Set()).add(who);
      if (ground === 'rgb(255, 110, 49)' && (s.color !== 'rgb(3, 66, 142)' || !(px >= 24 || (px >= 18.66 && +s.fontWeight >= 700)))) (bad['weak text on orange'] ||= new Set()).add(who);
      if (s.color === 'rgb(255, 110, 49)') (bad['orange text'] ||= new Set()).add(who);
    }
    if (parseFloat(s.borderTopWidth)) seen(e, 'border', s.borderTopColor);
    if (parseFloat(s.borderInlineStartWidth)) seen(e, 'border', s.borderInlineStartColor);
    if (s.boxShadow !== 'none') seen(e, 'line', s.boxShadow);
  }
  return [`${n} colours, ${seen.texts} texts read, ${seen.unread || 0} covered or outside:`, Object.entries(bad).map(([k, v]) => `${k} <- ${[...v].slice(0, 4).join(' , ')}`)];
};
await Promise.all([1, 2].map(async (d) => {
  const p = await b.newPage({ viewport: { width: 390, height: 1900 } });
  p.on('pageerror', (e) => console.log(d, 'ERR', e.message));
  await p.goto(`${url}#d${d}`);
  await p.waitForTimeout(1000);
  await p.evaluate(() => { S.auto = false; });
  const look = async (name) => { await p.waitForTimeout(900); const [n, bad] = await p.evaluate(audit); console.log(d, name, n, bad.length ? bad.join('\n     ') : 'only the three'); };
  await look('home');
  for (const r of ['sh', 'br', 'pz', 'kn']) { await p.evaluate((x) => { S.rid = x; }, r); if (r === 'kn') await p.evaluate(() => { jump('home'); document.querySelector('.a-row[data-r=kn]').click(); }); else await p.evaluate(() => jump('rest')); await look(`rest ${r}`); }
  await p.evaluate(() => { S.rid = 'sh'; jump('rest'); const q = document.querySelectorAll('.rest .q-p'); q[0].click(); q[1].click(); });
  await look('cart');
  await p.evaluate(() => { S.cart = {}; jump('order'); });
  for (const n of [0, 1, 4, 5, 6]) { await p.evaluate((x) => setStage(x, true), n); await look(`order ${n}`); }
}));
await b.close();
const REF = [[255, 250, 237], [3, 66, 142], [255, 110, 49]];
for (const k of ['logo-calm', 'logo-bold']) {
  const all = [0, 0, 0, 0];
  for (const s of ['home', 'rest', 'cart', 'order', 'o4', 'o6']) {
    const px = execFileSync('ffmpeg', ['-v', 'error', '-i', at(`./out/c-${k}-${s}.png`), '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], { maxBuffer: 1 << 27 });
    for (let i = 0; i < px.length; i += 3) { const j = REF.findIndex((c) => c[0] === px[i] && c[1] === px[i + 1] && c[2] === px[i + 2]); all[j < 0 ? 3 : j]++; }
  }
  const t = all[0] + all[1] + all[2];
  console.log(k, 'of the three: ivory/blue/orange', all.slice(0, 3).map((v) => ((100 * v) / t).toFixed(1)).join(' / '), '| exact pixels', ((100 * t) / (t + all[3])).toFixed(1) + '%');
}
