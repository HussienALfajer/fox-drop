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
edit('dirs.css', [
  ['.e-scene { position: absolute;', '.e-scene { isolation: isolate; position: absolute;'],
  ['.c-gap { height: 196px; }', '.c-gap { height: 208px; }'],
]);
edit('base.css', [
  ['.scrolled > .bar.over > b {', '.scrolled > .bar.over .rb, .scrolled > .bar.over .heart { background: var(--soft) !important; box-shadow: none !important; }\n.scrolled > .bar.over > b {'],
  ['.steps i { width: 26px;', '.steps li:first-child span { width: min-content; }\n.steps i { width: 26px;'],
]);
edit('dirs.js', [
  ["${ic('clock', 17)}${eta(r.eta)}<i></i>${fee(r)}</span></div></div>", "${r.closed ? '' : `${ic('clock', 17)}${eta(r.eta)}<i></i>`}${fee(r)}</span></div></div>"],
  ["${rate(r)}<span>${ic('clock', 17)}${eta(r.eta)}</span>${fee(r)}</span>${heart()}", "${rate(r)}${r.closed ? '' : `<span>${ic('clock', 17)}${eta(r.eta)}</span>`}${fee(r)}</span>${heart()}"],
  ['<span class="e-rm">${eta(r.eta)}<i></i>', "<span class=\"e-rm\">${r.closed ? '' : `${eta(r.eta)}<i></i>`}"],
]);
edit('app.js', [
  ["n === 0 ? eta(r.eta) : n === 6 ? DUE : DUE", "n === 0 ? eta(r.eta) : n === 5 ? plain(orderTotal()) : DUE"],
  ["n === 0 ? 'الوقت المتوقع' : n === 6", "n === 0 ? 'الوقت المتوقع' : n === 5 ? 'المبلغ المطلوب' : n === 6"],
]);
