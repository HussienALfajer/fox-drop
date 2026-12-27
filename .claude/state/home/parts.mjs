// Each path of the five stage drawings with its box, and a picture with the paths numbered.
import { readFileSync } from 'node:fs';
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 2100, height: 1050 } });
const D = 'D:/fox-drop/docs/brand/character/order-stages/fox-order-';
await p.setContent('<body style="margin:0;background:#9bd;display:flex;flex-wrap:wrap">' + ['waiting', 'cooking', 'riding', 'at-door'].map((n) => `<div id="${n}" style="width:520px;height:520px">${readFileSync(`${D}${n}.svg`, 'utf8').replace(/width="\d+" height="\d+"/, 'width="520" height="520"')}</div>`).join(''));
console.log(await p.evaluate(() => [...document.querySelectorAll('body > div')].map((d) => `== ${d.id} ${d.innerHTML.slice(0, 160)}\n` + [...d.querySelectorAll('path')].map((e, i) => { const b = e.getBBox(); return `${i}:${e.getAttribute('fill')} ${[b.x, b.y, b.x + b.width, b.y + b.height].map(Math.round)} n${(e.getAttribute('d').match(/[Mm]/g) || []).length}`; }).join(' | ')).join('\n')));
await p.screenshot({ path: 'D:/fox-drop/.claude/state/home/out/stage-parts.png' });
await b.close();
