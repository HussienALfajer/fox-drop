import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readdirSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { after, describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';

import {
  changedDartPackages,
  chromiumFolders,
  chromiumInstalled,
  cut,
  dartInputs,
  dartSources,
  descendants,
  flutterVersionOf,
  formatDuration,
  inputsCover,
  hasPassed,
  inputsFingerprint,
  inTurn,
  killTree,
  passKey,
  pinnedFlutterBin,
  pinnedSdkPath,
  processAlive,
  pubspecDependencies,
  recordStepPass,
  releaseLock,
  removeIf,
  stepTable,
  takeLock,
  turboNote,
  waitForLock,
  waitForMachine,
  windowsProcessTable,
  withDependents,
} from './verify-support.mjs';
import { readsOf, tracked } from './outside-reads.mjs';

const scratch = mkdtempSync(path.join(os.tmpdir(), 'verify-support-test-'));
after(() => rmSync(scratch, { recursive: true, force: true }));
const verify = path.join(path.dirname(fileURLToPath(import.meta.url)), 'verify.mjs');

describe('waiting for the lock', () => {
  const clock = () => {
    let now = 0;
    return { now: () => now, sleep: async (ms) => void (now += ms) };
  };

  it('takes it once the holder releases it, telling each holder once', async () => {
    const answers = [
      { taken: false, holder: { pid: 1 } },
      { taken: false, holder: { pid: 1 } },
      { taken: false, holder: { pid: 2 } },
      { taken: true },
    ];
    const told = [];
    const lock = await waitForLock('x', {
      take: () => answers.shift(),
      onWait: (holder) => told.push(holder.pid),
      ...clock(),
    });
    assert.deepEqual(lock, { taken: true });
    assert.deepEqual(told, [1, 2]);
  });

  it('gives up after the limit, and at once without waiting', async () => {
    const busy = () => ({ taken: false, holder: { pid: 1 } });
    const time = clock();
    assert.equal((await waitForLock('x', { take: busy, limitMs: 10_000, ...time })).taken, false);
    assert.equal(time.now(), 10_000);
    let tries = 0;
    await waitForLock('x', { take: () => (tries++, busy()), wait: false, ...clock() });
    assert.equal(tries, 1);
  });
});

describe("this computer's turn", () => {
  const held = (name) => {
    const file = path.join(scratch, name, 'lock');
    mkdirSync(path.dirname(file));
    takeLock(file, { command: 'other: check' }); // held by this test, a live process
    return file;
  };

  it('is taken in a folder it makes, and is not waited for by a check inside the check', async () => {
    const file = path.join(scratch, 'turn', 'new', 'lock');
    const env = {};
    assert.equal(await waitForMachine({ file, env, command: 'mine' }), 'turn');
    const { pid, command, started } = JSON.parse(readFileSync(file, 'utf8'));
    assert.deepEqual([pid, command], [process.pid, 'mine']);
    assert.ok(Date.parse(started) <= Date.now());
    assert.equal(await waitForMachine({ file, env }), 'none');
  });

  it('says who holds it, and is late after the limit and at once without waiting', async () => {
    const file = held('late');
    const told = [];
    const options = { file, everyMs: 10, onWait: (holder) => told.push(holder.command) };
    const env = {};
    assert.equal(await waitForMachine({ ...options, env, limitMs: 50 }), 'late');
    assert.deepEqual(told, ['other: check']);
    assert.equal(await waitForMachine({ ...options, env: {}, wait: false }), 'late');
    // It runs anyway, so a check that it starts does not wait a second time.
    assert.equal(await waitForMachine({ ...options, env }), 'none');
  });

  it('is no matter in CI, nor when its folder cannot be written', async () => {
    const file = held('ci');
    assert.equal(await waitForMachine({ file, env: { CI: 'true' } }), 'none');
    assert.equal(await waitForMachine({ file: path.join(file, 'x', 'lock'), env: {} }), 'none');
  });

  it('ends with the work it was taken for, also when that fails', async () => {
    const file = path.join(scratch, 'in-turn', 'lock');
    const env = {};
    const holder = () => existsSync(file) && JSON.parse(readFileSync(file, 'utf8')).command;
    for (let turn = 0; turn < 2; turn += 1)
      assert.equal(await inTurn({ file, env, command: 'mine' }, holder), 'mine');
    const fails = async () => {
      throw new Error('broken');
    };
    await assert.rejects(inTurn({ file, env, command: 'mine' }, fails), /broken/);
    assert.equal(holder(), false);
  });

  it("leaves another's turn alone after its own work was late", async () => {
    const file = held('late-work');
    await inTurn({ file, env: {}, limitMs: 20, everyMs: 10 }, () => {});
    assert.equal(JSON.parse(readFileSync(file, 'utf8')).command, 'other: check');
  });

  it('does not end the turn of the check it runs inside', async () => {
    const file = path.join(scratch, 'inside', 'lock');
    const env = {};
    await inTurn({ file, env, command: 'outer' }, async () => {
      await inTurn({ file, env, command: 'inner' }, () => {});
      assert.equal(JSON.parse(readFileSync(file, 'utf8')).command, 'outer');
    });
    assert.equal(existsSync(file), false);
  });
});

describe('the processes a dead run left', () => {
  it('finds what its steps started, through a parent that is gone, and nothing older', () => {
    const table = [
      { pid: 10, ppid: 1, created: 1000 }, // verify's step, still alive
      { pid: 11, ppid: 10, created: 1001 },
      { pid: 21, ppid: 20, created: 1002 }, // the step 20 is gone; its child is not
      { pid: 22, ppid: 21, created: 1003 },
      { pid: 30, ppid: 20, created: 500 }, // an older process that reuses a parent id
      { pid: 40, ppid: 1, created: 1004 }, // someone else's
    ];
    assert.deepEqual(descendants(table, [10, 20], 900, 5000).sort(), [10, 11, 21, 22]);
  });

  it('never takes a process of another run whose id was reused', () => {
    // The run: started at 1000, last seen alive at 2000; its steps 10 and 20 are gone.
    const table = [
      { pid: 21, ppid: 10, created: 1500 }, // the run's: a child of its step 10
      { pid: 20, ppid: 1, created: 2500 }, // another process now has step 20's id
      { pid: 23, ppid: 20, created: 2600 }, // and its child
      { pid: 31, ppid: 21, created: 1200 }, // older than 21: it names an earlier owner of the id
      { pid: 41, ppid: 10, created: 3000 }, // started after the run ended, naming its step
      { pid: 22, ppid: 21, created: 3100 }, // started by the run's 21 after the run ended: still the run's
    ];
    assert.deepEqual(descendants(table, [10, 20], 1000, 2000).sort(), [21, 22]);
  });

  it('reads the Windows process table', { skip: process.platform !== 'win32' }, () => {
    const me = windowsProcessTable().find((each) => each.pid === process.pid);
    assert.equal(me.ppid, process.ppid);
    assert.ok(Math.abs(me.created - (Date.now() - process.uptime() * 1000)) < 5000);
  });
});

describe('ending a process tree', () => {
  it('ends a shell and the process it started', async () => {
    const file = path.join(scratch, 'grandchild.pid');
    const script = `require('fs').writeFileSync(${JSON.stringify(file)}, String(process.pid)); setInterval(() => {}, 1000);`;
    const shell = spawn(`"${process.execPath}" -e "${script.replaceAll('"', '\\"')}"`, {
      shell: true,
      detached: process.platform !== 'win32',
      stdio: 'ignore',
    });
    while (!existsSync(file)) await new Promise((resolve) => setTimeout(resolve, 50));
    await new Promise((resolve) => setTimeout(resolve, 100));
    const grandchild = Number(readFileSync(file, 'utf8'));
    assert.ok(processAlive(grandchild));
    killTree(shell.pid);
    for (let i = 0; i < 50 && processAlive(grandchild); i++)
      await new Promise((resolve) => setTimeout(resolve, 100));
    assert.ok(!processAlive(grandchild));
  });
});

describe('the record of the steps that passed', () => {
  const repo = path.join(scratch, 'inputs');
  const git = (...args) => assert.equal(spawnSync('git', args, { cwd: repo }).status, 0);
  mkdirSync(path.join(repo, 'a'), { recursive: true });
  git('init', '--quiet');
  writeFileSync(path.join(repo, 'a', 'one.ts'), 'one');
  writeFileSync(path.join(repo, 'b.ts'), 'b');
  writeFileSync(path.join(repo, '.gitignore'), 'ignored/\n');
  git('add', '.');
  const print = () => inputsFingerprint(repo, ['a'], { ignoredDirs: ['ignored'] });

  it('changes with a tracked, untracked or ignored input, not with a file outside', () => {
    const first = print();
    assert.equal(print(), first);
    writeFileSync(path.join(repo, 'b.ts'), 'b changed');
    assert.equal(print(), first, 'outside the inputs');
    writeFileSync(path.join(repo, 'a', 'one.ts'), 'one changed');
    const edited = print();
    assert.notEqual(edited, first, 'an edit, not staged');
    writeFileSync(path.join(repo, 'a', 'new.ts'), 'new');
    const added = print();
    assert.notEqual(added, edited, 'an untracked file');
    mkdirSync(path.join(repo, 'ignored'));
    writeFileSync(path.join(repo, 'ignored', 'font.ttf'), 'font');
    assert.notEqual(print(), added, 'an ignored folder the check reads');
    rmSync(path.join(repo, 'a', 'one.ts'));
    assert.notEqual(print(), added, 'a deleted file');
  });

  it('remembers a pass by its key', () => {
    const file = path.join(scratch, 'passes.json');
    const key = passKey({ name: 'Server tests', inputs: 'abc' });
    assert.equal(hasPassed(file, key), false);
    recordStepPass(file, key);
    assert.equal(hasPassed(file, key), true);
    assert.equal(hasPassed(file, passKey({ name: 'Server tests', inputs: 'abd' })), false);
  });
});

describe('the output of a run', () => {
  it('writes durations people read', () => {
    assert.equal(formatDuration(420), '0.4 s');
    assert.equal(formatDuration(42_000), '42 s');
    assert.equal(formatDuration(185_000), '3 min 05 s');
  });

  it('tables every step with its result and time', () => {
    const table = stepTable(
      [
        { name: 'Prettier', result: 'passed', ms: 1200 },
        { name: 'Server tests', result: 'unchanged', ms: 300 },
        { name: 'Dart: no change it can break', result: 'skipped' },
      ],
      61_000,
    ).split('\n');
    assert.equal(table.length, 5);
    assert.match(table[1], /passed\s+1\.2 s {2}Prettier$/);
    assert.match(table[2], /unchanged\s+0\.3 s {2}Server tests$/);
    assert.match(table[3], /skipped\s+ {2}Dart: no change it can break$/);
    assert.match(table[4], /1 min 01 s {2}wall time$/);
  });

  it('cuts a long failing output to its failures and its end', () => {
    const lines = Array.from({ length: 500 }, (_, i) => `line ${i}`);
    lines[100] = ' FAIL  src/geo.test.ts > the fee';
    lines[300] = 'Tests  0 failed';
    lines[200] = '  ok 27 [chromium] › refuses an image smaller than 1200×500';
    lines[220] = 'admin:test:e2e:   ok 234 [chromium] › orders › lists the orders (774ms)';
    lines[250] = ' × src/fee.test.ts > rounds down';
    const text = cut(lines.join('\n'), 'run/05.log');
    assert.match(text, /^\[… 97 lines …\]\nline 97\nline 98\nline 99\n FAIL {2}src\/geo\.test\.ts/);
    assert.match(text, /line 112\n\[… /);
    assert.doesNotMatch(text, /Tests {2}0 failed/);
    assert.doesNotMatch(text, /1200×500/);
    assert.doesNotMatch(text, /lists the orders/);
    assert.match(text, / × src\/fee\.test\.ts > rounds down/);
    assert.match(text, /line 499\n\[cut from 500 lines; the whole output is in run\/05\.log\]$/);
    assert.equal(cut('short\noutput', 'x'), 'short\noutput');
  });
});

describe("the web apps' Chromium", () => {
  const browsers = {
    browsers: [
      { name: 'chromium', revision: '1248' },
      { name: 'chromium-headless-shell', revision: '1248' },
      { name: 'ffmpeg', revision: '1013' },
      { name: 'winldd', revision: '1007' },
    ],
  };

  it('names the folders the install fills', () => {
    assert.deepEqual(chromiumFolders(browsers, 'linux'), [
      'chromium-1248',
      'chromium_headless_shell-1248',
      'ffmpeg-1013',
    ]);
    assert.deepEqual(chromiumFolders(browsers, 'win32').at(-1), 'winldd-1007');
  });

  it('is installed only when every folder is complete', () => {
    const cache = path.join(scratch, 'ms-playwright');
    const env = { PLAYWRIGHT_BROWSERS_PATH: cache };
    const admin = path.join(process.cwd(), 'apps', 'admin');
    assert.equal(chromiumInstalled([admin], { env }), false);
    assert.equal(chromiumInstalled([path.join(scratch, 'no-package')], { env }), false);
  });
});

describe('the Dart workspace', () => {
  it("reads a pubspec's dependencies and dev dependencies, not its other sections", () => {
    const pubspec = [
      'name: core_auth',
      'environment:',
      '  sdk: ^3.9.0',
      'dependencies:',
      '  core_api:',
      '  flutter:',
      '    sdk: flutter',
      'dev_dependencies:',
      '  lints: any',
      'flutter:',
      '  uses-material-design: true',
    ].join('\r\n');
    assert.deepEqual(pubspecDependencies(pubspec), ['core_api', 'flutter', 'lints']);
  });

  it('adds every package that depends on a named one, directly or not', () => {
    const workspace = [
      { name: 'core_api', dependencies: [] },
      { name: 'core_auth', dependencies: ['core_api', 'flutter'] },
      { name: 'customer', dependencies: ['core_auth'] },
      { name: 'core_time', dependencies: [] },
    ];
    assert.deepEqual([...withDependents(workspace, ['core_api'])].sort(), [
      'core_api',
      'core_auth',
      'customer',
    ]);
    assert.deepEqual([...withDependents(workspace, ['core_time'])], ['core_time']);
  });

  it('finds the packages a changed file is in', () => {
    const workspace = [
      { name: 'core_auth', dir: 'packages/core_auth' },
      { name: 'customer', dir: 'apps/customer' },
    ];
    assert.deepEqual(
      changedDartPackages(workspace, ['packages/core_auth/lib/core_auth.dart', 'apps/server/a.ts']),
      ['core_auth'],
    );
    // A folder that only starts with a package's name is not in it.
    assert.deepEqual(changedDartPackages(workspace, ['packages/core_auth_x/a.dart']), []);
  });
});

describe("the Dart part's inputs", () => {
  const workspace = /^workspace:\n((?: {2}- .+\n)+)/m
    .exec(readFileSync('pubspec.yaml', 'utf8').replaceAll('\r\n', '\n'))[1]
    .split('\n')
    .filter(Boolean)
    .map((line) => ({ dir: line.replace(/^ {2}- /, '').trim() }));

  it('cover every path outside its package that a Dart file names', () => {
    assert.ok(workspace.length > 5, 'the root pubspec lists the workspace');
    const inputs = dartInputs(workspace);
    const missing = [];
    for (const { dir } of workspace)
      for (const file of tracked.filter(
        (each) => each.startsWith(`${dir}/`) && each.endsWith('.dart'),
      ))
        for (const outside of readsOf(file, dir))
          if (!inputsCover(inputs, outside)) missing.push(`${outside} (${file})`);
    assert.deepEqual(missing.sort(), []);
  });

  it('cover the packages and the root files, not the web apps', () => {
    const inputs = dartInputs(workspace);
    assert.ok(inputsCover(inputs, 'packages/core_auth/lib/core_auth.dart'));
    assert.ok(!inputsCover(inputs, 'apps/admin/src/App.tsx'));
    assert.ok(inputsCover(inputs, 'pubspec.lock'));
  });

  it('are formatted by the folders that hold sources, never what a build leaves', () => {
    const files = [
      'apps/customer/lib/main.dart',
      'apps/customer/lib/src/app.dart',
      'apps/customer/test/a_test.dart',
      'apps/customer/tool.dart',
      'packages/core_ui/lib/core_ui.dart',
      'packages/core_ui/widgetbook/lib/main.dart',
      'packages/other/lib/other.dart',
      'scripts/x.dart',
    ];
    const dirs = ['apps/customer', 'packages/core_ui', 'packages/core_ui/widgetbook'];
    assert.deepEqual(dartSources(dirs, files), [
      'apps/customer/lib',
      'apps/customer/test',
      'apps/customer/tool.dart',
      'packages/core_ui/lib',
      'packages/core_ui/widgetbook/lib',
    ]);
    // Every Dart file of the workspace is in one of them, and Windows takes the whole line.
    const all = dartSources(
      workspace.map((each) => each.dir),
      tracked.filter((file) => file.endsWith('.dart')),
    );
    const left = tracked.filter(
      (file) =>
        file.endsWith('.dart') &&
        workspace.some((each) => file.startsWith(`${each.dir}/`)) &&
        !all.some((each) => file === each || file.startsWith(`${each}/`)),
    );
    assert.deepEqual(left, []);
    assert.ok(all.join(' ').length < 7000);
  });

  it("key a pass on the pinned Flutter's version, read from its own record", () => {
    const bin = path.join(scratch, 'versioned-flutter', 'bin');
    mkdirSync(path.join(bin, 'cache'), { recursive: true });
    assert.equal(flutterVersionOf(bin), null);
    writeFileSync(
      path.join(bin, 'cache', 'flutter.version.json'),
      JSON.stringify({ frameworkVersion: '3.47.9' }),
    );
    assert.equal(flutterVersionOf(bin), '3.47.9');
    assert.equal(flutterVersionOf(null), null);
  });
});

describe("Turborepo's summary", () => {
  it('says how many tasks came from the cache', () => {
    assert.equal(
      turboNote(' Tasks:    8 successful, 8 total\nCached:    6 cached, 8 total\n'),
      ' (6 of 8 tasks replayed from the cache)',
    );
    assert.equal(turboNote('no summary'), '');
  });
});

describe('the pinned Dart SDK', () => {
  it('comes before Flutter on PATH when it exists', () => {
    const bin = path.join(scratch, 'flutter', 'bin');
    mkdirSync(bin, { recursive: true });
    assert.deepEqual(pinnedSdkPath(bin), [bin]);
    const dart = path.join(bin, 'cache', 'dart-sdk', 'bin');
    mkdirSync(dart, { recursive: true });
    assert.deepEqual(pinnedSdkPath(bin), [dart, bin]);
    assert.deepEqual(pinnedSdkPath(null), []);
  });
});

describe('the lock of one check at a time', () => {
  it('lets one process hold it and tells the next who does', () => {
    const file = path.join(scratch, 'one.lock');
    assert.deepEqual(takeLock(file, { pid: 101, command: '--changed', isAlive: () => true }), {
      taken: true,
    });
    const second = takeLock(file, { pid: 202, isAlive: () => true });
    assert.equal(second.taken, false);
    assert.equal(second.holder.pid, 101);
    assert.equal(second.holder.command, '--changed');
  });

  it('takes over a lock whose process is gone', () => {
    const file = path.join(scratch, 'stale.lock');
    takeLock(file, { pid: 101, isAlive: () => true });
    assert.deepEqual(takeLock(file, { pid: 202, isAlive: (pid) => pid !== 101 }), { taken: true });
  });

  it('takes over a lock older than any check, whose process id may have been reused', () => {
    const file = path.join(scratch, 'old.lock');
    const start = Date.parse('2026-11-21T08:00:00Z');
    takeLock(file, { pid: 101, isAlive: () => true, now: start });
    const hour = 60 * 60 * 1000;
    const next = { pid: 202, isAlive: () => true, uptimeMs: 24 * hour };
    assert.equal(takeLock(file, { ...next, now: start + hour }).taken, false);
    assert.equal(takeLock(file, { ...next, now: start + 4 * hour }).taken, true);
  });

  it('takes over a lock from before the computer started, whoever has its process id now', () => {
    const file = path.join(scratch, 'restarted.lock');
    const start = Date.parse('2026-11-21T08:00:00Z');
    const minute = 60 * 1000;
    takeLock(file, { pid: 101, isAlive: () => true, now: start });
    const next = { pid: 202, isAlive: () => true, now: start + 10 * minute };
    assert.equal(takeLock(file, { ...next, uptimeMs: 11 * minute }).taken, false);
    assert.equal(takeLock(file, { ...next, uptimeMs: 5 * minute }).taken, true);
  });

  it('is released only by the process that holds it', () => {
    const file = path.join(scratch, 'release.lock');
    takeLock(file, { pid: 101, isAlive: () => true });
    releaseLock(file, 202);
    assert.ok(existsSync(file));
    releaseLock(file, 101);
    assert.ok(!existsSync(file));
  });

  it('is removed only when it is still the one checked, with no gap', () => {
    const file = path.join(scratch, 'atomic.lock');
    writeFileSync(file, 'stale');
    // Two checks saw the same stale lock; the first removes it and takes its own.
    assert.equal(
      removeIf(file, (text) => text === 'stale'),
      true,
    );
    writeFileSync(file, 'fresh');
    // The second must not remove the fresh one: it is put back.
    assert.equal(
      removeIf(file, (text) => text === 'stale'),
      false,
    );
    assert.equal(readFileSync(file, 'utf8'), 'fresh');
    assert.equal(
      removeIf(path.join(scratch, 'none.lock'), () => true),
      false,
    );
    assert.deepEqual(
      readdirSync(scratch).filter((name) => name.includes('.removing')),
      [],
    );
  });

  it('makes verify.mjs --no-wait say it is busy, exit 3, and leave the lock and the running check’s state alone', () => {
    const repo = path.join(scratch, 'repo');
    mkdirSync(repo);
    assert.equal(spawnSync('git', ['init', '--quiet'], { cwd: repo }).status, 0);
    const lock = path.join(repo, '.git', 'verify.lock');
    const state = path.join(repo, '.git', 'verify-steps.json');
    takeLock(lock, { command: 'format' }); // held by this test, a live process
    writeFileSync(state, JSON.stringify({ pid: process.pid, steps: [1234] }));
    const env = { ...process.env };
    delete env.CI;
    const result = spawnSync(process.execPath, [verify, 'format', '--no-wait'], {
      cwd: repo,
      encoding: 'utf8',
      env,
    });
    assert.equal(result.status, 3);
    assert.match(result.stderr, /another check is running in this folder .*verify\.mjs format/);
    assert.ok(existsSync(lock));
    assert.ok(existsSync(state), "the running check's state file");
    releaseLock(lock);
  });

  it('makes verify.mjs wait for the lock, saying who holds it, then run', async () => {
    const repo = path.join(scratch, 'waits');
    mkdirSync(repo);
    assert.equal(spawnSync('git', ['init', '--quiet'], { cwd: repo }).status, 0);
    const lock = path.join(repo, '.git', 'verify.lock');
    takeLock(lock, { command: 'format' });
    const child = spawn(process.execPath, [verify, 'contract'], { cwd: repo });
    let stderr = '';
    child.stderr.on('data', (data) => (stderr += data));
    await new Promise((resolve) => setTimeout(resolve, 1500));
    assert.match(
      stderr,
      /waiting for another check in this folder to end \(process \d+, `verify\.mjs format`/,
    );
    releaseLock(lock);
    const status = await new Promise((resolve) => child.on('close', resolve));
    // It took the lock and ran: the contract fails in an empty repository, it is not busy.
    assert.equal(status, 1);
    assert.ok(!existsSync(lock));
  });

  it('is released when verify.mjs exits, on a failure too', () => {
    const repo = path.join(scratch, 'released');
    mkdirSync(repo);
    assert.equal(spawnSync('git', ['init', '--quiet'], { cwd: repo }).status, 0);
    const result = spawnSync(process.execPath, [verify, 'nonsense'], {
      cwd: repo,
      encoding: 'utf8',
    });
    assert.equal(result.status, 1);
    assert.match(result.stderr, /unknown argument nonsense/);
    assert.ok(!existsSync(path.join(repo, '.git', 'verify.lock')));
  });
});

describe('the pinned Flutter', () => {
  const sdk = (root) => {
    const bin = path.join(root, '.fvm', 'flutter_sdk', 'bin');
    mkdirSync(bin, { recursive: true });
    writeFileSync(path.join(bin, 'flutter'), '');
    return bin;
  };

  it("uses this checkout's link, else the main checkout's in a worktree", () => {
    const main = path.join(scratch, 'main');
    const worktree = path.join(main, '.claude', 'worktrees', 'w');
    mkdirSync(worktree, { recursive: true });
    const commonDir = () => path.join(main, '.git');
    assert.equal(pinnedFlutterBin(worktree, commonDir), null);
    const mainBin = sdk(main);
    assert.equal(pinnedFlutterBin(worktree, commonDir), mainBin);
    assert.equal(
      pinnedFlutterBin(worktree, () => null),
      null,
    );
    const ownBin = sdk(worktree);
    assert.equal(
      pinnedFlutterBin(worktree, () => assert.fail('git is asked only without a link')),
      ownBin,
    );
  });
});
