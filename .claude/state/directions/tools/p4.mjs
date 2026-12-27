import { chromium } from '../../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
import { fileURLToPath } from 'node:url';
/* global document, getComputedStyle, jump */
const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 360, height: 760 } });
await p.goto('file:///' + at('../index.html').replaceAll('\\', '/') + '#d4'); await p.waitForTimeout(600);
await p.evaluate(() => { jump('rest'); document.querySelectorAll('.rest .q-p')[0].click(); document.querySelector('.rest .scroll').scrollTop = 420; }); await p.waitForTimeout(900);
console.log(await p.evaluate(() => { const i = document.querySelector('.rest .it'); return i.outerHTML.replace(/<svg.*?<\/svg>/gs, '') + ' PB ' + getComputedStyle(i).paddingBottom + ' ' + [...i.children].map((e) => e.className + ':' + JSON.stringify(e.getBoundingClientRect())).join('\n'); }));
await p.locator('#phone').screenshot({ path: at('./out/p4.png') }); await b.close();
