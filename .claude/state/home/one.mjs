import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const O = 'D:/fox-drop/.claude/state/home/out/';
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1700, height: 600 } });
await p.goto(`file:///${O}index.html`);
await p.evaluate(() => { document.body.innerHTML = '<div style="display:flex;background:#2a8">' + [STAGE.cooking[0],STAGE.cooking[2],STAGE.cooking[4],STAGE.cooking[5]].map(([n, s]) => `<div style="width:420px;height:420px;overflow:hidden;position:relative;outline:1px solid #000"><img src="${s}" style="position:absolute;width:1104px;left:-690px;top:-180px"></div>`).join('') + '</div>'; });
await p.waitForTimeout(300);
await p.screenshot({ path: `${O}one.png` });
await b.close();
