// Writes docs/design/registry.json from the results of scripts/figma/registry.js.
//
//   node scripts/figma/build-registry.mjs <folder of saved results>
//
// Each file of the folder is one result, saved as it came back: `{ "sum": …, "data": … }`. A
// file whose checksum does not match its data was not copied whole, and stops the build.
// `status` (draft, approved, coded) and `code` (the name and path in code) are the two fields
// kept by hand: they are carried over from the registry already on disk. The results of
// `fox.usage()`, one per screen page of an app's file, give each component its `usedIn`: the
// screens that place it directly, as `<app>/<page>`.

import { readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { format } from 'prettier';

const [folder] = process.argv.slice(2);
if (!folder) throw new Error('usage: node scripts/figma/build-registry.mjs <folder>');

const target = new URL('../../docs/design/registry.json', import.meta.url);

function checksum(data) {
  const text = JSON.stringify(data);
  let sum = 5381;
  for (let i = 0; i < text.length; i++) sum = (sum * 33 + text.charCodeAt(i)) % 4294967296;
  return sum;
}

let before = { components: [] };
try {
  before = JSON.parse(readFileSync(target, 'utf8'));
} catch (error) {
  if (error.code !== 'ENOENT') throw error;
}
const kept = new Map(before.components.map((component) => [component.name, component]));

const components = [];
const usedIn = new Map();
let tokens;
for (const file of readdirSync(folder).sort()) {
  if (!file.endsWith('.json')) continue;
  const { sum, data } = JSON.parse(readFileSync(join(folder, file), 'utf8'));
  if (checksum(data) !== sum) throw new Error(`${file}: the checksum does not match the data`);
  if (data.collections) tokens = data;
  for (const name of data.usage?.components ?? []) {
    usedIn.set(name, [...(usedIn.get(name) ?? []), data.usage.screen]);
  }
  for (const component of data.components ?? []) {
    const old = kept.get(component.name);
    components.push({ ...component, status: old?.status ?? 'draft', code: old?.code ?? null });
  }
}
if (!tokens) throw new Error('no result of fox.registryTokens() in the folder');
if (components.length === 0) throw new Error('no result of fox.registry() in the folder');
for (const component of components) component.usedIn = (usedIn.get(component.name) ?? []).sort();

const registry = {
  files: {
    tokens: 'LCy5hh5ij5U7tRqkfbOXRz',
    components: 'vKMlX1o9BY9AF6Rc4AKvKT',
  },
  components,
  tokens,
};
writeFileSync(target, await format(JSON.stringify(registry), { parser: 'json', printWidth: 100 }));
console.log(
  `${components.length} components, ${Object.keys(tokens.collections).length} collections`,
);
