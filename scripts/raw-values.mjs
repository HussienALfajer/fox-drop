// Refuses raw colours, sizes and text styles in the shared components and in
// the screens already designed: every value comes from the tokens
// (docs/process/design-method.md §5). verify.mjs runs it.
//
// It reads text, not types, so a review still looks for what it cannot see: a
// number given a name first (`const height = 48.0`), added to a token
// (`FoxSpace.sm + 3`), beside a call (`fromLTRB(f(x), 0, 0, 12)`) or chosen by
// one (`width: isWide(context) ? 200 : 100`).
//
//   node scripts/raw-values.mjs
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// A folder joins when its first screen is designed; a file joins alone while
// the other screens of its folder are not.
const DESIGNED = [
  'packages/core_ui/lib',
  ...[
    'all_restaurants',
    'banner_strip',
    'category_row',
    'heart_button',
    'home_section',
    'home_sections',
    'rail',
    'restaurant_card',
    'restaurant_screen',
    'trade',
  ].map((file) => `apps/customer/lib/src/browsing/${file}.dart`),
  'apps/customer/lib/src/cart',
  ...['address_card', 'address_form', 'far_pin_sheet', 'note_part'].map(
    (file) => `apps/customer/lib/src/checkout/${file}.dart`,
  ),
  'apps/customer/lib/src/food',
  'apps/customer/lib/src/home',
  'apps/customer/lib/src/item',
  'apps/customer/lib/src/location/still_map.dart',
  'apps/customer/lib/src/profile',
  'apps/customer/lib/src/restaurant',
  'apps/customer/lib/src/scenery',
  'apps/customer/lib/src/sign_in',
];

const NUMBER = String.raw`-?(?:\d+\.?\d*|\.\d+)`;
const NOT_ZERO = String.raw`(?!-?0*\.?0*\s*[,)\]};])${NUMBER}`;
const SIZE_NAMES =
  'width|height|size|iconSize|dimension|radius|spacing|runSpacing|thickness|strokeWidth|blurRadius|spreadRadius|' +
  'top|bottom|start|end|left|right|horizontal|vertical|indent|endIndent|' +
  'minWidth|maxWidth|minHeight|maxHeight|itemExtent|mainAxisSpacing|crossAxisSpacing|mainAxisExtent';
const SIZE_CALLS = String.raw`EdgeInsets(?:Directional)?\.(?:all|fromLTRB|fromSTEB)|(?:Border)?Radius\.(?:circular|elliptical)|Size(?:\.(?:square|fromHeight|fromWidth|fromRadius))?`;

const RULES = [
  {
    what: 'a colour',
    pattern:
      /\bColor(?:\.(?:fromARGB|fromRGBO|from))?\(|\bColor\.new\b|\bHS[LV]Color\.\w+|\b(?:Cupertino)?Colors\.\w+/g,
  },
  {
    what: 'a text style',
    pattern:
      /\bTextStyle\(|\bFontWeight\.\w+|\b(?:fontSize|letterSpacing|wordSpacing)\s*:\s*-?[\d.]+/g,
  },
  { what: 'a size', pattern: new RegExp(String.raw`\b(?:${SIZE_NAMES})\s*:\s*${NOT_ZERO}`, 'g') },
  {
    what: 'a size',
    // Either side of a choice: `width: wide ? 200 : 100`.
    pattern: new RegExp(
      String.raw`\b(?:${SIZE_NAMES}|fontSize|letterSpacing|wordSpacing)\s*:[^,;()[\]{}]*\?(?:[^,;()[\]{}]*:)?\s*(?!-?0*\.?0*\s*[,)\]};:])${NUMBER}`,
      'g',
    ),
  },
  {
    what: 'a size',
    // Any number that is not zero among the call's plain arguments.
    pattern: new RegExp(String.raw`\b(?:${SIZE_CALLS})\((?:[^()]*?,)?\s*${NOT_ZERO}`, 'g'),
  },
  {
    what: 'a size',
    // Either side of a choice there: `EdgeInsets.all(wide ? 16 : 12)`.
    pattern: new RegExp(
      String.raw`\b(?:${SIZE_CALLS})\([^()]*\?(?:[^(),]*:)?\s*(?!-?0*\.?0*\s*[,)\]};:])${NUMBER}`,
      'g',
    ),
  },
];

/** The same text with its comments and strings blanked, each character's place kept. */
function codeOnly(dart) {
  return dart.replace(
    /\/\/[^\n]*|\/\*[\s\S]*?\*\/|'''[\s\S]*?'''|"""[\s\S]*?"""|'(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*"/g,
    (text) => text.replace(/[^\n]/g, ' '),
  );
}

/** The raw values in a Dart file's text: [{ line, what, text }]. */
export function rawValues(dart) {
  const code = codeOnly(dart);
  return RULES.flatMap(({ what, pattern }) =>
    [...code.matchAll(pattern)].map((match) => ({
      line: code.slice(0, match.index).split('\n').length,
      what,
      text: match[0].replace(/\s+/g, ' ').trim(),
    })),
  ).sort((a, b) => a.line - b.line);
}

/** The Dart files the check covers, generated ones left out. */
export function designedFiles() {
  return DESIGNED.filter((each) => existsSync(each)).flatMap((each) =>
    each.endsWith('.dart')
      ? [each]
      : readdirSync(each, { recursive: true })
          .map((name) => path.posix.join(each, name.replaceAll('\\', '/')))
          .filter((file) => file.endsWith('.dart') && !file.includes('/generated/')),
  );
}

function main() {
  const found = designedFiles().flatMap((file) =>
    rawValues(readFileSync(file, 'utf8')).map(
      (each) => `${file}:${each.line}: ${each.what} written by hand: ${each.text}`,
    ),
  );
  if (found.length === 0) return;
  console.error(found.join('\n'));
  console.error('Take it from the tokens: FoxColors, FoxType, FoxSpace, FoxRadius, FoxSize.');
  process.exitCode = 1;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
