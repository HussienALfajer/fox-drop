// Screenshots of a long documentation page, one image per section. Usage: node look-doc.mjs <file> <prefix> [light|dark] [width]
/* global document */
import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { mkdirSync } from 'node:fs';
import { fileURLToPath, pathToFileURL } from 'node:url';
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const [file, prefix, mode = 'light', width = '1360'] = process.argv.slice(2);
mkdirSync(at('./out'), { recursive: true });
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: +width, height: 900 }, colorScheme: mode });
p.on('pageerror', (e) => console.log('ERR', e.message));
await p.goto(pathToFileURL(file).href);
await p.waitForTimeout(1200);
const ids = await p.evaluate(() => [...document.querySelectorAll('main section[id]')].map((s) => [s.id, Math.round(s.getBoundingClientRect().height)]));
console.log(ids.map((x) => x.join(':')).join(' '));
console.log('sideways overflow', await p.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth));
await p.screenshot({ path: at(`./out/${prefix}-top.png`) });
await p.screenshot({ path: at(`./out/${prefix}-full.png`), fullPage: true });
for (const [id] of ids) await p.locator(`section#${id}`).screenshot({ path: at(`./out/${prefix}-${id}.png`) });
await b.close();
