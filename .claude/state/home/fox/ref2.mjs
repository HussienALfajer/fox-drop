import { createRequire } from 'node:module';
const sharp = createRequire('D:/fox-drop/node_modules/.pnpm/sharp@0.35.5_@types+node@26.6.6/node_modules/sharp/package.json')('sharp');
const B='D:/fox-drop/docs/brand/character/';
for (const [n,f] of [['ready','order-stages/fox-order-rating'],['results','scenes/fox-scene-outside-zone'],['bell','scenes/fox-scene-evening'],['orders','scenes/fox-scene-code-not-arrived']]) await sharp(B+f+'.svg').resize(1024,1024,{fit:'contain',background:'#00d000'}).flatten({background:'#00d000'}).png().toFile('ref-'+n+'.png');
