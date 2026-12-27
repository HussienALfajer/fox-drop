// tokens.json -> tokens.css (what the screens use) and tokens.js (what the reference page and the motion engine read).
// It refuses a role that names no base value, a base value that no role uses, and a pair below its contrast that is not an exception.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const T = JSON.parse(readFileSync(at('../tokens.json'), 'utf8'));
const errors = [];

const roles = Object.assign({}, ...T.roles.map((g) => g.items));
const used = new Set();
const hex = (role, mode) => {
  const name = roles[role]?.[mode];
  if (!T.base[name]) errors.push(`${role}.${mode}: no base value «${name}»`);
  used.add(name);
  return T.base[name] || '#000000';
};
for (const [name, r] of Object.entries(roles)) Object.assign(r, { dayHex: hex(name, 'day'), nightHex: hex(name, 'night') });
for (const b of Object.keys(T.base)) if (!used.has(b)) errors.push(`base «${b}» is used by no role`);

const lum = (h) => {
  const v = [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255).map((x) => (x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4));
  return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2];
};
const ratio = (a, b) => {
  const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p);
  return Math.floor(((x + 0.05) / (y + 0.05)) * 100) / 100;
};
for (const p of T.pairs) {
  p.day = ratio(roles[p.text].dayHex, roles[p.on].dayHex);
  p.night = ratio(roles[p.text].nightHex, roles[p.on].nightHex);
  if (Math.min(p.day, p.night) < p.need && !p.exception && !p.decor) errors.push(`${p.text} on ${p.on}: ${p.day} by day, ${p.night} by night, needs ${p.need}`);
}
if (errors.length) {
  console.error(errors.join('\n'));
  process.exit(1);
}

const v = Object.entries;
const lines = (list) => list.map(([k, x]) => `  --${k}: ${x};`).join('\n');
const head = '/* Written by tools/build-tokens.mjs from tokens.json. Change the source, not this file. */\n';
const css = `${head}.fd {
  --font: Rubik, 'Segoe UI', Tahoma, sans-serif;

  /* Colours, by day */
${lines(v(roles).map(([k, r]) => [k, r.dayHex]))}
  --scrim: ${T.base.black}80;
  --float: 0 12px 28px -12px ${T.base.black}4d;

  /* Text: size, line and weight together */
${lines(v(T.type).map(([k, t]) => [`type-${k}`, `${t.weight} ${t.size}px/${t.line}px var(--font)`]))}

  /* Spaces, corners, sizes, times */
${lines(v(T.space).map(([k, s]) => [`space-${k}`, `${s.value}px`]))}
${lines(v(T.radius).map(([k, s]) => [`radius-${k}`, `${s.value}px`]))}
${lines(v(T.size).map(([k, s]) => [`size-${k}`, `${s.value}px`]))}
${lines(v(T.duration).map(([k, s]) => [`time-${k}`, `calc(${s.value}ms * var(--sp, 1))`]))}
}
.fd[data-mode='night'] {
${lines(v(roles).map(([k, r]) => [k, r.nightHex]))}
  --scrim: ${T.base.black}b2;
  --float: 0 12px 28px -12px ${T.base.black};
}
`;
writeFileSync(at('../tokens.css'), css);
writeFileSync(at('../tokens.js'), `${head}/* global window */\nwindow.TOKENS = ${JSON.stringify(T, null, 2)};\n`);
const n = v(T.base).length + v(roles).length + ['type', 'space', 'radius', 'size', 'duration', 'spring'].reduce((a, k) => a + v(T[k]).length, 0);
console.log(`${v(T.base).length} base colours, ${v(roles).length} roles, ${n} tokens in all`);
for (const p of T.pairs) console.log(String(p.day).padStart(6), String(p.night).padStart(6), `need ${p.need}`, `${p.text} on ${p.on}`, p.exception ? 'EXCEPTION' : p.decor ? 'NOT RELIED ON ALONE' : '');
