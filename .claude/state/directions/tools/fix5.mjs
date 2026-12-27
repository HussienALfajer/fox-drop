import { readFileSync, writeFileSync } from 'node:fs';
const p = process.argv[2] + '/dirs.css'; let s = readFileSync(p, 'utf8');
const a = '@container (max-width: 380px) { .d4 .it { padding-bottom: 54px; } }\n';
if (!s.includes(a)) console.log('MISSING');
s = s.replace(a, '') + '\n/* Narrow phones: the open stepper goes under the price */\n@media (max-width: 380px) { .d4 .its .it { padding-bottom: 54px; } }\n';
writeFileSync(p, s);
