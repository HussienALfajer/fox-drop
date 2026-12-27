import { createRequire } from 'node:module';
import { readdirSync } from 'node:fs';
const R='D:/fox-drop/';const sharp=createRequire(R+'node_modules/.pnpm/sharp@0.35.5_@types+node@26.6.6/node_modules/sharp/package.json')('sharp');
const D=R+'docs/brand/character/';
const f=[...readdirSync(D+'order-stages').map(x=>'order-stages/'+x),...readdirSync(D+'heads').map(x=>'heads/'+x),...readdirSync(D+'scenes').filter(x=>!/shut|cross|arrow|badge|far|near|still/.test(x)).map(x=>'scenes/'+x)];
const S=230,C=8;const comp=[];
for(let i=0;i<f.length;i++){const b=await sharp(D+f[i]).resize(S-10,S-30,{fit:'contain',background:'#fff'}).flatten({background:'#dfe8f7'}).png().toBuffer();const x=(i%C)*S,y=Math.floor(i/C)*S;comp.push({input:b,left:x,top:y});comp.push({input:Buffer.from(`<svg width="${S}" height="26"><text x="4" y="18" font-size="13">${f[i].replace(/.*fox-|\.svg/g,'')}</text></svg>`),left:x,top:y+S-29});}
await sharp({create:{width:S*C,height:S*Math.ceil(f.length/C),channels:3,background:'#fff'}}).composite(comp).png().toFile(R+'.claude/state/home/out/foxes.png');
