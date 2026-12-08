// Finds raw design values in the apps' and shared packages' code: a colour, a size or a
// hand-made text style written as a literal instead of read from a token, and the Material
// defaults that bypass the tokens (docs/design/rules.md "Code"). The values already there are
// counted per file in scripts/raw-values.allowlist.json, which only shrinks.
//
//   node scripts/raw-values.mjs           check, as `verify` does
//   node scripts/raw-values.mjs --write   lower the allowlist after a fix
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const ALLOWLIST = 'scripts/raw-values.allowlist.json';
const BASE = 'origin/main';

// ---------------------------------------------------------------- which files

const OUT_OF_SCOPE = [
  /(^|\/)test\//,
  /(^|\/)e2e\//,
  /\.(test|spec)\.tsx?$/,
  /(^|\/)generated\//,
  /\.(g|freezed|mocks)\.dart$/,
  /^packages\/(core_api|core_theme|design-tokens)\//,
  // paper, not design: printed in mm and pt
  /(^|\/)receipt-print\.css$/,
];

/** @returns {'dart' | 'script' | 'css' | null} */
function language(file) {
  if (OUT_OF_SCOPE.some((re) => re.test(file))) return null;
  if (/^(apps\/(customer|captain|merchant)|packages\/[^/]+)\/lib\/.+\.dart$/.test(file))
    return 'dart';
  if (/^apps\/(admin|merchant-portal)\/src\/.+\.(ts|tsx)$/.test(file)) return 'script';
  if (/^apps\/(admin|merchant-portal)\/src\/.+\.css$/.test(file)) return 'css';
  return null;
}

export const inScope = (file) => language(file) !== null;

// ---------------------------------------------------------------- comments and strings

// Blanks the comments (keeping the line breaks, so lines still count) and lists the string
// literals. `slashes`: whether `//` starts a comment (not in CSS).
function lex(text, { slashes }) {
  const code = [...text];
  const strings = [];
  const blank = (from, to) => {
    for (let i = from; i < to; i += 1) if (code[i] !== '\n') code[i] = ' ';
  };
  let i = 0;
  while (i < text.length) {
    const two = text.slice(i, i + 2);
    if (slashes && two === '//') {
      const end = text.indexOf('\n', i);
      const stop = end === -1 ? text.length : end;
      blank(i, stop);
      i = stop;
    } else if (two === '/*') {
      const end = text.indexOf('*/', i + 2);
      const stop = end === -1 ? text.length : end + 2;
      blank(i, stop);
      i = stop;
    } else if (text[i] === "'" || text[i] === '"' || text[i] === '`') {
      const triple = text.slice(i, i + 3);
      const quote = triple === "'''" || triple === '"""' ? triple : text[i];
      let j = i + quote.length;
      while (j < text.length && text.slice(j, j + quote.length) !== quote) {
        if (text[j] === '\\') j += 1;
        else if (quote.length === 1 && quote !== '`' && text[j] === '\n') break;
        j += 1;
      }
      const end = Math.min(j + quote.length, text.length);
      strings.push({ start: i, value: text.slice(i + quote.length, j) });
      i = end;
    } else i += 1;
  }
  return { code: code.join(''), strings };
}

// ---------------------------------------------------------------- the kinds

const NUMBER = String.raw`-?(?:\d+\.?\d*|\.\d+)`;
const nonZero = (literal) => Number(literal) !== 0;

const SIZE_CALLS = new RegExp(
  String.raw`\b(?:EdgeInsets(?:Directional)?\.all|Radius\.circular|BorderRadius(?:Directional)?\.circular|Size\.square|SizedBox\.square|Size)\s*\(\s*(${NUMBER})\b`,
  'g',
);
const SIZE_ARGUMENTS = new RegExp(
  String.raw`(?<![\w?.])(?:top|bottom|start|end|left|right|horizontal|vertical|width|height|size|dimension|radius|thickness|spacing|runSpacing|strokeWidth|iconSize|fontSize|letterSpacing|indent|endIndent|minWidth|maxWidth|minHeight|maxHeight|elevation)\s*:\s*(${NUMBER})(?![\w.])`,
  'g',
);

