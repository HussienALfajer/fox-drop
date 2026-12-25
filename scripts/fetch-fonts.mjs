// The brand's font files, which must not enter this public repository. They come
// from the private HussienALfajer/fox-drop-fonts at one commit into
// packages/core_ui/fonts, which Git ignores (its README.md says more):
//   node scripts/fetch-fonts.mjs                  with your own Git access
//   node scripts/fetch-fonts.mjs --from=<folder>  from a checkout (CI)
//   node scripts/fetch-fonts.mjs --check=<path>   that a built app holds them
//   node scripts/fetch-fonts.mjs --commit         prints the pinned commit
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  readdirSync,
  rmSync,
  statSync,
  writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const REPOSITORY = 'https://github.com/HussienALfajer/fox-drop-fonts.git';
export const COMMIT = '5fbb0e9f6a0adc8f57a43c193d3ccbac0c020a69';
/** Each file and the SHA-256 of its content. */
export const FONTS = {
  'CoFoSansProArabic-Book.ttf': 'd0a4b50920fa1d2a4ff17ed5abcf301d193a2cbc80dbcb1a86fe493ac293f23d',
  'CoFoSansProArabic-Medium.ttf':
    'b90d2b4c201a73746de776e6be7facb905befcea71b65694dc6f3ae751d7618f',
  'CoFoSansProArabic-Bold.ttf': '8afdf4d1eebe139eac64963f44351407f0f773e1295d0f296fc4ae5f8cbe215d',
  'FoxDropLira-Book.ttf': 'cfb163404df65002dd3c0dc8c17ffb097ab89061430b9dc9199638635ec18494',
  'FoxDropLira-Medium.ttf': '3321538849225cc138c001ca2a9da1f5d521866c6dc199d26cbe3395b5f95103',
  'FoxDropLira-Bold.ttf': '6181e7e5936a6f2bb7633d47afdd45996951bdfce7419515bb4fceb313bcaa9a',
};
/** Where a Flutter build puts the assets of packages/core_ui/fonts. */
const BUILT = 'flutter_assets/packages/core_ui/fonts/';

const git = (cwd, ...args) => execFileSync('git', args, { cwd, encoding: 'utf8' }).trim();
const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');

/** Copies the fonts from a checkout of the private repository, or throws and writes nothing. */
export function copyFonts({ from, to, commit = COMMIT, fonts = FONTS }) {
  const found = git(from, 'rev-parse', 'HEAD');
  if (found !== commit)
    throw new Error(`The fonts are at commit ${found}, not the pinned ${commit}.`);
  const files = Object.entries(fonts).map(([name, hash]) => {
    const file = path.join(from, name);
    if (!existsSync(file)) throw new Error(`The private repository has no ${name}.`);
    const bytes = readFileSync(file);
    if (sha256(bytes) !== hash) throw new Error(`${name} is not the pinned file.`);
    return [name, bytes];
  });
  mkdirSync(to, { recursive: true });
  for (const [name, bytes] of files) writeFileSync(path.join(to, name), bytes);
}

/** Throws unless a built app, an APK or a folder, holds every font. */
export function checkBuild(build, fonts = FONTS) {
  let holds;
  if (statSync(build).isDirectory()) {
    const files = readdirSync(build, { recursive: true }).map((file) => file.replaceAll('\\', '/'));
    holds = (name) =>
      files.some(
        (file) =>
          file.endsWith(BUILT + name) &&
          sha256(readFileSync(path.join(build, file))) === fonts[name],
      );
  } else {
    // An APK is a ZIP file, which lists its files' names uncompressed.
    const zip = readFileSync(build);
    holds = (name) => zip.includes(BUILT + name);
  }
  const missing = Object.keys(fonts).filter((name) => !holds(name));
  if (missing.length > 0)
    throw new Error(
      `${build} was built without ${missing.join(', ')}.\nRun \`node scripts/fetch-fonts.mjs\`, then build again.`,
    );
}

function main([option]) {
  const to = fileURLToPath(new URL('../packages/core_ui/fonts', import.meta.url));
  const value = option?.slice(option.indexOf('=') + 1);
  if (option === '--commit') return console.log(COMMIT);
  if (option?.startsWith('--check=')) {
    checkBuild(value);
    return console.log(`${value} holds the brand's fonts.`);
  }
  if (option?.startsWith('--from=')) copyFonts({ from: value, to });
  else if (option) throw new Error(`Unknown option ${option}: read the top of this file.`);
  else {
    const checkout = mkdtempSync(path.join(tmpdir(), 'fox-drop-fonts-'));
    try {
      git(checkout, 'init', '--quiet');
      git(checkout, 'fetch', '--quiet', '--depth=1', REPOSITORY, COMMIT);
      git(checkout, 'checkout', '--quiet', 'FETCH_HEAD');
      copyFonts({ from: checkout, to });
    } finally {
      rmSync(checkout, { recursive: true, force: true });
    }
  }
  console.log(`The brand's fonts are in ${to}`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  try {
    main(process.argv.slice(2));
  } catch (error) {
    console.error(error.message);
    process.exit(1);
  }
}
