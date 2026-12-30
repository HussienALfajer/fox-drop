// Draws a screen of the customer app without a phone: its layout tests
// (apps/customer/test/<screen>*_layout_test.dart) hold the list of its states and
// movements, and `picture` and `film` there (test/pictures.dart) leave them as
// files when they are told where.
import { spawn } from 'node:child_process';
import {
  appendFileSync,
  existsSync,
  mkdirSync,
  readFileSync,
  readdirSync,
  renameSync,
  rmSync,
  statSync,
  writeFileSync,
} from 'node:fs';
import { availableParallelism } from 'node:os';
import path from 'node:path';

import { photosOf } from '../smoothness/server.mjs';
import { inTurn } from '../verify-support.mjs';
import { sheet } from './pictures.mjs';

const LOOKS = { day: 'Day', night: 'Night', small: '360 × 640, text at 130%' };

/** The layout tests of a screen: `home` has home_layout_test.dart and home_full_layout_test.dart. */
export const testsOf = (files, screen) =>
  files.filter((file) => new RegExp(`^${screen}(_\\w+)?_layout_test\\.dart$`).test(file));

/** The screens that have one, by their shortest name. */
export function screensOf(files) {
  const names = files
    .filter((file) => file.endsWith('_layout_test.dart'))
    .map((file) => file.slice(0, -'_layout_test.dart'.length));
  return names.filter((name) => !names.some((each) => name.startsWith(`${each}_`))).sort();
}

/** What `flutter test --name` runs for the states and movements asked for. */
export const nameOf = (asked) =>
  `^(film: )?(${asked.map((each) => each.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|')})(,|$)`;

/** The pictures as rows of the sheet, one for each look. */
export const rowsOf = (files) =>
  Object.entries(LOOKS)
    .map(([look, title]) => ({
      title,
      pictures: files
        .filter((file) => path.basename(file).startsWith(`${look}-`))
        .sort()
        .map((file) => ({ name: path.basename(file, '.png').slice(look.length + 1), file })),
    }))
    .filter(({ pictures }) => pictures.length > 0);

/** Runs one part of the tests: what it printed when it failed, else null. */
const part = (flutter, words, cwd) =>
  new Promise((done, failed) => {
    // A .bat file runs only through the shell, where each word is quoted.
    const windows = process.platform === 'win32';
    const run = windows
      ? spawn(`"${flutter}" ${words.map((word) => `"${word}"`).join(' ')}`, { cwd, shell: true })
      : spawn(flutter, words, { cwd });
    let said = '';
    for (const stream of [run.stdout, run.stderr])
      stream.setEncoding('utf8').on('data', (text) => (said += text));
    run.once('error', failed);
    run.once('close', (code) => done(code === 0 ? null : `exit code ${code}\n${said}`));
  });

/**
 * What each of [count] parts said, once all have ended. The first starts alone and the others
 * when it has [begun], since `flutter test` builds the tests' assets before that when one is
 * new, with no lock: of four that built them at once, one crashed on another's file and one
 * waited for ever (2026-12-30). A first part that fails before that is told alone.
 */
export async function firstAlone(count, run, begun) {
  let over = false;
  const first = run(0).finally(() => (over = true));
  first.catch(() => {}); // told by the awaits below
  while (!over && !begun()) await new Promise((done) => setTimeout(done, 50));
  if (!begun()) {
    const said = await first;
    if (said) return [said];
  }
  return Promise.all([first, ...Array.from({ length: count - 1 }, (_, i) => run(i + 1))]);
}

/**
 * Two parts never draw into one folder: `flutter test` keeps what it compiled in a file named
 * after its defines, and when two write that file at once, one of them waits for ever
 * (Flutter 3.47.9, test_compiler.dart, `_onCompilationRequest`). So each part has a folder of
 * its own, the same for every screen, and one `pictures` runs at a time in a checkout.
 */
export const draw = (options) => {
  const folder = path.join(options.root, '.claude', 'state', 'pictures');
  return inTurn(
    {
      file: path.join(folder, 'lock'),
      env: {}, // its own turn, apart from the computer's
      command: `pictures ${options.args.join(' ')}`,
      onWait: ({ command = '?' } = {}) => options.say(`waiting for \`${command}\` to end`),
    },
    () => drawIn(folder, options),
  );
};

