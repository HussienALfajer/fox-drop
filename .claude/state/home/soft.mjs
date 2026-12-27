// The phone's own setting for less motion stops him.
import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const b = await chromium.launch();
const p = await b.newPage({ reducedMotion: 'reduce' });
await p.goto('file:///D:/fox-drop/.claude/state/home/out/index.html');
await p.click('[data-st="order"]');
await p.waitForTimeout(600);
console.log('running', await p.evaluate(() => document.querySelector('#phone .doer').getAnimations({ subtree: true }).length), await p.textContent('[data-set="calm"][aria-pressed="true"]'));
await b.close();
