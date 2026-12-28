// Refuses, in the customer app and the shared components, what made its screens
// hitch (docs/performance/customer-app.md): a widget that draws what is in it
// into a layer of its own in every frame, and a listener to the whole
// `MediaQuery`. verify.mjs runs it.
//
// A small thing may fade: say why it is small, or rare, in a comment right
// above it that starts with `// smooth:`. The check reads text and cannot see
// a size, so a review judges the reason.
//
//   node scripts/smoothness.mjs
import { readdirSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const FOLDERS = ['apps/customer/lib', 'packages/core_ui/lib'];

const RULES = [
  {
    pattern:
      /\b(?:Animated|Sliver|SliverAnimated)?Opacity\(|\b(?:Sliver)?FadeTransition\(|\bShaderMask\(/,
    say: 'draws a layer in every frame: fade the ground over it, or use StillFade',
  },
  {
    pattern: /\bMediaQuery\.(?:maybeOf|of)\(/,
    say: 'builds again for the keyboard of any screen: use sizeOf, paddingOf, viewInsetsOf or textScalerOf',
  },
];

/** Whether the comment that ends right above line [at] gives the reason. */
function excused(lines, at) {
  for (let above = at - 1; above >= 0; above--) {
    const line = lines[above].trim();
    if (!line.startsWith('//')) return false;
    if (/^\/\/ smooth: \S/.test(line)) return true;
  }
  return false;
}

/** What a Dart file's text holds that hitches: [{ line, text, say }]. */
export function hitches(dart) {
  const lines = dart.split(/\r?\n/);
  return lines.flatMap((line, at) => {
    const code = line.replace(/\/\/.*/, '');
    return RULES.flatMap(({ pattern, say }) => {
      const found = pattern.exec(code);
      if (!found || excused(lines, at)) return [];
      return [{ line: at + 1, text: found[0].slice(0, -1), say }];
    });
  });
}

function main() {
  const found = FOLDERS.flatMap((folder) =>
    readdirSync(folder, { recursive: true })
      .map((name) => path.posix.join(folder, name.replaceAll('\\', '/')))
      .filter((file) => file.endsWith('.dart') && !file.includes('/generated/'))
      .flatMap((file) =>
        hitches(readFileSync(file, 'utf8')).map(
          ({ line, text, say }) => `${file}:${line}: ${text} ${say}`,
        ),
      ),
  );
  if (found.length === 0) return;
  console.error(found.join('\n'));
  console.error('If it is small or rare, say why right above it: `// smooth: <why>`.');
  process.exitCode = 1;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
