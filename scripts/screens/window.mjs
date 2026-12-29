// The customer app in a window of this computer (Windows), for whoever tries a
// screen without a phone: made-up answers, and each edit is on it in about a
// second.
//
// The app has no `windows/` folder of its own, so it runs inside a small app
// that is written here, outside the repository: the customer app, its assets and
// apps/customer/test/window.dart. Firebase is left out of that one's build, since
// its Windows part first downloads an SDK of hundreds of megabytes.
import { spawn, spawnSync } from 'node:child_process';
import {
  cpSync,
  existsSync,
  mkdirSync,
  readFileSync,
  readdirSync,
  rmSync,
  watch,
  writeFileSync,
} from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

import { answers, session } from '../smoothness/answers.mjs';
import { answerServer } from '../smoothness/server.mjs';

const NAME = 'customer_window';
/** Always the same, since the address is built into the app. */
const PORT = 13100;
/** A phone of 390 × 844 with the window's own frame. */
const SIZE = [406, 883];
const FIREBASE = ['firebase_app_check', 'firebase_core'];

/** A package's pubspec without its Windows plugin. */
export const withoutWindows = (pubspec) =>
  pubspec.replace(/^( +)windows:[^\n]*\n(?:\1 +[^\n]*\n)*/m, '');

/** The pubspec of the small app: the workspace's packages by their folders, the app's own assets. */
export function pubspecOf({ workspace, customer, folder }) {
  const members = [...workspace.matchAll(/^ {2}- ((?:apps|packages)\/\S+)$/gm)].map(([, at]) => at);
  const at = (name) => members.find((member) => member.endsWith(`/${name}`));
  const packages = members.filter((member) => /^packages\/\w+$/.test(member));
  const assets = customer
    .slice(customer.indexOf('\nflutter:') + 1)
    .replace(/^ *default-flavor.*\n/m, '');
  const compiler = /^ *vector_graphics_compiler: .*$/m.exec(customer)[0].trim();
  const entries = (list) =>
    list.map(([name, where]) => `  ${name}:\n    path: ${where}`).join('\n');
  return `name: ${NAME}
publish_to: none
environment:
${/^ {2}sdk: .*$/m.exec(customer)[0]}
dependencies:
  flutter:
    sdk: flutter
  customer:
    path: ${folder}/${at('customer')}
dev_dependencies:
  ${compiler}
dependency_overrides:
  flutter_test:
    sdk: flutter
${entries([
  ...packages.map((member) => [path.posix.basename(member), `${folder}/${member}`]),
  ...FIREBASE.map((name) => [name, `without_windows/${name}`]),
])}
${assets}`;
}

/** Writes the small app, new or over the one that is there. */
function prepare({ root, folder, flutter }) {
  const run = (words) => {
    const { status, stdout, stderr } = spawnSync(`"${flutter}" ${words}`, {
      cwd: folder,
      shell: true,
      encoding: 'utf8',
    });
    if (status !== 0) throw new Error(`flutter ${words}:\n${stdout}${stderr}`);
  };
  mkdirSync(folder, { recursive: true });
  if (!existsSync(path.join(folder, 'windows', 'runner', 'main.cpp')))
    run(`create --platforms=windows --project-name=${NAME} --no-pub .`);
  const main = path.join(folder, 'windows', 'runner', 'main.cpp');
  const sized = readFileSync(main, 'utf8')
    .replace(/origin\(.*?\)/, 'origin(40, 10)')
    .replace(/size\(.*?\)/, `size(${SIZE.join(', ')})`);
  if (sized !== readFileSync(main, 'utf8')) writeFileSync(main, sized);

  const app = path.join(root, 'apps', 'customer');
  const config = path.join(root, '.dart_tool', 'package_config.json');
  const { packages } = JSON.parse(readFileSync(config, 'utf8'));
  for (const name of FIREBASE) {
    const from = fileURLToPath(
      new URL(packages.find((each) => each.name === name).rootUri, pathToFileURL(config)),
    );
    const to = path.join(folder, 'without_windows', name);
    rmSync(to, { recursive: true, force: true });
    cpSync(from, to, { recursive: true });
    const pubspec = path.join(to, 'pubspec.yaml');
    writeFileSync(pubspec, withoutWindows(readFileSync(pubspec, 'utf8')));
  }
  rmSync(path.join(folder, 'assets'), { recursive: true, force: true });
  cpSync(path.join(app, 'assets'), path.join(folder, 'assets'), { recursive: true });
  const entry = pathToFileURL(path.join(app, 'test', 'window.dart')).href;
  writeFileSync(
    path.join(folder, 'lib', 'main.dart'),
    `import '${entry}' as window;\n\nFuture<void> main() => window.main();\n`,
  );

  const read = (file) => readFileSync(path.join(root, file), 'utf8');
  const pubspec = pubspecOf({
    workspace: read('pubspec.yaml'),
    customer: read('apps/customer/pubspec.yaml'),
    folder: root.replaceAll('\\', '/'),
  });
  // What was resolved last time, so that a start without a change asks for nothing.
  const lock = read('pubspec.lock');
  const kept = path.join(folder, 'resolved');
  if (existsSync(kept) && readFileSync(kept, 'utf8') === pubspec + lock) return;
  writeFileSync(path.join(folder, 'pubspec.yaml'), pubspec);
  writeFileSync(path.join(folder, 'pubspec.lock'), lock);
  run('pub get');
  writeFileSync(kept, pubspec + lock);
}

