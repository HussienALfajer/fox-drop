import { createRequire } from 'node:module';
import { readFileSync } from 'node:fs';
const sharp = createRequire('D:/fox-drop/node_modules/.pnpm/sharp@0.35.5_@types+node@26.6.6/node_modules/sharp/package.json')('sharp');
const B='D:/fox-drop/docs/brand/character/';
await sharp(readFileSync(B+'scenes/fox-scene-outside-zone.svg'),{density:100}).resize(1024,1024).flatten({background:'#00d000'}).png().toFile('D:/fox-drop/.claude/state/home/fox/ref-outside.png');
await sharp(readFileSync(B+'scenes/fox-scene-details-missing.svg'),{density:100}).resize(1024,1024).flatten({background:'#00d000'}).png().toFile('D:/fox-drop/.claude/state/home/fox/ref-missing.png');
await sharp(B+'fox-character-sheet.png').toFile('D:/fox-drop/.claude/state/home/fox/sheet.png');
