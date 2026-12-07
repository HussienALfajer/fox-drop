// Generates generated/tokens.css and generated/theme.css from tokens/*.json (DTCG 2025.10, written
// by scripts/figma/save-tokens.mjs), the Dart of packages/core_theme from the same tokens, and the
// icons of packages/core_ui from tokens/icons.json. Style Dictionary reads and resolves the
// tokens; the formats are this package's own (formats/), no built-in one.
//
//   pnpm --filter @fox-drop/design-tokens generate
//
// `generate`, not `build`: the output is committed, and a `build` script would make the package
// one of CI's build and smoke test jobs (classify-changes.test.mjs).

import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { format, resolveConfig } from 'prettier';
import StyleDictionary from 'style-dictionary';

import { tokensCss } from './formats/css.mjs';
import { dartTokens } from './formats/dart.mjs';
import { dartIcons } from './formats/icons.mjs';
import { themeCss } from './formats/tailwind.mjs';

const root = fileURLToPath(new URL('.', import.meta.url));
const source = (file) => path.join(root, 'tokens', file).replaceAll('\\', '/');

// One mode at a time: the light and dark roles share their paths.
async function read(files) {
  const dictionary = new StyleDictionary({
    source: files.map(source),
    usesDtcg: true,
    log: { verbosity: 'silent', warnings: 'error' },
    platforms: { web: {} },
  });
  const { allTokens } = await dictionary.getPlatformTokens('web');
  return allTokens;
}

// Each output, by its path under the repository.
const OUTPUTS = {
  css: 'packages/design-tokens/generated',
  theme: 'packages/core_theme/lib/src/generated/fox_tokens.dart',
  themeTest: 'packages/core_theme/test/generated/fox_tokens_by_name.dart',
  icons: 'packages/core_ui/lib/src/generated/fox_icons.dart',
};

function write(file, text) {
  mkdirSync(path.dirname(file), { recursive: true });
  writeFileSync(file, text);
}

/**
 * Writes every output at its place under `repository` (default: this repository): tokens.css and
 * theme.css, core_theme's Dart and core_ui's icons.
 */
export async function build(repository = path.join(root, '..', '..')) {
  const out = path.join(repository, OUTPUTS.css);
  const all = await read([
    'palette.json',
    'color.light.json',
    'scale.json',
    'type.json',
    'text-styles.json',
  ]);
  const dark = (await read(['palette.json', 'color.dark.json'])).filter(
    (token) => token.path[0] === 'color',
  );
  const styles = all.filter((token) => token.$type === 'typography');
  const light = all.filter((token) => token.$type !== 'typography');
  const byPath = new Map(all.map((token) => [token.path.join('.'), token]));

  mkdirSync(out, { recursive: true });
  const files = {
    'tokens.css': tokensCss({ light, dark, byPath }),
    'theme.css': themeCss({ light, styles, byPath }),
  };
  // The repository's Prettier options, so that `prettier --check .` passes the output as it is.
  const options = await resolveConfig(path.join(root, 'generated', 'tokens.css'));
  for (const [file, text] of Object.entries(files))
    writeFileSync(path.join(out, file), await format(text, { ...options, parser: 'css' }));

  const scale = light.filter((token) => token.path[0] !== 'color' && token.path[0] !== 'palette');
  const dart = dartTokens({
    light: light.filter((token) => token.path[0] === 'color'),
    dark,
    scale: scale.filter((token) => token.path[0] !== 'font'),
    styles,
    byPath,
  });
  write(path.join(repository, OUTPUTS.theme), dart.theme);
  write(path.join(repository, OUTPUTS.themeTest), dart.test);
  const { icons } = JSON.parse(readFileSync(source('icons.json'), 'utf8'));
  write(path.join(repository, OUTPUTS.icons), dartIcons(icons));
}

if (process.argv[1] && fileURLToPath(import.meta.url) === path.resolve(process.argv[1]))
  await build();
