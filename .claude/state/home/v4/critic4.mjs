import { chromium } from '../../../node_modules/.pnpm/playwright@1.64.1/node_modules/playwright/index.mjs';
const H='D:/fox-drop/.claude/state/home/';
const b=await chromium.launch();
const p=await b.newPage({viewport:{width:1900,height:1500},deviceScaleFactor:1});
p.on('pageerror',e=>console.log('ERR',e.message));
const sheet=async(name,list)=>{await p.goto(`file:///${H}out/index.html`);await p.evaluate(()=>document.fonts.ready);
 await p.evaluate(list=>{document.body.innerHTML='<div id="g" style="display:grid;grid-template-columns:repeat(5,365px);gap:6px;background:#999"></div>';
 for(const [set,trip,card,state,st,y,h0,cards] of list){const h=document.createElement('div');document.getElementById('g').append(h);h.className='fit';
 const s=new window.Screen0(h,{...set,look:{card,trip},state:'home',still:true});s.status=st;s.jump(state);s.m.items.clear();h.querySelectorAll('.fx img').forEach(i=>i.style.transform='');
 if(cards){const c=[...h.querySelectorAll('.cd')];const seen=c.filter(x=>x.querySelector('.bd')||x.querySelector('.no,.plate'));(seen[cards-1]||c[0]).scrollIntoView({block:'center',inline:'center'});}
 else h.querySelector('.scroll').scrollTop=y;s.mask();s.fit(360);h.style.height=h0+'px';h.style.overflow='hidden';}},list);
 await p.waitForTimeout(300);await p.locator('#g').screenshot({path:`${H}out/${name}.png`});};
const sb={small:true,big:true};
await sheet('critic-rest',[...['scene','talk'].flatMap(t=>[0,1,2,3,4].map(i=>[sb,t,'ticket','order',i,0,430])),...['scene','road','talk'].map(t=>[{},t,'ticket','many',3,0,480]),[sb,'road','ticket','many',1,0,480],[sb,'talk','ticket','many',1,0,480]]);
await sheet('critic-cards',['ticket','whole','poster'].flatMap(c=>[[{},'scene',c,'user',0,0,600,1],[{},'scene',c,'user',0,0,600,2],[{},'scene',c,'shut',0,0,600,1],[sb,'scene',c,'shut',0,0,600,1],[{theme:'night'},'scene',c,'user',0,0,600,3]]));
// live: refused heart and tab change, loader frames
await p.goto(`file:///${H}out/index.html`);await p.waitForSelector('#phone .ph');
await p.click('[data-st="loading"]');
console.log(await p.evaluate(async()=>{const r=[];const l=document.querySelector('#phone .big0 .ld i+i');for(let i=0;i<8;i++){await new Promise(r=>setTimeout(r,200));const c=getComputedStyle(l);r.push(c.clipPath+' '+(+c.opacity).toFixed(2));}return r;}));
await b.close();