const DART_RULES = [
  { kind: 'colour', re: /\bColor(?:\.fromARGB|\.fromRGBO)?\s*\(/g },
  { kind: 'colour', re: /\bColors\.(?!transparent\b)\w+/g },
  { kind: 'size', re: SIZE_CALLS, keep: (m) => nonZero(m[1]) },
  { kind: 'size', re: SIZE_ARGUMENTS, keep: (m) => nonZero(m[1]) },
  { kind: 'type', re: /\bTextStyle\s*\(/g },
  { kind: 'type', re: /\bFontWeight\.w\d00\b/g },
  { kind: 'type', re: /\bfontFamily\s*:/g },
  { kind: 'material', re: /\bIcons\.\w+/g },
  { kind: 'material', re: /\bTheme\.of\([^()]*\)\s*\.\s*(?:colorScheme|textTheme)\b/g },
  // the same read through a variable: `final theme = Theme.of(context); theme.colorScheme`
  { kind: 'material', re: /(?<!\bTheme\.of\([^()]*\)\s*)\.\s*(?:colorScheme|textTheme)\b/g },
  { kind: 'material', re: /\bThemeData\s*\(/g },
];

const HEX = /^#(?:[0-9a-f]{3,4}|[0-9a-f]{6}|[0-9a-f]{8})$/i;
const COLOUR_FUNCTION = /\b(?:rgba?|hsla?|oklch)\(/g;
const LENGTH = new RegExp(String.raw`(?<![\w.#-])(${NUMBER})(?:px|rem|em)\b`, 'g');
// `p-[13px]`; not `w-[var(--x)]` and not a variant such as `data-[state=open]:`
const ARBITRARY = /(?<![\w-])-?[a-z][\w-]*-\[(?!var\(|--)[^\]\s]+\](?!:)/g;
const STYLE_OBJECT = /\bstyle\s*=\s*\{\{([\s\S]*?)\}\}/g;
const STYLE_NUMBER = new RegExp(String.raw`\w\s*:\s*(${NUMBER})(?=\s*[,}\n]|\s*$)`, 'g');
const STYLE_STRING = /\w\s*:\s*(['"`])([^'"`]*)\1/g;
const STYLE_LENGTH = new RegExp(String.raw`(?<![\w.#-])(${NUMBER})(?:px|rem|em|vh|vw)(?!\w)`, 'g');
const EMBEDDED_HEX = /#[0-9a-f]{3,8}\b/i;

const withoutVariables = (value) => {
  let text = value;
  for (let before = ''; before !== text;) {
    before = text;
    text = text.replace(/var\([^()]*\)/g, ' ');
  }
  return text;
};

function* matches(re, text, offset = 0) {
  for (const m of text.matchAll(re)) yield { m, index: offset + m.index };
}

function scanDart(code) {
  return DART_RULES.flatMap(({ kind, re, keep = () => true }) =>
    [...matches(re, code)]
      .filter(({ m }) => keep(m))
      .map(({ m, index }) => ({ kind, index, text: m[0] })),
  );
}

function scanScript(code, strings) {
  const found = [];
  for (const { start, value } of strings) {
    const inner = withoutVariables(value);
    if (HEX.test(value.trim())) found.push({ kind: 'colour', index: start, text: value });
    for (const { m } of matches(COLOUR_FUNCTION, inner))
      found.push({ kind: 'colour', index: start, text: m[0] });
    for (const { m, index } of matches(ARBITRARY, value, start + 1))
      found.push({ kind: 'size', index, text: m[0] });
  }
  for (const { m, index } of matches(STYLE_OBJECT, code)) {
    for (const { m: value } of matches(STYLE_NUMBER, m[1]))
      if (nonZero(value[1])) found.push({ kind: 'size', index, text: value[0] });
    // A whole hex colour is counted with the strings above; '1px solid #ccc' is not.
    for (const { m: value } of matches(STYLE_STRING, m[1])) {
      const inner = withoutVariables(value[2]);
      if ([...inner.matchAll(STYLE_LENGTH)].some((length) => nonZero(length[1])))
        found.push({ kind: 'size', index, text: value[0] });
      if (!HEX.test(value[2].trim()) && EMBEDDED_HEX.test(inner))
        found.push({ kind: 'colour', index, text: value[0] });
    }
  }
  return found;
}

const DECLARATION = /([\w-]+)\s*:\s*([^;{}]+)(?=[;}])/g;

function scanCss(code) {
  const found = [];
  for (const { m, index } of matches(DECLARATION, code)) {
    const [, property, raw] = m;
    const value = withoutVariables(raw);
    const at = { index, text: m[0].trim() };
    if (/#[0-9a-f]{3,8}\b/i.test(value) || COLOUR_FUNCTION.test(value))
      found.push({ kind: 'colour', ...at });
    COLOUR_FUNCTION.lastIndex = 0;
    if ([...value.matchAll(LENGTH)].some((l) => nonZero(l[1]))) found.push({ kind: 'size', ...at });
    else if (/^font-(weight|size)$/.test(property) && /^\s*\d+(\.\d+)?\s*$/.test(value))
      found.push({ kind: 'type', ...at });
  }
  return found;
}

/** @returns {{ line: number, kind: string, text: string }[]} the raw values of one file */
export function scanSource(file, text) {
  const lang =
    language(file) ?? (file.endsWith('.css') ? 'css' : file.endsWith('.dart') ? 'dart' : 'script');
  const { code, strings } = lex(text, { slashes: lang !== 'css' });
  const found =
    lang === 'dart' ? scanDart(code) : lang === 'css' ? scanCss(code) : scanScript(code, strings);
  return found
    .sort((a, b) => a.index - b.index)
    .map(({ kind, index, text: value }) => ({
      line: text.slice(0, index).split('\n').length,
      kind,
      text: value.split('\n')[0].trim(),
    }));
}

// ---------------------------------------------------------------- the allowlist

const git = (cwd, ...args) =>
  spawnSync('git', args, { cwd, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 });

function trackedFiles(cwd) {
  // -z: unquoted paths, so a non-ASCII name is scanned too.
  const listed = git(cwd, 'ls-files', '-z', '--cached', '--others', '--exclude-standard');
  if (listed.error || listed.status !== 0)
    throw new Error(`git ls-files failed: ${listed.error?.message ?? listed.stderr}`);
  return listed.stdout
    .split('\0')
    .filter((file) => file && inScope(file) && existsSync(path.join(cwd, file)));
}

/** @returns {{ counts: Record<string, number>, found: Record<string, ReturnType<typeof scanSource>> }} */
export function scanTree(cwd) {
  const counts = {};
  const found = {};
  for (const file of trackedFiles(cwd)) {
    const values = scanSource(file, readFileSync(path.join(cwd, file), 'utf8'));
    if (values.length > 0) {
      counts[file] = values.length;
      found[file] = values;
    }
  }
  return { counts, found };
}

// The allowlist on the base branch, with the entries of the files renamed since carried to
// their new paths; null when the base has none (the first list). With `requireBase` (CI) a
// missing base ref fails, so a clone without it cannot let the list grow.
function baseAllowlist(cwd, base, requireBase) {
  if (git(cwd, 'rev-parse', '--verify', '--quiet', base).status !== 0) {
    if (requireBase) throw new Error(`${base} is missing: fetch it to compare the allowlist.`);
    return null;
  }
  const shown = git(cwd, 'show', `${base}:${ALLOWLIST}`);
  if (shown.status !== 0) return null;
  const entries = JSON.parse(shown.stdout);
  const diff = git(cwd, 'diff', '--find-renames', '--name-status', base).stdout;
  for (const line of diff.split(/\r?\n/)) {
    const [status, from, to] = line.split('\t');
    if (status?.startsWith('R') && from in entries) entries[to] = entries[from];
  }
  return entries;
}

const sorted = (entries) =>
  Object.fromEntries(Object.entries(entries).sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0)));

/**
 * Checks the tree against the allowlist, or with `write` lowers the allowlist to the tree.
 * @returns {{ ok: boolean, errors: string[] }}
 */
export function run({ cwd = '.', write = false, base = BASE, requireBase = false } = {}) {
  const { counts, found } = scanTree(cwd);
  const listFile = path.join(cwd, ALLOWLIST);
  const allowlist = existsSync(listFile) ? JSON.parse(readFileSync(listFile, 'utf8')) : {};
  const onBase = baseAllowlist(cwd, base, requireBase);
  const errors = [];

  // What no allowlist may hold, written or not.
  const proposed = write ? counts : allowlist;
  for (const [file, count] of Object.entries(proposed)) {
    if (file.startsWith('packages/core_ui/'))
      errors.push(
        `${file}: ${count} raw values in a design package, which has no allowance: read a token from core_theme.`,
      );
    else if (onBase && !(file in onBase))
      errors.push(
        `${file}: ${count} raw values, a new allowlist entry; ${base} has none and the list never grows: read a token from core_theme / the Tailwind theme.`,
      );
    else if (onBase && count > onBase[file])
      errors.push(
        `${file}: ${count} raw values, above the ${onBase[file]} of ${base}; the list never grows: read a token from core_theme / the Tailwind theme.`,
      );
  }
  if (write) {
    if (errors.length > 0)
      return { ok: false, errors: [...errors, `Nothing written to ${ALLOWLIST}.`] };
    mkdirSync(path.dirname(listFile), { recursive: true });
    writeFileSync(listFile, `${JSON.stringify(sorted(counts), null, 2)}\n`);
    return { ok: true, errors: [] };
  }

  for (const file of new Set([...Object.keys(counts), ...Object.keys(allowlist)])) {
    const count = counts[file] ?? 0;
    const allowed = allowlist[file] ?? 0;
    if (count > allowed) {
      const lines = found[file].map(({ line, kind, text }) => `  ${file}:${line} ${kind} ${text}`);
      errors.push(
        `${file}: ${count} raw values, ${allowed} allowed: a new raw value: read a token from core_theme / the Tailwind theme.\n${lines.join('\n')}`,
      );
    } else if (count < allowed)
      errors.push(
        `${file}: ${count} raw values, ${allowed} allowed: lower the allowlist: node scripts/raw-values.mjs --write`,
      );
  }
  return { ok: errors.length === 0, errors };
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const write = process.argv.includes('--write');
  let result;
  try {
    result = run({ write, requireBase: Boolean(process.env.CI) });
  } catch (error) {
    console.error(error.message);
    process.exit(1);
  }
  const { ok, errors } = result;
  if (!ok) {
    console.error(errors.join('\n'));
    process.exit(1);
  }
  if (write) console.log(`${ALLOWLIST} written.`);
}
