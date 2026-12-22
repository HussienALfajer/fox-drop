#!/usr/bin/env node
// Runs FOX DROP on this machine with test data, the way someone would use it (the `verify`
// skill). It has its own Compose project, volumes, ports and environment file, so it touches
// neither the development data of `docker compose up` nor another project's containers.
//
//   node scripts/local-run.mjs up            start everything, create and sign in an owner
//   node scripts/local-run.mjs cycle         one order through its whole cycle, over HTTP
//   node scripts/local-run.mjs status        what answers now
//   node scripts/local-run.mjs login         the panel's sign-in values, with a fresh TOTP code
//   node scripts/local-run.mjs codes         the last sign-in codes the portal and the apps asked for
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
import net from 'node:net';
import path from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';
import { fileURLToPath, pathToFileURL } from 'node:url';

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

const SERVICES = ['postgres', 'valkey', 'centrifugo', 'storage', 'imgproxy'];

/** The example environment with this run's ports in every local address. */
function localEnvironment(example) {
  const moved = new Map(Object.values(PORTS).map(([usual, ours]) => [String(usual), ours]));
  const lines = example
    .split(/\r?\n/)
    .filter((line) => /^\w+=/.test(line))
    .map((line) =>
      line.replace(
        /(127\.0\.0\.1|localhost|10\.0\.2\.2):(\d+)/g,
        (all, host, port) => `${host}:${moved.get(port) ?? port}`,
      ),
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

/** The command line of a running process, or '' (a finished one, a reused number). */
function commandLine(pid) {
  if (process.platform === 'win32') {
    const query = `(Get-CimInstance Win32_Process -Filter 'ProcessId=${Number(pid)}').CommandLine`;
    return (
      spawnSync('powershell', ['-NoProfile', '-Command', query], { encoding: 'utf8' }).stdout ?? ''
    );
  }
  return spawnSync('ps', ['-o', 'args=', '-p', String(pid)], { encoding: 'utf8' }).stdout ?? '';
}
const isOurs = ({ pid, file }) => commandLine(pid).includes(file);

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

function stopProcesses(state) {
  for (const [name, entry] of Object.entries(state.processes)) {
    if (isOurs(entry)) {
      process.kill(entry.pid);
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

/** Signs the test owner in, unless the kept session still works. */
async function signInOwner(state) {
  const { owner } = state;
  const works =
    owner.cookie &&
    (await fetch(`${API}/v1/admin/auth/session`, { headers: { cookie: owner.cookie } })).ok;
  if (works) return;
  // A TOTP step works once, so the backup codes go first: `login` may just have used the step.
  const code = owner.backupCodes.shift() ?? (await totp(owner.secret));
  const { response } = await call('POST', '/v1/admin/auth/sign-in', {
    body: { login: owner.login, password: owner.password, code },
  });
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
  const fresh = !tokens;
  if (fresh) {
    const deviceId = randomUUID();
    const code = await askForCode(party, phone, deviceId);
    ({ json: tokens } = await call('POST', `/v1/${party}/auth/sign-in`, {
      body: { phone, deviceId, code },
    }));
  }
  state.sessions[phone] = { ...kept, ...tokens };
  saveState(state);
  const headers = { authorization: `Bearer ${tokens.accessToken}` };
  if (fresh && party === 'merchant')
    // Named once per sign-in: a second name is refused (device_rename_not_allowed).
    await call('PUT', '/v1/merchant/auth/device', {
      headers,
      body: { name: 'جهاز التجربة', platform: 'android', appVersion: '1.0.0' },
    });
  else if (fresh)
    await call('POST', `/v1/${party}/terms/accept`, { headers, body: { version: 1 } });
  return { headers, captainId: state.sessions[phone].captainId };
}

// The people of apps/server/src/seed/placeholder-seed.ts.
const RESTAURANT_OWNER = '+963900000001';
const CASHIER = '+963900000002';
const CAPTAIN = '+963900000003';
const RESTAURANT = { latitude: 36.5866, longitude: 37.0463 };
const HOME = { latitude: 36.59, longitude: 37.046 };

async function up() {
  mkdirSync(home, { recursive: true });
  const state = readState();
  if (Object.keys(state.processes).length > 0) stopProcesses(state);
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
  compose(['up', '--detach', '--wait', ...SERVICES]);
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
  if (!state.owner) await createOwner(state);
  await signInOwner(state);

  // The demo restaurant opens 10:00 to 02:00; a run may come at any hour.
  const owner = await appSession(state, 'merchant', RESTAURANT_OWNER);
  await call('PUT', '/v1/merchant/restaurant/hours', {
    headers: owner.headers,
    body: {
      periods: [0, 1, 2, 3, 4, 5, 6].map((weekday) => ({ weekday, opensAt: 0, closesAt: 0 })),
    },
  });
  for (const name of ['worker', 'dispatcher'])
    assert.ok(isOurs(state.processes[name]), `the ${name} stopped: see ${name}.log in ${home}`);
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

async function cycle() {
  const state = readState();
  assert.ok(state.owner?.cookie, 'nothing runs: start with `node scripts/local-run.mjs up`');
  const started = Date.now();
  const step = (text) =>
    say(`${((Date.now() - started) / 1000).toFixed(1).padStart(5)} s  ${text}`);
  await signInOwner(state);
  const panel = { cookie: state.owner.cookie };

  const { headers: captain, captainId } = await appSession(state, 'captain', CAPTAIN);
  await call('POST', '/v1/captain/availability/online', {
    headers: captain,
    body: { appVersion: '1.0.0', simulatedLocation: false },
  });
  await call('POST', '/v1/captain/location', {
    headers: captain,
    body: { points: [point(RESTAURANT)] },
  });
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
  await deliver(409);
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
  const ledger = compose(
    [
      'exec',
      '-T',
      'postgres',
      'psql',
      '-U',
      'postgres',
      '-d',
      'fox_drop',
      '-v',
      `number=${number}`,
    ],
    { input: readFileSync(path.join(root, 'infra', 'server', 'check-order-ledger.sql')) },
  );
  writeFileSync(path.join(home, `ledger-${number}.txt`), ledger);
  const lines = ledger.match(/\| (?:ok|MISMATCH)\s*$/gm) ?? [];
  assert.ok(lines.length > 0 && !ledger.includes('MISMATCH'), `the ledger is wrong:\n${ledger}`);
  step(`the ledger matches AP §8.4: ${lines.length} checks ok`);
  await call('POST', '/v1/captain/availability/offline', { headers: captain });
  say(`\nthe whole cycle passed. In the panel: http://localhost:5173, order ${number}`);
}

async function status() {
  const state = readState();
  for (const [name, entry] of Object.entries(state.processes))
    say(`${name.padEnd(16)} ${isOurs(entry) ? 'running' : 'stopped'}`);
  const up_ = await answers(`${API}/v1/admin/status`)().catch(() => false);
  say(`${'API'.padEnd(16)} ${up_ ? 'answers' : 'no answer'}`);
}

async function login() {
  const { owner } = readState();
  assert.ok(owner, 'no owner yet: start with `node scripts/local-run.mjs up`');
  say(`email     ${owner.login}\npassword  ${owner.password}`);
  say(`code      ${await totp(owner.secret)} (30 seconds, works once)`);
}

function codes() {
  assert.ok(existsSync(envFile), 'nothing runs: start with `node scripts/local-run.mjs up`');
  const log = readFileSync(path.join(home, 'api.log'), 'utf8');
  const sent = log.match(/(?<=\[development code sender\] ).*/g);
  say(sent ? sent.slice(-5).join('\n') : 'no code asked for since the last start');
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
    up,
    cycle,
    status,
    login,
    codes,
    down: () => down(args.includes('--wipe')),
  };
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
