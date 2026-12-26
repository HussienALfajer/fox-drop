#!/usr/bin/env node
// Runs FOX DROP on this machine with test data, the way someone would use it (the `verify`
// skill). It has its own Compose project, volumes, ports and environment file, so it touches
// neither the development data of `docker compose up` nor another project's containers.
//
//   node scripts/local-run.mjs up            start everything, create and sign in an owner
//                              [--no-docker] on GitHub's Macs (scripts/native-services.mjs)
//   node scripts/local-run.mjs cycle         one order through its whole cycle, over HTTP
//   node scripts/local-run.mjs status        what answers now
//   node scripts/local-run.mjs login         the panel's sign-in values, with a fresh TOTP code
//   node scripts/local-run.mjs codes         the last sign-in codes the portal and the apps asked for
//   node scripts/local-run.mjs on-duty       keep the demo captain online, so checkout is open
//   node scripts/local-run.mjs phone         the customer app on an Android emulator, in Azaz
//                              [--avd=<name>] another emulator than the last one it used
//                              [--ios]        on an iPhone simulator instead, on a Mac
//   node scripts/local-run.mjs flow <file>   the steps of a Maestro flow on the open phone
//                              [--ios] [--out=<folder for its pictures>]
//   node scripts/local-run.mjs shot [--ios]  a picture of the phone's screen
//   node scripts/local-run.mjs ui            the texts on that screen and where to tap them
//   node scripts/local-run.mjs down [--wipe] stop; --wipe also deletes this run's own data
//
// Everything it writes (logs, environment, the owner's test credentials) is in
// `<git dir>/local-run/`, never in the working tree.
import assert from 'node:assert/strict';
import { execFileSync, spawn, spawnSync } from 'node:child_process';
import { randomBytes, randomInt, randomUUID } from 'node:crypto';
import {
  existsSync,
  mkdirSync,
  openSync,
  readFileSync,
  renameSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import { createRequire } from 'node:module';
import http from 'node:http';
import net from 'node:net';
import path from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';
import { fileURLToPath, pathToFileURL } from 'node:url';

import { pinnedFlutterBin } from './verify-support.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const server = path.join(root, 'apps', 'server');
// Shared by every worktree, since the containers and ports are: `up` in one replaces another's.
const gitDir = execFileSync('git', ['rev-parse', '--path-format=absolute', '--git-common-dir'], {
  cwd: root,
  encoding: 'utf8',
}).trim();
const home = path.join(gitDir, 'local-run');
const envFile = path.join(home, 'env');
const stateFile = path.join(home, 'state.json');
const PROJECT = 'fox-drop-local';

// The usual port of each service, and the one this run uses instead.
const PORTS = {
  API_PORT: [3000, 13000],
  POSTGRES_PORT: [5432, 15442],
  VALKEY_PORT: [6379, 16389],
  CENTRIFUGO_PORT: [8000, 18000],
  STORAGE_PORT: [3900, 13900],
  STORAGE_ADMIN_PORT: [3903, 13903],
  IMGPROXY_PORT: [8088, 18088],
};
const API = `http://127.0.0.1:${PORTS.API_PORT[1]}`;
// The panel's and the portal's origins are fixed: the setup link and Centrifugo name them.
const WEB = { admin: 5173, 'merchant-portal': 5174 };

// Local addresses that stay: the web apps' own, and what this run does not start (OSRM, the maps).
const SAME_PORTS = new Set(['5173', '5174', '5001', '5002', '5003', '5004', '8089']);

const SERVICES = ['postgres', 'valkey', 'centrifugo', 'storage', 'imgproxy'];

/** The example environment with this run's ports in every local address. */
function localEnvironment(example) {
  const moved = new Map(Object.values(PORTS).map(([usual, ours]) => [String(usual), ours]));
  const lines = example
    .split(/\r?\n/)
    .filter((line) => /^\w+=/.test(line))
    .map((line) =>
      line.replace(/(127\.0\.0\.1|localhost|10\.0\.2\.2):(\d+)/g, (all, host, port) => {
        // A new address must be moved here too, or this run would use the development service.
        assert.ok(moved.has(port) || SAME_PORTS.has(port), `add ${all} to PORTS: ${line}`);
        return `${host}:${moved.get(port) ?? port}`;
      }),
    );
  for (const [name, [, ours]] of Object.entries(PORTS)) lines.push(`${name}=${ours}`);
  return `${lines.join('\n')}\n`;
}

const say = (text) => process.stdout.write(`${text}\n`);
const readState = () =>
  existsSync(stateFile) ? JSON.parse(readFileSync(stateFile, 'utf8')) : { processes: {} };
function saveState(state) {
  writeFileSync(`${stateFile}.new`, JSON.stringify(state, null, 2), { mode: 0o600 });
  renameSync(`${stateFile}.new`, stateFile);
}

function run(command, args, options = {}) {
  const result = spawnSync(command, args, { cwd: root, encoding: 'utf8', ...options });
  if (result.status !== 0)
    throw new Error(
      `${command} ${args.join(' ')} failed:\n${`${result.stdout ?? ''}${result.stderr ?? ''}${result.error ?? ''}`.slice(-3000)}`,
    );
  return result.stdout;
}
// The shell's own variables win over --env-file in Compose, so ours are set there too.
const environment = () => ({
  ...process.env,
  ...Object.fromEntries(
    readFileSync(envFile, 'utf8')
      .split('\n')
      .filter(Boolean)
      .map((line) => [line.slice(0, line.indexOf('=')), line.slice(line.indexOf('=') + 1)]),
  ),
});
const compose = (args, options) =>
  run('docker', ['compose', '--project-name', PROJECT, '--env-file', envFile, ...args], {
    env: environment(),
    ...options,
  });
// A server command, as its package.json script runs it, with this run's environment.
const serverCommand = (file, args = []) =>
  run(process.execPath, [path.join(server, 'dist', file), ...args], {
    cwd: server,
    env: environment(),
  });

const listening = (port) =>
  new Promise((resolve) => {
    const socket = net.connect({ port, host: 'localhost' });
    socket.setTimeout(1000, () => resolve(false) ?? socket.destroy());
    socket.once('connect', () => resolve(true) ?? socket.destroy());
    socket.once('error', () => resolve(false));
  });

/** The names of the recorded processes that still run, a reused process number excepted. */
function running({ processes }) {
  const entries = Object.entries(processes);
  if (entries.length === 0) return new Set();
  const pids = entries.map(([, { pid }]) => Number(pid));
  const filter = pids.map((pid) => `ProcessId=${pid}`).join(' OR ');
  const query = `Get-CimInstance Win32_Process -ErrorAction Stop -Filter '${filter}' | ForEach-Object { "$($_.ProcessId) $($_.CommandLine)" }`;
  const [command, args] =
    process.platform === 'win32'
      ? ['powershell', ['-NoProfile', '-Command', query]]
      : ['ps', ['-o', 'pid=,args=', '-p', pids.join(',')]];
  const result = spawnSync(command, args, { encoding: 'utf8' });
  // A lookup that fails says nothing about the processes, so none may be forgotten. `ps` answers
  // 1 when it finds none.
  if (result.error || (process.platform === 'win32' && result.status !== 0))
    throw new Error(`cannot list the running processes: ${result.error ?? result.stderr}`);
  const lines = result.stdout.split(/\r?\n/).map((line) => line.trim());
  return new Set(
    entries
      .filter(([, { pid, file }]) =>
        lines.some((line) => line.startsWith(`${pid} `) && line.includes(file)),
      )
      .map(([name]) => name),
  );
}

function start(state, name, file, args, cwd, extra = {}) {
  const log = openSync(path.join(home, `${name}.log`), 'w');
  const child = spawn(process.execPath, [file, ...args], {
    cwd,
    env: { ...environment(), ...extra },
    detached: true,
    windowsHide: true,
    stdio: ['ignore', log, log],
  });
  child.unref();
  state.processes[name] = { pid: child.pid, file };
  saveState(state);
}

function stopProcesses(state, only) {
  const alive = running(state);
  for (const [name, { pid }] of Object.entries(state.processes)) {
    if (only && name !== only) continue;
    if (alive.has(name)) {
      process.kill(pid);
      say(`stopped ${name}`);
    }
    delete state.processes[name];
  }
  saveState(state);
}

async function until(what, check, seconds, log) {
  const end = Date.now() + seconds * 1000;
  while (Date.now() < end) {
    if (await check().catch(() => false)) return;
    await sleep(300);
  }
  const tail = log ? readFileSync(path.join(home, log), 'utf8').slice(-2500) : '';
  throw new Error(`${what} did not answer in ${seconds} s.\n${tail}`);
}
const answers = (url) => async () => (await fetch(url)).ok;

/** One API call. Throws with the answer when the status is not the expected one. */
async function call(method, url, { headers = {}, body, expect = 200, command = false } = {}) {
  const response = await fetch(`${API}${url}`, {
    method,
    headers: {
      ...headers,
      ...(command ? { 'idempotency-key': randomUUID() } : {}),
      ...(body === undefined ? {} : { 'content-type': 'application/json' }),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await response.text();
  if (response.status !== expect)
    throw new Error(`${method} ${url} answered ${response.status}, not ${expect}: ${text}`);
  return { json: text ? JSON.parse(text) : null, response };
}

async function totp(secret) {
  const file = createRequire(path.join(server, 'package.json')).resolve('otplib');
  const { generate } = await import(pathToFileURL(file).href);
  return generate({ secret });
}

/** A run stopped while it made the owner can leave an account whose password no one kept. */
function advise(error) {
  throw new Error(
    `${error.message}\nIf the test owner cannot sign in, start clean: node scripts/local-run.mjs down --wipe, then up.`,
  );
}

/** Signs the test owner in, unless the kept session still works. */
async function signInOwner(state) {
  const { owner } = state;
  const works =
    owner.cookie &&
    (await fetch(`${API}/v1/admin/auth/session`, { headers: { cookie: owner.cookie } })).ok;
  if (works) return;
  // A TOTP step works once, so the backup codes go first: `login` may just have used the step.
  const code = owner.backupCodes.shift() ?? (await totp(owner.secret));
  saveState(state); // before the call: a code the server took is never sent again
  const { response } = await call('POST', '/v1/admin/auth/sign-in', {
    body: { login: owner.login, password: owner.password, code },
  }).catch(advise);
  state.owner.cookie = response.headers.getSetCookie()[0].split(';')[0];
  saveState(state);
}

async function createOwner(state) {
  const login = 'owner@example.test';
  const printed = serverCommand('modules/identity/create-owner-command.js', ['--email', login]);
  const token = /#token=(\S+)/.exec(printed)?.[1];
  assert.ok(token, `no setup link in: ${printed}`);
  const { json: enrolment } = await call('POST', '/v1/admin/auth/setup/totp', { body: { token } });
  const password = `Test-${randomBytes(12).toString('base64url')}`;
  const { json } = await call('POST', '/v1/admin/auth/setup/complete', {
    body: { token, password, code: await totp(enrolment.secret) },
  });
  state.owner = { login, password, secret: enrolment.secret, backupCodes: json.backupCodes };
  saveState(state);
}

async function askForCode(party, phone, deviceId) {
  const log = path.join(home, 'api.log');
  const before = readFileSync(log, 'utf8').length;
  await call('POST', `/v1/${party}/auth/code`, { body: { phone, deviceId } });
  let code;
  await until(
    `the code of ${phone}`,
    async () => {
      const fresh = readFileSync(log, 'utf8').slice(before);
      code = fresh.split(`[development code sender] ${phone}: `)[1]?.slice(0, 6);
      return code !== undefined;
    },
    5,
  );
  return code;
}

/** A signed-in app: the kept session refreshed, or a new one (codes are limited per number). */
async function appSession(state, party, phone) {
  state.sessions ??= {};
  const kept = state.sessions[phone];
  let tokens;
  if (kept) {
    tokens = await call('POST', `/v1/${party}/auth/refresh`, {
      body: { refreshToken: kept.refreshToken },
    }).then(
      ({ json }) => json,
      () => undefined,
    );
  }
  // Not ready: signed in now, or by a run that stopped before the step after the sign-in.
  const ready = tokens !== undefined && kept.ready;
  if (!tokens) {
    const deviceId = randomUUID();
    const code = await askForCode(party, phone, deviceId);
    ({ json: tokens } = await call('POST', `/v1/${party}/auth/sign-in`, {
      body: { phone, deviceId, code },
    }));
  }
  state.sessions[phone] = { ...kept, ...tokens, ready };
  saveState(state);
  const headers = { authorization: `Bearer ${tokens.accessToken}` };
  if (!ready && party === 'merchant')
    // Named once per sign-in: a second name is refused (device_rename_not_allowed).
    await call('PUT', '/v1/merchant/auth/device', {
      headers,
      body: { name: 'جهاز التجربة', platform: 'android', appVersion: '1.0.0' },
    });
  else if (!ready && party === 'customer')
    // «أكمل بياناتك» (CU §5.3), which accepts the terms too: no order without it.
    await call('PUT', '/v1/customer/profile', {
      headers,
      body: {
        firstName: 'سامر',
        lastName: null,
        gender: 'male',
        birthday: null,
        acceptTerms: true,
      },
    });
  else if (!ready)
    await call('POST', `/v1/${party}/terms/accept`, { headers, body: { version: 1 } });
  state.sessions[phone].ready = true;
  saveState(state);
  return { headers, captainId: state.sessions[phone].captainId };
}

// The people of apps/server/src/seed/placeholder-seed.ts.
const RESTAURANT_OWNER = '+963900000001';
const CASHIER = '+963900000002';
const CAPTAIN = '+963900000003';
const RESTAURANT = { latitude: 36.5866, longitude: 37.0463 };
const HOME = { latitude: 36.59, longitude: 37.046 };

async function up(args) {
  mkdirSync(home, { recursive: true });
  const state = readState();
  stopProcesses(state);
  state.root = root;
  const taken = [];
  for (const port of [PORTS.API_PORT[1], ...Object.values(WEB)])
    if (await listening(port)) taken.push(port);
  assert.deepEqual(taken, [], `ports in use by another program: ${taken.join(', ')}`);

  writeFileSync(envFile, localEnvironment(readFileSync(path.join(root, '.env.example'), 'utf8')));
  say('building the server and starting the services…');
  const built = new Promise((resolve, reject) => {
    // Written over dist/ of this checkout, as `pnpm --filter @fox-drop/server build` does.
    const tsc = createRequire(path.join(server, 'package.json')).resolve('typescript/bin/tsc');
    let output = '';
    const child = spawn(process.execPath, [tsc, '-p', 'tsconfig.build.json'], { cwd: server });
    child.stdout.on('data', (chunk) => (output += chunk));
    child.stderr.on('data', (chunk) => (output += chunk));
    child.once('error', reject);
    child.once('close', (code) =>
      code === 0 ? resolve() : reject(new Error(`the server does not build:\n${output}`)),
    );
  });
  built.catch(() => {}); // awaited below, after Compose
  if (args.includes('--no-docker'))
    run(process.execPath, [path.join(root, 'scripts', 'native-services.mjs'), home], {
      env: environment(),
    });
  else compose(['up', '--detach', '--wait', ...SERVICES]);
  await built;
  serverCommand('database/migrate-command.js');
  serverCommand('storage/storage-setup-command.js');

  const main = path.join(server, 'dist', 'main.js');
  const port = { PORT: String(PORTS.API_PORT[1]) };
  start(state, 'api', main, [], server, { ...port, PROCESS_ROLE: 'api' });
  await until('the API', answers(`${API}/v1/admin/status`), 60, 'api.log');
  start(state, 'worker', main, [], server, { PROCESS_ROLE: 'worker' });
  start(state, 'dispatcher', main, [], server, { PROCESS_ROLE: 'dispatcher' });
  for (const app of Object.keys(WEB)) {
    const cwd = path.join(root, 'apps', app);
    const vite = path.join(cwd, 'node_modules', 'vite', 'bin', 'vite.js');
    start(state, app, vite, [], cwd);
  }
  await Promise.all(
    Object.entries(WEB).map(([app, webPort]) =>
      until(app, answers(`http://localhost:${webPort}/`), 60, `${app}.log`),
    ),
  );
  if (!state.owner) await createOwner(state).catch(advise);
  await signInOwner(state);

  // The demo restaurant opens 10:00 to 02:00; a run may come at any hour. Set once, so hours
  // someone enters later stay.
  if (!state.openAllDay) {
    const owner = await appSession(state, 'merchant', RESTAURANT_OWNER);
    await call('PUT', '/v1/merchant/restaurant/hours', {
      headers: owner.headers,
      body: {
        periods: [0, 1, 2, 3, 4, 5, 6].map((weekday) => ({ weekday, opensAt: 0, closesAt: 0 })),
      },
    });
    state.openAllDay = true;
    saveState(state);
  }
  assertRunning(state);
  say(`\nready. API ${API}/v1/   panel http://localhost:5173   portal http://localhost:5174`);
  say(`logs and state: ${home}`);
  say('panel sign-in: node scripts/local-run.mjs login');
}

const point = (where) => ({
  ...where,
  accuracyMetres: 10,
  recordedAt: new Date().toISOString(),
  simulated: false,
});
const lira = (minor) => [{ currency: 'TRY', amount: String(minor) }];

function assertOurs(state) {
  const started = Object.keys(state.processes).length > 0;
  assert.ok(started, 'nothing runs: start with `node scripts/local-run.mjs up`');
  assert.equal(state.root, root, `${state.root} is running, not this checkout: run \`up\` here`);
}

/** Every process of the last `up` still runs, on this checkout's code. */
function assertRunning(state) {
  assertOurs(state);
  const names = Object.keys(state.processes);
  const alive = running(state);
  for (const name of names)
    assert.ok(alive.has(name), `the ${name} stopped: see ${path.join(home, `${name}.log`)}`);
}

/**
 * The captain hands all their cash in at the desk, as they must every business day: cash kept past
 * the cutoff blocks them from going online.
 */
async function handIn(panel, captainId) {
  const { json: account } = await call('GET', `/v1/admin/cash-desk/captains/${captainId}`, {
    headers: panel,
  });
  const lines = account.currencies
    .filter(({ balance }) => BigInt(balance) > 0n)
    .map(({ currency, balance }) => ({ currency, amount: balance }));
  if (lines.length === 0) return lines;
  const { json: list } = await call('GET', '/v1/admin/cities', { headers: panel });
  const cityId = list.cities.find(({ code }) => code === 'AZ').id;
  const current = `/v1/admin/cash-desk/sessions/current?cityId=${cityId}`;
  const { json: desk } = await call('GET', current, { headers: panel });
  if (!desk.session)
    await call('POST', '/v1/admin/cash-desk/sessions', {
      headers: panel,
      body: { cityId, kind: 'office', floats: [{ currency: 'TRY', amount: '0' }] },
      expect: 201,
    });
  await call('POST', '/v1/admin/cash-desk/hand-ins', {
    headers: panel,
    body: { captainId, conversions: [], lines },
    command: true,
    expect: 201,
  });
  return lines;
}

/** Signs the demo captain in and puts them online beside the restaurant, their cash handed in. */
async function goOnline(state) {
  await signInOwner(state);
  const { headers, captainId } = await appSession(state, 'captain', CAPTAIN);
  await handIn({ cookie: state.owner.cookie }, captainId);
  await openAvailability(headers);
  await sendPosition(headers);
  return { headers, captainId };
}
const openAvailability = (headers) =>
  call('POST', '/v1/captain/availability/online', {
    headers,
    body: { appVersion: '1.0.0', simulatedLocation: false },
  });
const sendPosition = (headers) =>
  call('POST', '/v1/captain/location', { headers, body: { points: [point(RESTAURANT)] } });

const CAPTAIN_PROCESS = 'demo-captain';
/** Seconds between two positions: under half of `captain.gps_stale_alert_min` (2 minutes). */
const POSITION_EVERY = 45;

/** Puts the captain online and leaves a process behind that keeps their position fresh. */
async function onDuty() {
  const state = readState();
  assertOurs(state);
  stopProcesses(state, CAPTAIN_PROCESS); // before the sign-in: both would refresh one session
  assertRunning(state);
  await goOnline(state);
  start(state, CAPTAIN_PROCESS, fileURLToPath(import.meta.url), [KEEP_POSITION], root);
  say(`the demo captain is online beside the restaurant; a position goes out every`);
  say(`${POSITION_EVERY} s until \`cycle\`, \`up\` or \`down\``);
}

const KEEP_POSITION = 'keep-position';
async function keepPosition() {
  let headers;
  for (;;) {
    try {
      // A refused position signs in and goes online again: the access token is short-lived, and
      // the server takes a captain who lets three offers in a row expire offline.
      if (!headers) {
        ({ headers } = await appSession(readState(), 'captain', CAPTAIN));
        await openAvailability(headers);
      }
      await sendPosition(headers);
    } catch (error) {
      say(`${new Date().toISOString()} ${error.message}`);
      headers = undefined;
      await sleep(5000);
      continue;
    }
    await sleep(POSITION_EVERY * 1000);
  }
}

const APP_ID = 'com.foxdrop.customer.dev'; // the development flavour, the default one

/** A program of the Android SDK. */
function androidTool(...parts) {
  const { ANDROID_HOME, LOCALAPPDATA, HOME: user = '' } = process.env;
  const sdk = [
    ANDROID_HOME,
    LOCALAPPDATA && path.join(LOCALAPPDATA, 'Android', 'Sdk'),
    path.join(user, 'Library', 'Android', 'sdk'),
    path.join(user, 'Android', 'Sdk'),
  ].find((folder) => folder && existsSync(folder));
  assert.ok(sdk, 'no Android SDK found: set ANDROID_HOME');
  return path.join(sdk, ...parts) + (process.platform === 'win32' ? '.exe' : '');
}
const adb = (serial, args, options) =>
  run(androidTool('platform-tools', 'adb'), ['-s', serial, ...args], options);

/** The running emulators. A phone on the cable is never touched. */
function emulators() {
  const list = run(androidTool('platform-tools', 'adb'), ['devices']);
  return [...list.matchAll(/^(emulator-\d+)\s+device\s*$/gm)].map(([, serial]) => ({
    serial,
    avd: adb(serial, ['emu', 'avd', 'name']).split(/\r?\n/)[0].trim(),
  }));
}

// Not in the state file: `phone` runs beside `up`, `on-duty` and `cycle`, which write that one whole.
const avdFile = path.join(home, 'phone-avd');
const lastAvd = () => (existsSync(avdFile) ? readFileSync(avdFile, 'utf8') : undefined);

/** The emulator `phone` used last: other projects' emulators may run beside it. */
function currentPhone() {
  const avd = lastAvd();
  const found = emulators().find((each) => each.avd === avd);
  assert.ok(found, 'the emulator does not run: start with `node scripts/local-run.mjs phone`');
  return found.serial;
}

const option = (args, name) =>
  args.find((arg) => arg.startsWith(`--${name}=`))?.slice(name.length + 3);

/** Builds the customer app for the phone and gives back its folder. */
function buildApp(target) {
  const flutterBin = pinnedFlutterBin(root);
  assert.ok(flutterBin, 'the pinned Flutter is missing: run `fvm install` in the main checkout');
  const app = path.join(root, 'apps', 'customer');
  const windows = process.platform === 'win32';
  const flutter = path.join(flutterBin, windows ? 'flutter.bat' : 'flutter');
  const url = `--dart-define=API_BASE_URL=http://127.0.0.1:${PORTS.API_PORT[1]}`;
  const build = ['build', ...target, '--debug', url];
  say('building the customer app (minutes the first time)…');
  // A .bat file runs only through the shell, as one command line.
  if (windows) run(`"${flutter}" ${build.join(' ')}`, [], { cwd: app, shell: true });
  // Xcode builds for both kinds of Mac otherwise, and the simulator runs on this one alone.
  const FLUTTER_XCODE_ARCHS = process.arch === 'arm64' ? 'arm64' : 'x86_64';
  if (!windows) run(flutter, build, { cwd: app, env: { ...process.env, FLUTTER_XCODE_ARCHS } });
  return app;
}

const opened = (where) => {
  say(`the customer app is open on ${where}, in Azaz`);
  say('sign in with any mobile, then: node scripts/local-run.mjs codes');
  say('checkout needs a captain: node scripts/local-run.mjs on-duty');
};

const simctl = (...args) => run('xcrun', ['simctl', ...args]);

/** The iPhone simulators of this Mac. */
function iphones() {
  assert.equal(process.platform, 'darwin', 'an iPhone simulator runs only on a Mac');
  const { devices } = JSON.parse(simctl('list', 'devices', 'available', '--json'));
  return Object.values(devices)
    .flat()
    .filter(({ name }) => name.startsWith('iPhone'));
}
function openIphone() {
  const found = iphones().find(({ state }) => state === 'Booted');
  assert.ok(found, 'no iPhone runs: start with `node scripts/local-run.mjs phone --ios`');
  return found.udid;
}

function iphone() {
  const all = iphones();
  const { name, udid, state } = all.find((each) => each.state === 'Booted') ?? all[0];
  if (state !== 'Booted') {
    say(`starting the ${name}…`);
    simctl('boot', udid);
  }
  simctl('bootstatus', udid);
  const app = buildApp(['ios', '--simulator', '--flavor=development']);
  simctl('install', udid, path.join(app, 'build', 'ios', 'iphonesimulator', 'Runner.app'));
  simctl('location', udid, 'set', `${HOME.latitude},${HOME.longitude}`);
  simctl('launch', '--terminate-running-process', udid, APP_ID);
  opened(name);
}

async function phone(args) {
  assertRunning(readState());
  if (args.includes('--ios')) return iphone();
  const emulator = androidTool('emulator', 'emulator');
  const avds = run(emulator, ['-list-avds']).match(/^[\w.-]+$/gm) ?? [];
  const asked = option(args, 'avd');
  const avd = asked ?? lastAvd() ?? avds[0];
  assert.ok(avds.includes(avd), `no emulator «${avd}». There are: ${avds.join(', ') || 'none'}`);
  let serial = emulators().find((each) => each.avd === avd)?.serial;
  assert.ok(
    !serial || asked || avd === lastAvd(),
    `${avd} is already open, maybe for another project: \`--avd=${avd}\` uses it anyway`,
  );
  if (!serial) {
    say(`starting the emulator ${avd}…`);
    // Not among the recorded processes: `down` leaves the emulator open, as someone may use it.
    const noScreen = process.platform === 'linux' && !process.env.DISPLAY;
    const headless = noScreen ? ['-no-window', '-no-audio', '-gpu', 'swiftshader_indirect'] : [];
    spawn(emulator, ['-avd', avd, ...headless], { detached: true, stdio: 'ignore' }).unref();
    await until(
      'the emulator',
      async () => {
        serial = emulators().find((each) => each.avd === avd)?.serial;
        return serial && adb(serial, ['shell', 'getprop', 'sys.boot_completed']).trim() === '1';
      },
      240,
    );
    // A busy build machine makes Android call its own screens hung, over the app.
    if (noScreen) adb(serial, ['shell', 'settings', 'put', 'global', 'hide_error_dialogs', '1']);
  }
  writeFileSync(avdFile, avd);

  const port = PORTS.API_PORT[1];
  const arm = adb(serial, ['shell', 'getprop', 'ro.product.cpu.abi']).startsWith('arm64');
  const app = buildApp([
    'apk',
    `--target-platform=android-${arm ? 'arm64' : 'x64'}`,
    // Kotlin's incremental build fails when the pub cache is on another drive than the project.
    ...(process.platform === 'win32' ? ['--android-project-arg=kotlin.incremental=false'] : []),
  ]);
  const apk = path.join(app, 'build', 'app', 'outputs', 'flutter-apk', 'app-development-debug.apk');
  adb(serial, ['reverse', `tcp:${port}`, `tcp:${port}`]);
  adb(serial, ['install', '-r', apk]);
  adb(serial, ['emu', 'geo', 'fix', String(HOME.longitude), String(HOME.latitude)]);
  adb(serial, ['shell', 'am', 'force-stop', APP_ID]);
  adb(serial, ['shell', 'monkey', '-p', APP_ID, '-c', 'android.intent.category.LAUNCHER', '1']);
  opened(avd);
}

/**
 * Runs a Maestro flow (steps in YAML: tap, type, take a picture) on the open phone. The flow
 * reads the last sign-in code sent at `${CODES}`. Its pictures go to `--out=<folder>`.
 */
async function flow(args) {
  const file = args.find((arg) => !arg.startsWith('--'));
  assert.ok(file && existsSync(file), 'name the file of the flow');
  const out = path.resolve(option(args, 'out') ?? path.join(home, `flow-${Date.now()}`));
  const device = args.includes('--ios') ? openIphone() : currentPhone();
  const codesServer = http.createServer((_, response) =>
    response.end(sentCodes().at(-1)?.split(': ')[1]),
  );
  await new Promise((resolve) => codesServer.listen(0, '127.0.0.1', resolve));
  const at = `CODES=http://127.0.0.1:${codesServer.address().port}`;
  const steps = ['--device', device, 'test', '--test-output-dir', out, '-e', at, file];
  // Windows has a .bat file, which runs only through the shell, as one command line.
  const maestro =
    process.platform === 'win32'
      ? spawn(`maestro ${steps.map((step) => `"${step}"`).join(' ')}`, [], {
          stdio: 'inherit',
          shell: true,
        })
      : spawn('maestro', steps, { stdio: 'inherit' });
  const status = await new Promise((resolve, reject) => {
    maestro.once('error', reject);
    maestro.once('close', resolve);
  }).finally(() => codesServer.close());
  say(`pictures: ${out}`);
  assert.equal(status, 0, 'the flow stopped before its end: its last picture shows where');
}

function shot(args) {
  const file = path.join(option(args, 'out') ?? home, `phone-${Date.now()}.png`);
  if (args.includes('--ios')) {
    simctl('io', openIphone(), 'screenshot', file);
    return say(file);
  }
  const png = adb(currentPhone(), ['exec-out', 'screencap', '-p'], {
    encoding: 'buffer',
    maxBuffer: 64 * 1024 * 1024,
  });
  writeFileSync(file, png);
  say(file);
}

/** The labels of an Android window dump, with the middle of each, for `adb shell input tap`. */
function labels(xml) {
  return [...xml.matchAll(/<node [^>]*>/g)].flatMap(([node]) => {
    const value = (name) => new RegExp(` ${name}="([^"]*)"`).exec(node)?.[1] ?? '';
    const text = value('text') || value('content-desc') || value('hint');
    const box = /\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]/.exec(value('bounds'));
    if (!text || !box) return [];
    const [left, top, right, bottom] = box.slice(1).map(Number);
    const tap = value('clickable') === 'true' ? 'tap' : '   ';
    return `${tap} ${(left + right) >> 1} ${(top + bottom) >> 1}  ${text.replaceAll('&#10;', ' / ')}`;
  });
}

function ui() {
  const serial = currentPhone();
  adb(serial, ['shell', 'uiautomator', 'dump', '/sdcard/window_dump.xml']);
  say(labels(adb(serial, ['exec-out', 'cat', '/sdcard/window_dump.xml'])).join('\n'));
  say(`tap: "${androidTool('platform-tools', 'adb')}" -s ${serial} shell input tap <x> <y>`);
}

async function cycle() {
  const state = readState();
  assertOurs(state);
  // `cycle` takes the captain on and off duty itself.
  stopProcesses(state, CAPTAIN_PROCESS);
  assertRunning(state);
  const started = Date.now();
  const step = (text) =>
    say(`${((Date.now() - started) / 1000).toFixed(1).padStart(5)} s  ${text}`);
  // Hands in first what a run that stopped halfway left with the captain.
  const { headers: captain, captainId } = await goOnline(state);
  const panel = { cookie: state.owner.cookie };
  step('the captain is online beside the restaurant');

  const phone = `+9639${randomInt(10_000_000, 100_000_000)}`;
  const { headers: customer } = await appSession(state, 'customer', phone);
  const here = `latitude=${HOME.latitude}&longitude=${HOME.longitude}`;
  const { json: near } = await call('GET', `/v1/customer/restaurants?${here}`);
  const restaurant = near.restaurants.find((each) => each.nameAr === 'مطعم فوكس التجريبي');
  assert.equal(restaurant?.state.state, 'open', 'the demo restaurant is not open for the customer');
  const { json: page } = await call('GET', `/v1/customer/restaurants/${restaurant.id}?${here}`);
  const item = page.menu.flatMap(({ items }) => items).find(({ available }) => available);
  // The first allowed choice of every required group.
  const options = item.optionGroups.flatMap((group) =>
    group.options.filter((option) => option.available).slice(0, group.minChoices),
  );
  const price = options.reduce(
    (sum, { priceDelta }) => sum + BigInt(priceDelta.amount),
    BigInt(item.price.amount),
  );
  const order = {
    restaurantId: restaurant.id,
    lines: [
      {
        itemId: item.id,
        optionIds: options.map(({ id }) => id),
        quantity: 1,
        note: null,
        knownUnitPrice: String(price),
      },
    ],
    payIn: null,
    appVersion: '1.0.0',
    code: null,
  };
  const { json: quote } = await call('POST', '/v1/customer/quote', {
    headers: customer,
    body: { ...order, location: HOME },
  });
  const placement = {
    ...order,
    quoteVersion: quote.version,
    addressId: null,
    unsavedAddress: {
      location: HOME,
      street: 'شارع السوق',
      floor: null,
      landmark: 'قرب الجامع',
      contactPhone: null,
      recipientName: null,
      directions: null,
    },
    note: null,
  };
  await call('POST', '/v1/customer/orders', { body: placement, command: true, expect: 401 });
  step('refused, as it should be: an order without a sign-in (401)');
  const { json: placed } = await call('POST', '/v1/customer/orders', {
    headers: customer,
    body: placement,
    command: true,
    expect: 201,
  });
  const { id, number } = placed.order;
  const total = Number(quote.money.total);
  const items = Number(quote.money.itemsValue);
  step(`order ${number} placed: items ${items / 100} TRY, total ${total / 100} TRY`);

  const { headers: cashier } = await appSession(state, 'merchant', CASHIER);
  await call('POST', `/v1/merchant/orders/${id}/accept`, {
    headers: cashier,
    body: { prepMin: 20 },
    command: true,
  });
  step('the restaurant accepted');
  await call('POST', `/v1/admin/orders/${id}/assign`, {
    headers: panel,
    body: { captainId },
    command: true,
  });
  const { json: current } = await call('GET', '/v1/captain/offers/current', { headers: captain });
  assert.equal(current.offer?.orderId, id, 'the assigned captain has no offer for the order');
  await call('POST', `/v1/captain/offers/${current.offer.id}/accept`, {
    headers: captain,
    command: true,
  });
  step('operations assigned the captain, who accepted the offer');

  const door = {
    received: lira(total),
    change: [],
    amountDue: { amount: String(total), currency: 'TRY' },
    shortfall: null,
    away: null,
    location: point(HOME),
  };
  const deliver = (expect) =>
    call('POST', `/v1/captain/orders/${id}/deliver`, {
      headers: captain,
      body: { ...door, location: point(HOME) },
      command: true,
      expect,
    });
  const { json: refusal } = await deliver(409);
  assert.equal(refusal.error, 'order_state_changed', 'refused for another reason');
  step('refused, as it should be: delivering before the pickup (409)');
  const captainDoes = (action, body) =>
    call('POST', `/v1/captain/orders/${id}/${action}`, { headers: captain, body, command: true });
  await captainDoes('arrive', { location: point(RESTAURANT) });
  await call('POST', `/v1/merchant/orders/${id}/ready`, { headers: cashier, command: true });
  await captainDoes('pickup-request', { lines: lira(items), location: point(RESTAURANT) });
  await call('POST', `/v1/merchant/orders/${id}/pickup/confirm`, {
    headers: cashier,
    command: true,
  });
  step(`picked up: the captain paid the restaurant ${items / 100} TRY`);
  await captainDoes('arrive-at-customer', { location: point(HOME), away: null });
  const { json: delivered } = await deliver(200);
  step(
    `delivered: the captain took ${total / 100} TRY, pay ${delivered.summary.pay.total / 100} TRY`,
  );

  const { json: seen } = await call('GET', `/v1/customer/orders/${id}`, { headers: customer });
  assert.equal((seen.order ?? seen).status, 'delivered', 'the customer does not see the delivery');
  const psql = (args, input) =>
    compose(['exec', '-T', 'postgres', 'psql', '-U', 'postgres', '-d', 'fox_drop', ...args], {
      input,
    });
  const ledger = psql(
    ['-v', `number=${number}`],
    readFileSync(path.join(root, 'infra', 'server', 'check-order-ledger.sql')),
  );
  writeFileSync(path.join(home, `ledger-${number}.txt`), ledger);
  const lines = ledger.match(/\| (?:ok|MISMATCH)\s*$/gm) ?? [];
  assert.ok(lines.length > 0 && !ledger.includes('MISMATCH'), `the ledger is wrong:\n${ledger}`);
  step(`the ledger matches AP §8.4: ${lines.length} checks ok`);
  // The worker publishes each event to Centrifugo and queues its pushes, then marks it.
  const waiting = `SELECT count(*) FROM ordering.outbox WHERE order_id = '${id}' AND (published_at IS NULL OR push_queued_at IS NULL)`;
  await until(
    "the worker's relay of the order's events",
    async () => psql(['-tAc', waiting]).trim() === '0',
    15,
    'worker.log',
  );
  step("the worker relayed the order's events to real time and the push queue");
  await call('POST', '/v1/captain/availability/offline', { headers: captain });
  const [cash] = await handIn(panel, captainId);
  assert.equal(Number(cash?.amount), total - items, 'the captain held another amount');
  step(`the captain handed in ${cash.amount / 100} TRY at the desk`);
  assertRunning(state);
  say(`\nthe whole cycle passed. In the panel: http://localhost:5173, order ${number}`);
}

async function status() {
  const state = readState();
  const alive = running(state);
  for (const name of Object.keys(state.processes))
    say(`${name.padEnd(16)} ${alive.has(name) ? 'running' : 'stopped'}`);
  if (state.root && state.root !== root) say(`started from another checkout: ${state.root}`);
  const up_ = await answers(`${API}/v1/admin/status`)().catch(() => false);
  say(`${'API'.padEnd(16)} ${up_ ? 'answers' : 'no answer'}`);
}

async function login() {
  const { owner } = readState();
  assert.ok(owner, 'no owner yet: start with `node scripts/local-run.mjs up`');
  say(`email     ${owner.login}\npassword  ${owner.password}`);
  say(`code      ${await totp(owner.secret)} (30 seconds, works once)`);
}

/** The sign-in codes sent since the last start, each as `phone: code`. */
function sentCodes() {
  assert.ok(existsSync(envFile), 'nothing runs: start with `node scripts/local-run.mjs up`');
  const log = readFileSync(path.join(home, 'api.log'), 'utf8');
  return log.match(/(?<=\[development code sender\] ).*/g) ?? [];
}
function codes() {
  say(sentCodes().slice(-5).join('\n') || 'no code asked for since the last start');
}

function down(wipe) {
  if (!existsSync(envFile)) return say('nothing to stop');
  stopProcesses(readState());
  // Only this project's volumes: PROJECT is never the development one.
  compose(['down', ...(wipe ? ['--volumes'] : [])]);
  if (wipe) rmSync(home, { recursive: true, force: true });
  say(wipe ? 'stopped, and its data deleted' : 'stopped; `up` starts it again with the same data');
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const [command, ...args] = process.argv.slice(2);
  const commands = {
    up: () => up(args),
    cycle,
    status,
    login,
    codes,
    'on-duty': onDuty,
    phone: () => phone(args),
    flow: () => flow(args),
    shot: () => shot(args),
    ui,
    down: () => down(args.includes('--wipe')),
  };
  if (command === KEEP_POSITION) await keepPosition(); // what `on-duty` leaves running
  if (!commands[command]) {
    say(`usage: node scripts/local-run.mjs ${Object.keys(commands).join(' | ')}`);
    process.exit(1);
  }
  try {
    await commands[command]();
  } catch (error) {
    process.stderr.write(`\n${command} failed: ${error.message}\n`);
    process.exit(1);
  }
}
