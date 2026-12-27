import { readFileSync, writeFileSync } from 'node:fs';
const p = process.argv[2] + '/dirs.css'; let s = readFileSync(p, 'utf8');
s = s.replace('.d4 .its .it { padding-bottom: 54px; }', '.d4 .it-b { align-items: flex-start; padding: 4px 0 52px; }');
writeFileSync(p, s);
