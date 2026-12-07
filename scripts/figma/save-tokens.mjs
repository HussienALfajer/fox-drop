// Writes packages/design-tokens/tokens/*.json (DTCG 2025.10) from the results of
// scripts/figma/export-tokens.js, and tokens/icons.json from the result of export-icons.js.
//
//   node scripts/figma/save-tokens.mjs <folder of saved results>
//
// Each .json file of the folder holds one result as it came back, `{ "sum": …, "data": … }`, or a
// list of them. A result whose checksum does not match its data was not copied whole, and stops
// the save. Nothing is mapped by hand: a token's path is its Figma name, and its code names and
// scopes ride along under `$extensions["com.figma"]`. Keys are sorted and the files formatted, so
// saving an unchanged export changes nothing.

import { existsSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { format } from 'prettier';

const TARGET = fileURLToPath(new URL('../../packages/design-tokens/tokens/', import.meta.url));

// Each collection of «Fox Drop · Tokens» and the file each of its modes is written to.
const FILES = {
  Palette: { Value: 'palette.json' },
  Color: { Light: 'color.light.json', Dark: 'color.dark.json' },
  Scale: { Value: 'scale.json' },
  Type: { Value: 'type.json' },
};
const CODE_NAMES = ['WEB', 'ANDROID', 'iOS'];
// The text style fields that must be bound to a variable, and their DTCG names.
const BOUND = ['fontFamily', 'fontSize', 'fontWeight', 'lineHeight'];

function checksum(data) {
  const text = JSON.stringify(data);
  let sum = 5381;
  for (let i = 0; i < text.length; i++) sum = (sum * 33 + text.charCodeAt(i)) % 4294967296;
  return sum;
}

/** The results saved in `folder`: one per file, or a list per file. */
export function readResults(folder) {
  return readdirSync(folder)
    .filter((file) => file.endsWith('.json'))
    .sort()
    .flatMap((file) => JSON.parse(readFileSync(path.join(folder, file), 'utf8')));
}

// `Palette/palette/ivory` -> `{palette.ivory}`.
function reference(alias) {
  if (alias.startsWith('missing:')) throw new Error(`an alias to a variable not found: ${alias}`);
  return `{${alias.split('/').slice(1).join('.')}}`;
}

const dimension = (value) => ({ value, unit: 'px' });
const round = (n) => Math.round(n * 10000) / 10000;

function colour(hex) {
  const digits = hex.slice(1).toLowerCase();
  const channel = (i) => round(parseInt(digits.slice(i, i + 2), 16) / 255);
  const value = { colorSpace: 'srgb', components: [channel(0), channel(2), channel(4)] };
  if (digits.length === 8) value.alpha = channel(6);
  value.hex = `#${digits.slice(0, 6)}`;
  return value;
}

// The DTCG type of a variable, from its Figma type and scopes.
function dtcgType(variable) {
  if (variable.type === 'COLOR') return 'color';
  if (variable.type === 'STRING' && variable.scopes.includes('FONT_FAMILY')) return 'fontFamily';
  if (variable.type === 'FLOAT' && variable.scopes.includes('FONT_WEIGHT')) return 'fontWeight';
  if (variable.type === 'FLOAT') return 'dimension';
  throw new Error(`${variable.name}: no DTCG type for ${variable.type} ${variable.scopes}`);
}

function token(variable, raw) {
  const $type = dtcgType(variable);
  let $value;
  if (raw && typeof raw === 'object') $value = reference(raw.alias);
  else if ($type === 'color') $value = colour(raw);
  else if ($type === 'dimension') $value = dimension(raw);
  else $value = raw;
  const codeSyntax = Object.fromEntries(
    CODE_NAMES.map((name) => [name, variable.codeSyntax[name]]),
  );
  return {
    $type,
    $value,
    $extensions: { 'com.figma': { codeSyntax, scopes: variable.scopes } },
  };
}

// Places `value` at the path `name` (`a/b/c`) of `tree`.
function place(tree, name, value) {
  const parts = name.split('/');
  let node = tree;
  for (const part of parts.slice(0, -1)) node = node[part] ??= {};
  if (parts.at(-1) in node) throw new Error(`${name}: two tokens of the same name`);
  node[parts.at(-1)] = value;
}

function textStyle(style) {
  const $value = {};
  for (const field of BOUND) {
    if (!style.bound[field]) throw new Error(`${style.name}: its ${field} is not bound`);
    $value[field] = reference(style.bound[field]);
  }
  if (style.letterSpacing.value !== 0)
    throw new Error(`${style.name}: a letter spacing other than 0 is not exported yet`);
  $value.letterSpacing = dimension(0);
  const figma = {};
  if (style.textDecoration !== 'NONE')
    figma.textDecoration = {
      line: style.textDecoration.toLowerCase(),
      offset: dimension(style.textDecorationOffset?.value ?? 0),
      thickness: dimension(style.textDecorationThickness?.value ?? 1),
      skipInk: style.textDecorationSkipInk !== false,
    };
  return {
    $type: 'typography',
    ...(style.description ? { $description: style.description } : {}),
    $value,
    ...(Object.keys(figma).length > 0 ? { $extensions: { 'com.figma': figma } } : {}),
  };
}

function sorted(value) {
  if (Array.isArray(value)) return value.map(sorted);
  if (value === null || typeof value !== 'object') return value;
  return Object.fromEntries(
    Object.keys(value)
      .sort()
      .map((key) => [key, sorted(value[key])]),
  );
}

// icons.json from the result of fox.exportIcons(): each icon's glyph and ember, by name.
function iconsTree({ icons, problems }) {
  if (problems.length > 0) throw new Error(`fox.exportIcons(): ${problems.join('; ')}`);
  const tree = {};
  for (const icon of icons) {
    for (const layer of ['glyph', 'ember'])
      if (typeof icon[layer] !== 'string' || !icon[layer])
        throw new Error(`${icon.name}: no ${layer}`);
    if (icon.name in tree) throw new Error(`${icon.name}: two icons of the same name`);
    tree[icon.name] = { glyph: icon.glyph, ember: icon.ember };
  }
  return { icons: tree };
}

/**
 * The files of an export: file name -> formatted JSON text. The DTCG files when it holds the
 * tokens (fox.exportTokens), icons.json when it holds the icons (fox.exportIcons), or both.
 */
export async function tokenFiles(results) {
  for (const result of results) {
    if (result?.collectionNotFound)
      throw new Error(`fox.exportTokens('${result.collectionNotFound}'): no such collection`);
    if (result?.pageNotFound) throw new Error(`fox.exportIcons(): no page ${result.pageNotFound}`);
    if (typeof result?.sum !== 'number' || !result.data)
      throw new Error('a file that holds no result of fox.exportTokens() ({ sum, data })');
    if (checksum(result.data) !== result.sum)
      throw new Error('a result whose checksum does not match its data: copy it again, whole');
  }

  const icons = results.filter((result) => result.data.icons);
  if (icons.length > 1) throw new Error('two results of fox.exportIcons() in the export');
  const tokens = results.filter((result) => !result.data.icons);
  const trees = tokens.length > 0 ? tokenTrees(tokens) : {};
  if (icons.length === 1) trees['icons.json'] = iconsTree(icons[0].data);

  const files = {};
  for (const [file, tree] of Object.entries(trees))
    files[file] = await format(JSON.stringify(sorted(tree)), { parser: 'json', printWidth: 100 });
  return files;
}

// The DTCG trees of the results of fox.exportTokens(): file name -> tree.
function tokenTrees(results) {
  const index = results.find((result) => result.data.textStyles)?.data;
  if (!index) throw new Error('no result of fox.exportTokens() (the text styles) in the export');
  const collections = new Map();
  for (const { data } of results.filter((result) => result.data.collection)) {
    if (collections.has(data.collection))
      throw new Error(`collection ${data.collection}: two results of it in the export`);
    collections.set(data.collection, data);
  }
  // A collection or mode gone from Figma would leave its file behind, still built: refuse.
  for (const name of Object.keys(FILES))
    if (!index.collections.includes(name))
      throw new Error(`collection ${name}: no longer in Figma; remove it from FILES and its file`);
  for (const name of index.collections) {
    if (!FILES[name]) throw new Error(`collection ${name}: no file for it in save-tokens.mjs`);
    if (!collections.has(name)) throw new Error(`collection ${name}: missing from the export`);
  }

  const trees = {};
  for (const name of index.collections) {
    const { modes, variables } = collections.get(name);
    for (const variable of variables) {
      const missing = CODE_NAMES.filter((code) => !variable.codeSyntax?.[code]);
      if (missing.length > 0)
        throw new Error(`${variable.name}: no code name for ${missing.join(', ')} (rules.md)`);
    }
    for (const mode of modes) {
      const file = FILES[name][mode];
      if (!file) throw new Error(`collection ${name}: no file for its mode ${mode}`);
      trees[file] = {};
      for (const variable of variables)
        place(trees[file], variable.name, token(variable, variable.values[mode]));
    }
  }
  for (const [name, modes] of Object.entries(FILES))
    for (const [mode, file] of Object.entries(modes))
      if (!trees[file]) throw new Error(`collection ${name}: its mode ${mode} is gone from Figma`);
  trees['text-styles.json'] = {};
  for (const style of index.textStyles)
    place(trees['text-styles.json'], `text/${style.name}`, textStyle(style));
  return trees;
}

/** Writes the DTCG files of an export into `target`; returns the files it changed. */
export async function saveTokens(results, target = TARGET) {
  const changed = [];
  for (const [file, text] of Object.entries(await tokenFiles(results))) {
    const where = path.join(target, file);
    if (existsSync(where) && readFileSync(where, 'utf8') === text) continue;
    writeFileSync(where, text);
    changed.push(file);
  }
  return changed;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === path.resolve(process.argv[1])) {
  const [folder] = process.argv.slice(2);
  if (!folder) throw new Error('usage: node scripts/figma/save-tokens.mjs <folder>');
  const changed = await saveTokens(readResults(folder));
  console.log(changed.length > 0 ? `changed: ${changed.join(', ')}` : 'no change');
}
