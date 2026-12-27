import { readFileSync, writeFileSync } from 'node:fs';
const root = process.argv[2];
const edit = (n, list) => { let s = readFileSync(root + '/' + n, 'utf8'); for (const [a, b] of list) { if (!s.includes(a)) console.log('MISSING', a.slice(0, 60)); s = s.replaceAll(a, b); } writeFileSync(root + '/' + n, s); };
edit('dirs.js', [
  ['<span class="sp-sign">', `<span class="sp-sign" \${open ? 'data-s="sign"' : ''}>`],
  ['<span class="e-sign" data-in></span>', '<span class="e-sign" data-s="sign" data-k="box"></span>'],
  ['<span class="e-rt"><span>${nm(r)}${rate(r)}', '<span class="e-rt"><span><span class="e-nb"><i data-s="sign"></i>${nm(r)}</span>${rate(r)}'],
]);
edit('dirs.css', [['.e-sign { position: absolute;', '.e-nb { position: relative; } .e-nb i { position: absolute; inset: 0 -6px; border-radius: 8px; }\n@container (max-width: 380px) { .d4 .it { padding-bottom: 54px; } }\n.e-sign { position: absolute;']]);
