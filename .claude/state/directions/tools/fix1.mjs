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
edit('base.css', [
  ['color: var(--tx); overflow: hidden; }\n.scr.clear', 'color: var(--tx); overflow: hidden; isolation: isolate; }\n.scr.clear'],
  ['.ob * { transform-box', '.ob [class^="p-"] { transform-box'],
  ['display: inline-flex; align-items: baseline; }\n.money s', 'display: inline-flex; align-items: center; }\n.money s'],
  ['.money .num { align-self: flex-end; }\n', ''],
  ['.cats { position: sticky; top: calc(-1 * var(--top) + var(--stk, 0px));', '.cats { position: sticky; top: var(--stk, 0px);'],
  ['.head { display: flex; align-items: center; gap: 14px; flex-wrap: wrap; margin-bottom: 18px; }', '.head { display: flex; align-items: center; gap: 14px; flex-wrap: wrap; margin-bottom: 26px; }'],
  ['/* Order pieces */', `/* Over a scrolled restaurant page the bar gets a ground and the name */
.rest > .bar.over { position: absolute; z-index: 6; top: 0; inset-inline: 0; padding: var(--top) 20px 4px; }
.bar.over::before { content: ""; position: absolute; inset: 0; background: var(--bg); opacity: 0; transition: opacity calc(.2s * var(--sp)) linear; }
.bar.over > * { position: relative; }
.bar.over > b { opacity: 0; transform: translateY(8px); transition: opacity calc(.24s * var(--sp)), transform calc(.36s * var(--sp)) var(--out); }
.scrolled > .bar.over::before { opacity: 1; }
.scrolled > .bar.over > b { opacity: 1; transform: none; }

/* Order pieces */`],
]);
edit('app.js', [
  ["phone.innerHTML = '';", "phone.innerHTML = '<i class=\"isle\"></i>';"],
  ["  if (scr !== 'home') jump(scr);\n}", "  if (scr !== 'home') jump(scr);\n  else ui();\n}"],
  ["(box.offsetHeight + 14 + (+sc.dataset.pad || 0))", "(box.offsetHeight + 2 + (parseFloat(getComputedStyle(box).top) || 0))"],
  ["  const pick = () => {\n", "  const pick = () => {\n    L.rest.classList.toggle('scrolled', sc.scrollTop > 235);\n"],
]);
const over = '<div class="bar over" data-in>${backBtn()}<b>${r.name}</b>${heart()}</div>';
edit('dirs.js', [
  ['data-pad="0"', ''],
  ['<small>${r.closed || r.cats}</small></span><span class="a-re">', '<small>${r.closed || `${r.short} · ${r.fee ? `توصيل ${plain(r.fee)}` : \'توصيل مجاني\'}`}</small></span><span class="a-re">'],
  ['`<div class="scroll"><div class="b-hero"><span class="b-hb t-${r.tone}" data-s="box" data-k="box"></span><div class="bar" data-in>${backBtn()}${heart()}</div>', '`' + over + '<div class="scroll"><div class="b-hero"><span class="b-hb t-${r.tone}" data-s="box" data-k="box"></span>'],
  ['<p>نفس أسعار المحل، وأنا أضمن لك ذلك.</p>', '<p>نفس أسعار المحل. إن وجدت فرقاً فأخبرنا.</p>'],
  ["<div><dt>${ic('clock', 18)}</dt><dd>${eta(r.eta)}</dd></div>", '<div><dt>الوصول</dt><dd>${eta(r.eta)}</dd></div>'],
  ['${r.fee ? `<p class="b-free" data-in>توصيل مجاني للطلبات من ${plain(r.free)} فأكثر</p>` : \'\'}\n    ${cats(r)}', "${perks(r)}${searchBox('ابحث في القائمة')}${cats(r)}"],
  ['<p class="c-min">الحد الأدنى ${plain(r.min)}</p>${cats(r)}', "<p class=\"c-min\">الحد الأدنى ${plain(r.min)}</p>${searchBox('ابحث في القائمة')}${cats(r)}"],
  ['`<div class="scroll"><div class="e-front"', '`' + over + '<div class="scroll"><div class="e-front"'],
  ['data-in></i><div class="bar" data-in>${backBtn()}${heart()}</div><span class="e-sign"', 'data-in></i><span class="e-sign"'],
  [".join('')}</dl>${perks(r)}${cats(r)}${menuRows(", ".join('')}</dl>${perks(r)}${searchBox('ابحث في القائمة')}${cats(r)}${menuRows("],
  ['rest: (r) => `<div class="bar" data-in>${backBtn()}${heart()}</div><div class="scroll"><div class="f-hero">', 'rest: (r) => `' + over + '<div class="scroll"><div class="f-hero">'],
  ['</dl>${perks(r)}\n    ${cats(r)}', "</dl>${perks(r)}\n    ${searchBox('ابحث في القائمة')}${cats(r)}"],
  ["<b>${r.eta.split('–')[0]}</b><small>دقيقة</small>", '<b><bdi dir="ltr">${r.eta}</bdi></b><small>دقيقة</small>'],
  ["</span>${fee(r)}</span></div>`,\n      )\n      .join('')}</div><div class=\"c-th\">", "</span>${fee(r)}</span>${heart()}</div>`,\n      )\n      .join('')}</div><div class=\"c-th\">"],
  ['${eta(r.eta)}<i></i>${fee(r)}</span></span></div>`,', '${eta(r.eta)}<i></i>${fee(r)}</span></span>${heart()}</div>`,'],
  ['<b>${it.name}</b><small>${it.desc}</small><span class="it-b"><span class="pr">${plain(it.price)}</span>${qty(it, r.closed)}</span></div>`,\n    )}</div></div><div class="dock">${cartbar()}</div>`,\n  order: (r) => `<div class="c-bg"', '<b>${it.name}</b><small>${it.desc}</small><span class="pr">${plain(it.price)}</span>${qty(it, r.closed)}</div>`,\n    )}</div></div><div class="dock">${cartbar()}</div>`,\n  order: (r) => `<div class="c-bg"'],
]);
edit('dirs.css', [
  ['.d1 .cats { top: -8px; }', '.d1 .rest .cats { top: 0; } .d1 .rest .scroll { padding-top: 0; }'],
  ['.b-hero .bar { position: relative; z-index: 2; } .b-hero .rb, .b-hero .heart { background: #fff; }', '.d2 .rest .bar .rb, .d2 .rest .bar .heart { background: #fff; } .d2, .d4, .d5 { --stk: calc(var(--top) + 52px); }'],
  ['.d2 .cats { top: 0; padding-top: 12px; }  .d2 .cpill { top: 12px; }\n', '.d5 .home .cats { top: 0; }\n.d2 .rest .search, .d3 .rest .search, .d4 .rest .search, .d5 .rest .search { margin-top: 12px; }\n'],
  ['.c-rh .c-meta { flex-wrap: wrap; margin-top: 10px; width: 180px; }', '.c-rh .c-meta { flex-wrap: wrap; margin-top: 8px; width: 210px; }'],
  ['.c-rh { position: absolute; inset: 0 0 auto; height: 318px;', '.c-rh { isolation: isolate; position: absolute; inset: 0 0 auto; height: 350px;'],
  ['.d3 .rest .scroll { padding: 0; pointer-events: none; } .c-gap { height: 292px; }', '.d3 .rest .scroll { padding: 0; pointer-events: none; top: calc(var(--top) + 54px); border-radius: 36px 36px 0 0; } .c-gap { height: 196px; }'],
  ['.d3 .it .qty, .d4 .it .qty { position: absolute; inset-inline-end: -4px; bottom: 0; }', '.d3 .it .qty { position: absolute; inset-inline-end: 8px; top: 92px; } .d3 .it .off { padding-bottom: 2px; } .d4 .it .qty { position: absolute; inset-inline-end: -4px; bottom: 0; }'],
  ['.d3 .it .pic { width: 116px; height: 116px; margin: 0 auto 6px; }', '.d3 .it .pic { width: 116px; height: 116px; margin: 0 auto 14px; }'],
  ['.e-front .bar { position: absolute; top: var(--top); inset-inline: 20px; } ', ''],
  ['.d4 .rest .cats { top: 0; } ', ''],
  ['.f-eta b { display: block; font-size: 31px;', '.f-eta b { display: block; font-size: 23px;'],
  ['.d5 .scr > .bar { position: absolute; z-index: 6; top: var(--top); inset-inline: 20px; } ', '.d5 .rest .scroll { padding-top: 0; } '],
  ['.f-hero { position: relative; height: 236px; margin: 0 -8px;', '.f-hero { position: relative; height: 236px; margin: var(--top) -8px 0;'],
  ['.c-sl { flex: 0 0 100%;', '.c-sl .heart { position: absolute; top: 96px; inset-inline-end: 20px; } .c-sl { position: relative; flex: 0 0 100%;'],
  ['.e-rt { flex: 1; }', '.e-row .heart { background: none; margin-inline-start: -12px; margin-inline-end: -12px; } .e-rt { flex: 1; }'],
  ['.e-rt > span:first-child { display: flex; justify-content: space-between; }', '.e-rt > span:first-child { display: flex; justify-content: space-between; gap: 8px; }'],
]);