async function drawIn(pictures, { root, flutter, args, say }) {
  const app = path.join(root, 'apps', 'customer');
  const tests = readdirSync(path.join(app, 'test')).filter(
    (file) =>
      file.endsWith('_layout_test.dart') &&
      readFileSync(path.join(app, 'test', file), 'utf8').includes("import 'pictures.dart'"),
  );
  const [screen, ...asked] = args.filter((arg) => !arg.startsWith('--'));
  const known = screensOf(tests);
  if (!known.includes(screen)) throw new Error(`name a screen: ${known.join(', ')}`);
  const fonts = path.join(root, 'packages', 'core_ui', 'fonts');
  if (!readdirSync(fonts).some((file) => file.endsWith('.ttf')))
    throw new Error(
      "the brand's fonts are not here: node scripts/fetch-fonts.mjs (packages/core_ui/fonts/README.md)",
    );
  const folder = args.find((arg) => arg.startsWith('--photos='))?.slice(9);
  if (folder && !existsSync(folder)) throw new Error(`no folder ${folder}`);
  const out = path.join(pictures, screen);
  const drawn = path.join(pictures, 'parts');
  for (const each of [out, drawn]) rmSync(each, { recursive: true, force: true });
  for (const each of [out, path.join(drawn, 'photos')]) mkdirSync(each, { recursive: true });
  for (const [i, photo] of photosOf(folder).entries())
    writeFileSync(path.join(drawn, 'photos', `${i}.png`), photo);

  const began = Date.now();
  // A whole screen in four parts at once; a few states are quicker in one.
  const count = asked.length > 0 ? 1 : Math.min(4, Math.ceil(availableParallelism() / 4));
  const parts = Array.from({ length: count }, (_, i) => path.join(drawn, `${i}`));
  const words = [
    'test',
    '--no-pub',
    '--reporter=failures-only',
    ...(asked.length > 0 ? ['--name', nameOf(asked)] : []),
    ...testsOf(tests, screen).map((file) => `test/${file}`),
    `--total-shards=${count}`,
  ];
  for (const each of parts) mkdirSync(each);
  const slashed = (file) => file.replaceAll('\\', '/');
  // The runner's own list of what happens; its first line comes once the assets are built.
  const events = path.join(drawn, 'events.json');
  const run = (i) => {
    const own = [`--shard-index=${i}`, `--dart-define=PICTURES=${slashed(parts[i])}`];
    if (i === 0) own.push(`--file-reporter=json:${slashed(events)}`);
    return part(flutter, [...words, ...own], app);
  };
  const begun = () => existsSync(events) && statSync(events).size > 0;
  const failed = (await firstAlone(count, run, begun)).filter(Boolean);
  for (const each of parts)
    for (const file of readdirSync(each)) {
      const from = path.join(each, file);
      if (file.endsWith('.png')) renameSync(from, path.join(out, file));
      else appendFileSync(path.join(out, file), readFileSync(from));
    }

  const files = readdirSync(out)
    .filter((file) => file.endsWith('.png'))
    .map((file) => path.join(out, file));
  const films = files.filter((file) => path.basename(file).startsWith('film-'));
  const rows = rowsOf(files);
  if (rows.length > 0) {
    const all = path.join(out, 'sheet.png');
    await sheet(rows, all);
    say(`the sheet: ${all}`);
  }
  for (const file of films) say(`movement:  ${file}`);
  const flashes = path.join(out, 'flashes.txt');
  if (existsSync(flashes)) say(`LOOK AT\n${readFileSync(flashes, 'utf8').trimEnd()}`);
  const seconds = Math.round((Date.now() - began) / 1000);
  const moves = new Set(films.map((file) => file.replace(/-\d+\.png$/, ''))).size;
  say(`${files.length - films.length} pictures and ${moves} movements in ${seconds} s`);
  if (failed.length > 0)
    throw new Error(
      `a state is at fault, or no test starts with the name asked for:\n${failed.join('\n')}`,
    );
}
