/* global document */
// The ten movements stopped at 0, 35, 70 and 100%, five to a sheet.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const HERE = 'D:/fox-drop/.claude/state/home/';
const b = await chromium.launch();
await Promise.all([['day', [0, 1]], ['day', [2, 3]], ['day', [4, 5]], ['day', [6, 7]], ['day', [8, 9]], ['night', [0, 2]]].map(async ([th, ids]) => {
  const p = await b.newPage({ viewport: { width: 1240, height: 1000 } });
  p.on('pageerror', (e) => console.log('ERR', e.message));
  await p.goto(`file:///${HERE}out/index.html`);
  await p.waitForSelector('#four .ph');
  if (th === 'night') await p.click('[data-set="theme"][data-v="night"]');
  for (const i of ids) {
    await p.click(`[data-mv="${i}"]`);
    await p.waitForTimeout(250);
    await p.locator('#four').screenshot({ path: `${HERE}out/mv-${th}-${i}.png` });
  }
  await p.close();
}));
await b.close();
