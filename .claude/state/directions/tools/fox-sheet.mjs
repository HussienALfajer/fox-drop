import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { readdirSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
const root = fileURLToPath(new URL('../../../../docs/brand/', import.meta.url));
const dirs = ['character/heads', 'character/poses', 'character/scenes', 'character/order-stages', 'logo/lockups', 'logo/mark'];
const html = dirs
  .flatMap((d) =>
    readdirSync(root + d).map(
      (f) =>
        `<figure><img src="../../../../docs/brand/${d}/${f}"><figcaption>${f.replace('.svg', '')}</figcaption></figure>`,
    ),
  )
  .join('');
const page = fileURLToPath(new URL('./fox-sheet.html', import.meta.url));
writeFileSync(
  page,
  `<style>body{display:grid;grid-template-columns:repeat(9,1fr);gap:8px;background:#f4e3cf;font:11px sans-serif;margin:10px}figure{margin:0;text-align:center}img{width:100%;height:170px;object-fit:contain}</style>${html}`,
);
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1600, height: 1000 } });
await p.goto('file:///' + page.replaceAll('\\', '/'));
await p.screenshot({ path: fileURLToPath(new URL('./fox-sheet.png', import.meta.url)), fullPage: true });
await b.close();