/** The folders whose edits are on the window at once. */
const sources = (root) => [
  path.join(root, 'apps', 'customer', 'lib'),
  ...readdirSync(path.join(root, 'packages'))
    .map((name) => path.join(root, 'packages', name, 'lib'))
    .filter(existsSync),
];

/** `inTurn` waits for this computer's turn, and holds it until the window is open. */
export async function openWindow({ root, home, flutter, args, say, inTurn }) {
  if (process.platform !== 'win32') throw new Error('the window is for Windows alone');
  const server = await answerServer({
    port: PORT,
    photos: args.find((arg) => arg.startsWith('--photos='))?.slice(9),
  }).catch((error) => {
    throw error.code === 'EADDRINUSE'
      ? new Error('a window is open already: close it first')
      : error;
  });
  server.answer([...session, ...answers()]);
  const url = `http://127.0.0.1:${PORT}`;
  const folder = path.join(home, 'window');
  const since = (from) => `${((Date.now() - from) / 1000).toFixed(1)} s`;
  const watchers = [];
  let ended;
  let opened = false;
  /** Builds and opens it, and leaves it to its watchers. */
  const open = async () => {
    const began = Date.now();
    // What a run that was killed left open: no server answers it, and its file cannot be built over.
    spawnSync('taskkill', ['/IM', `${NAME}.exe`, '/F'], { stdio: 'ignore' });
    prepare({ root, folder, flutter });
    say('building the window (about three minutes the first time, one after that)…');
    const words = [
      'run',
      '--no-pub',
      '--device-id=windows',
      `--dart-define=API_BASE_URL=${url}`,
      `--dart-define=MEDIA_BASE_URL=${url}/media`,
    ];
    const run = spawn(`"${flutter}" ${words.join(' ')}`, { cwd: folder, shell: true });
    ended = new Promise((done) => run.once('close', done));
    const isOpen = Promise.withResolvers();
    let [asked, again, afresh, timer] = [0, false, false, null];
    /** One reload at a time: an edit that comes during one waits for its end. */
    const reload = () => {
      if (asked) return (again = true);
      asked = Date.now();
      run.stdin.write('r');
    };
    const reloaded = (how) => {
      say(`${how} in ${since(asked)}`);
      asked = 0;
      if (again) reload();
      again = false;
    };
    const hear = (text) => {
      if (/^Flutter run key commands/m.test(text)) {
        opened = true;
        isOpen.resolve();
        say(`the window is open after ${since(began)}: close it to stop`);
        for (const source of sources(root))
          watchers.push(
            watch(source, { recursive: true }, (_, file) => {
              if (!file?.endsWith('.dart')) return;
              clearTimeout(timer);
              timer = setTimeout(reload, 300); // an edit writes its file more than once
            }),
          );
      }
      // An edit that cannot be put into the running app starts it again.
      if (/^Try performing a hot restart/m.test(text)) afresh = true;
      if (/^Reloaded \d+/m.test(text)) reloaded('reloaded');
      else if (/^Restarted application/m.test(text)) reloaded('started again');
      else if (/^Try again after fixing/m.test(text)) {
        if (afresh) run.stdin.write('R');
        else {
          say(text.trim());
          reloaded('refused');
        }
        afresh = false;
      } else if (/error|exception|══|failed/i.test(text)) say(text.trim());
    };
    for (const stream of [run.stdout, run.stderr]) stream.setEncoding('utf8').on('data', hear);
    await Promise.race([isOpen.promise, ended]);
  };
  try {
    await inTurn(open);
    await ended;
    if (!opened) throw new Error('it did not open: what Flutter says is above');
  } finally {
    for (const each of watchers) each.close();
    server.close();
  }
  say('the window is closed');
}
