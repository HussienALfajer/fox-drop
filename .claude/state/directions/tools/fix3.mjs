import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
const f = (n) => fileURLToPath(new URL('../' + n, import.meta.url));
const edit = (n, list) => {
  let s = readFileSync(f(n), 'utf8');
  for (const [a, b] of list) {
    if (!s.includes(a)) console.log('MISSING in', n, ':', a.slice(0, 80));
    s = s.replaceAll(a, b);
  }
  writeFileSync(f(n), s);
};
edit('engine.js', [
  ["{ duration: open ? 140 : 200, delay: open ? 0 : 240, easing: 'linear', fill: 'both' }));\n\n", "{ duration: open ? 80 : 170, delay: open ? 0 : 130, easing: 'linear', fill: 'both' }));\n\n"],
  ['const fa = { ...geo(rel(mate.getBoundingClientRect()), a.borderRadius), backgroundColor: a.backgroundColor };', 'const fa = geo(rel(mate.getBoundingClientRect()), a.borderRadius);'],
  ['const fb = { ...geo(rel(el.getBoundingClientRect()), b.borderRadius), backgroundColor: b.backgroundColor };', 'const fb = geo(rel(el.getBoundingClientRect()), b.borderRadius);'],
  ["      if (!open) jobs.push(anim(g, [{ opacity: 1 }, { opacity: 1, offset: 0.8 }, { opacity: 1 }], { duration: 460 }));\n", "      /* The colour settles early, so the growing shape never passes through muddy tones for long. */\n      jobs.push(anim(g, order({ backgroundColor: a.backgroundColor }, { backgroundColor: b.backgroundColor }), { duration: 170, delay: open ? 40 : 60, easing: 'linear', fill: 'both' }));\n"],
  ['{ duration: 420, delay: 130 + Math.min(i, 9) * 42 }', '{ duration: 380, delay: 230 + Math.min(i, 9) * 38 }'],
  ["[{ opacity: 1 }, { opacity: 0 }], { duration: 130, easing: 'linear', fill: 'both' })));", "[{ opacity: 1 }, { opacity: 0 }], { duration: 90, easing: 'linear', fill: 'both' })));"],
]);
edit('app.js', [
  ["  L.order = layer('order', D[S.d].order(orderR()));\n  ready(L.order);\n  setStage(0, true);\n  L.order.style.visibility", "  L.order = layer('order inst', D[S.d].order(orderR()));\n  ready(L.order);\n  setStage(0, true);\n  L.order.style.visibility"],
  ["  from.style.visibility = 'hidden';\n", "  L.order.classList.remove('inst');\n  from.style.visibility = 'hidden';\n"],
]);
edit('base.css', [['.ov { position', '.inst, .inst *, .inst *::before, .inst *::after { transition: none !important; }\n.ov { position']]);
edit('dirs.js', [
  ['<i class="b-disc"></i>', '<i class="b-disc" data-s="disc"></i>'],
  ['<i class="b-disc" data-in></i>', '<i class="b-disc" data-s="disc" data-k="box"></i>'],
  ['`<div class="sp-w" style="background:${WALL[r.id]}">', '`<div class="sp-w" ${open ? \'data-s="wall"\' : \'\'} style="background:${WALL[r.id]}">'],
  ['<span class="e-mini">', '<span class="e-mini" data-s="wall">'],
  ['<div class="e-front" style="background:${WALL[r.id]}">', '<div class="e-front"><span class="e-wall" data-s="wall" data-k="box" style="background:${WALL[r.id]}"></span>'],
  ['<div class="e-scene">', '<div class="e-scene" data-in>'],
]);
edit('dirs.css', [
  ['.c-rh .nm { font-size: 32px; font-weight: 800; line-height: 1.250; margin-top: 12px; width: 190px; }', '.c-rh .nm { font-size: 31px; font-weight: 800; line-height: 1.250; margin-top: 12px; white-space: nowrap; }'],
  ['width: 214px; height: 214px; inset-inline-end: -30px; top: 84px;', 'width: 200px; height: 200px; inset-inline-end: -26px; top: 104px;'],
  ['.e-front { position: relative; height: 356px; }', '.e-front { position: relative; height: 356px; } .e-wall { position: absolute; inset: 0; } .clear .e-scene { clip-path: inset(0 0 28px 0); }'],
]);
