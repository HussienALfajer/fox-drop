import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const H='D:/fox-drop/.claude/state/home/';
const b=await chromium.launch();
const p=await b.newPage({viewport:{width:1500,height:1500},deviceScaleFactor:1.3});
p.on('pageerror',e=>console.log('ERR',e.message));
for (const [n,set] of [['norm',{}],['sb',{small:true,big:true}]]) {
 await p.goto(`file:///${H}out/index.html`); await p.evaluate(()=>document.fonts.ready);
 await p.evaluate(set=>{document.body.innerHTML='<div id="g" style="display:grid;grid-template-columns:repeat(5,290px);gap:6px;background:#999"></div>';
 for(const t of ['scene','road','talk']) for(let i=0;i<5;i++){const h=document.createElement('div');document.getElementById('g').append(h);h.className='fit';h.style.cssText='height:330px;overflow:hidden';
 const s=new window.Screen0(h,{...set,look:{card:'ticket',trip:t},state:'home',still:true});s.status=i;s.jump('order');s.fit(290);h.style.height='330px';}},set);
 await p.waitForTimeout(300); await p.locator('#g').screenshot({path:`${H}out/critic-${n}.png`});
}
await p.goto(`file:///${H}out/index.html`);await p.waitForSelector('#phone .ph');
await p.click('[data-st="order"]');await p.waitForTimeout(1500);
for(let i=0;i<5;i++){await p.evaluate(()=>window.__live.nextStatus());await p.waitForTimeout(1800);await p.locator('#phone').screenshot({path:`${H}out/critic-live-${i}.png`});}
await p.click('[data-st="loading"]');
for(let i=0;i<4;i++){await p.waitForTimeout(350);await p.locator('#phone').screenshot({path:`${H}out/critic-load-${i}.png`,clip:undefined});}
await b.close();
