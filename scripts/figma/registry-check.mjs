// Proves that docs/design/registry.json, the exported tokens and packages/core_ui name the
// same things (docs/design/rules.md "Method": one name in Figma, Dart and React). The Dart
// test packages/core_ui/test/registry_test.dart checks the enum options beside it.
import { existsSync, readFileSync } from 'node:fs';
import path from 'node:path';

const TOKENS = 'packages/design-tokens/tokens';
const CORE_UI = 'packages/core_ui/lib';
const STATUSES = ['draft', 'approved', 'coded'];
// The registry's variable collections and the token files exported from each.
const COLLECTIONS = {
  Palette: ['palette.json'],
  Color: ['color.light.json', 'color.dark.json'],
  Scale: ['scale.json'],
  Type: ['type.json'],
};

// The token paths of a W3C design-tokens file, as `a/b/c`.
function tokenNames(tree, prefix = []) {
  return Object.entries(tree).flatMap(([key, value]) => {
    if (key.startsWith('$') || !value || typeof value !== 'object') return [];
    return '$value' in value ? [[...prefix, key].join('/')] : tokenNames(value, [...prefix, key]);
  });
}

function difference(what, registry, tokens, file) {
  const inTokens = new Set(tokens);
  const inRegistry = new Set(registry);
  return [
    ...registry
      .filter((name) => !inTokens.has(name))
      .map((name) => `${what} ${name} is in the registry, not in ${file}`),
    ...tokens
      .filter((name) => !inRegistry.has(name))
      .map((name) => `${what} ${name} is in ${file}, not in the registry`),
  ];
}

const declares = (text, name, file) =>
  file.endsWith('.dart')
    ? new RegExp(String.raw`\bclass\s+${name}\b`).test(text)
    : new RegExp(String.raw`\bexport\s+(?:function|const)\s+${name}\b`).test(text);

// The public widgets of core_ui: `class Fox… extends StatelessWidget|StatefulWidget` in a file
// the library exports.
function exportedWidgets(root) {
  const library = readFileSync(path.join(root, CORE_UI, 'core_ui.dart'), 'utf8');
  const files = [...library.matchAll(/^export\s+'([^']+)'/gm)].map((m) =>
    path.join(root, CORE_UI, m[1]),
  );
  return files
    .filter((file) => existsSync(file))
    .flatMap((file) =>
      [
        ...readFileSync(file, 'utf8').matchAll(
          /\bclass\s+(Fox\w*)\s+extends\s+(?:StatelessWidget|StatefulWidget)\b/g,
        ),
      ].map((m) => m[1]),
    );
}

/** @returns {string[]} every disagreement, empty when the three agree */
export function checkRegistry({ root = '.' } = {}) {
  const json = (file) => JSON.parse(readFileSync(path.join(root, file), 'utf8'));
  const registry = json('docs/design/registry.json');
  const errors = [];

  for (const { name, kind, status, code } of registry.components) {
    if (!STATUSES.includes(status))
      errors.push(`${name}: status ${status} is not ${STATUSES.join(', ')}`);
    if (kind === 'private' && status === 'coded')
      errors.push(`${name}: a private component is never coded`);
    if (status !== 'coded') continue;
    if (!code?.name || !code?.path) {
      errors.push(`${name}: coded without code.name and code.path`);
      continue;
    }
    const file = path.join(root, code.path);
    if (!existsSync(file)) errors.push(`${name}: ${code.path} does not exist`);
    else if (!declares(readFileSync(file, 'utf8'), code.name, code.path))
      errors.push(`${name}: ${code.path} does not declare ${code.name}`);
  }

  const coded = new Set(
    registry.components.filter((c) => c.status === 'coded').map((c) => c.code?.name),
  );
  for (const widget of exportedWidgets(root))
    if (!coded.has(widget))
      errors.push(`${widget} is exported by core_ui but is the code of no coded registry entry`);

  for (const [collection, files] of Object.entries(COLLECTIONS)) {
    const names = Object.keys(registry.tokens.collections[collection]?.variables ?? {});
    for (const file of files)
      errors.push(...difference(`Variable`, names, tokenNames(json(`${TOKENS}/${file}`)), file));
  }
  const styles = tokenNames(json(`${TOKENS}/text-styles.json`)).map((name) =>
    name.replace(/^text\//, ''),
  );
  errors.push(
    ...difference(
      'Text style',
      Object.keys(registry.tokens.textStyles),
      styles,
      'text-styles.json',
    ),
  );

  const icons = registry.components.filter((c) => c.name.startsWith('Icon/'));
  errors.push(
    ...difference(
      'Icon',
      icons.map((c) => c.name.slice('Icon/'.length)),
      Object.keys(json(`${TOKENS}/icons.json`).icons),
      'icons.json',
    ),
  );
  for (const icon of icons)
    if (icon.status !== 'coded' || icon.code?.name !== 'FoxIcon')
      errors.push(`${icon.name}: an icon is coded by FoxIcon`);

  return errors;
}
