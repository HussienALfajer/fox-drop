#!/usr/bin/env node
// Starts compose.yaml's services as plain programs, for GitHub's Arm Macs, which cannot run
// Docker: the iPhone simulator's job (.github/workflows/phone.yml) through
// `node scripts/local-run.mjs up --no-docker`. Centrifugo has the image's version (a test in
// dependency-pins.test.mjs), PostgreSQL 18 and PostGIS 3.6 the image's minor one, and Homebrew's
// three are its newest: good enough to look at screens, never a check of the server. Renovate
// sees none of these pins. Settings are read from compose.yaml and infra/, never repeated here.
// Nothing stops the programs: the machine is thrown away.
//
// The environment holds the ports and the test secrets; the one argument is the data folder.
import assert from 'node:assert/strict';
import { execFile, execFileSync, spawn } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdirSync, openSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import net from 'node:net';
import path from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const folder = process.argv[2];
assert.ok(folder, 'name the data folder');
assert.equal(process.platform, 'darwin', 'only for a Mac without Docker');
mkdirSync(folder, { recursive: true });

const { parse } = createRequire(path.join(root, 'infra', 'package.json'))('yaml');
const compose = parse(readFileSync(path.join(root, 'compose.yaml'), 'utf8'), { merge: true });
const env = process.env;
const run = (file, args, options = {}) =>
  execFileSync(file, args, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'inherit'], ...options });

/** A service's `environment` with Compose's `${NAME}`, `${NAME:-default}` and `${NAME:?message}`. */
const environmentOf = (service) =>
  Object.fromEntries(
    Object.entries(compose.services[service].environment ?? {}).map(([name, value]) => [
      name,
      String(value).replace(
        /\$\{(\w+)(?::[-?]([^}]*))?\}/g,
        (_, variable, other) => env[variable] ?? other ?? '',
      ),
    ]),
  );

function start(name, file, args, extra = {}) {
  const log = openSync(path.join(folder, `${name}.log`), 'w');
  const child = spawn(file, args, {
    detached: true,
    env: { ...env, ...extra },
    stdio: ['ignore', log, log],
  });
  child.on('error', (error) => {
    throw error;
  });
  child.unref();
}

/** Downloads a pinned file into the data folder. */
async function download(url, sha256) {
  const answer = await fetch(url);
  assert.ok(answer.ok, `${url}: ${answer.status}`);
  const bytes = Buffer.from(await answer.arrayBuffer());
  assert.equal(createHash('sha256').update(bytes).digest('hex'), sha256, url);
  const file = path.join(folder, path.basename(url));
  writeFileSync(file, bytes);
  return file;
}
const github = 'https://github.com';

const [centrifugo, postgres] = await Promise.all([
  download(
    `${github}/centrifugal/centrifugo/releases/download/v6.10.6/centrifugo_6.10.6_darwin_arm64.tar.gz`,
    '81d1cfaca60d3910d0e5ab678aa5b32ebc6251feda1afa9edb27c4f4f7a91997',
  ),
  // PostgreSQL 18.7 with PostGIS 3.6.3. Homebrew's PostGIS took eight minutes to install.
  download(
    `${github}/PostgresApp/PostgresApp/releases/download/v2.9.7/Postgres-2.9.7-18.dmg`,
    'e00a4a45e322bb966253bab691c83fac06ec8eacf6833da27c98d4179f5052f6',
  ),
  promisify(execFile)('brew', ['install', '--quiet', 'valkey', 'garage', 'imgproxy'], {
    env: { ...env, HOMEBREW_NO_AUTO_UPDATE: '1', HOMEBREW_NO_INSTALL_CLEANUP: '1' },
    maxBuffer: 64 * 1024 * 1024,
  }),
]);

run('tar', ['-xzf', centrifugo, '-C', folder, 'centrifugo']);
const proxied = environmentOf('centrifugo');
start(
  'centrifugo',
  path.join(folder, 'centrifugo'),
  ['--config', path.join(root, 'infra', 'centrifugo', 'config.yaml')],
  {
    ...proxied,
    CENTRIFUGO_HTTP_SERVER_ADDRESS: '127.0.0.1',
    CENTRIFUGO_HTTP_SERVER_PORT: env.CENTRIFUGO_PORT,
    CENTRIFUGO_PROXIES: proxied.CENTRIFUGO_PROXIES.replaceAll('host.docker.internal', '127.0.0.1'),
  },
);

start('valkey', 'valkey-server', [
  ...['--bind', '127.0.0.1', '--port', env.VALKEY_PORT],
  ...['--requirepass', env.VALKEY_PASSWORD],
]);

const garage = path.join(folder, 'garage.toml');
writeFileSync(
  garage,
  readFileSync(path.join(root, 'infra', 'storage', 'garage.toml'), 'utf8')
    .replaceAll('/var/lib/garage', path.join(folder, 'garage'))
    .replace('[::]:3900', `127.0.0.1:${env.STORAGE_PORT}`)
    .replace('[::]:3903', `127.0.0.1:${env.STORAGE_ADMIN_PORT}`)
    .replace('[::]:3902', '127.0.0.1:3902')
    .replace('"[::]:3901"', '"127.0.0.1:3901"\nrpc_public_addr = "127.0.0.1:3901"'),
);
start('garage', 'garage', ['-c', garage, 'server'], environmentOf('storage'));

const imgproxy = readFileSync(path.join(root, 'infra', 'imgproxy', 'imgproxy.env'), 'utf8');
start('imgproxy', 'imgproxy', [], {
  ...Object.fromEntries(
    imgproxy
      .split(/\r?\n/)
      .filter((line) => /^\w+=/.test(line))
      .map((line) => [line.slice(0, line.indexOf('=')), line.slice(line.indexOf('=') + 1)]),
  ),
  ...environmentOf('imgproxy'),
  IMGPROXY_S3_ENDPOINT: `http://127.0.0.1:${env.STORAGE_PORT}`,
  IMGPROXY_BIND: `127.0.0.1:${env.IMGPROXY_PORT}`,
});

const volume = path.join(folder, 'postgres-app');
run('hdiutil', ['attach', postgres, '-nobrowse', '-readonly', '-mountpoint', volume]);
const bin = path.join(volume, 'Postgres.app', 'Contents', 'Versions', '18', 'bin');
const data = path.join(folder, 'postgres');
const database = environmentOf('postgres');
const admin = {
  env: {
    ...env,
    ...database,
    PGPASSWORD: database.POSTGRES_PASSWORD,
    PGHOST: '127.0.0.1',
    PGPORT: env.POSTGRES_PORT,
    PGUSER: database.POSTGRES_USER,
    PGDATABASE: database.POSTGRES_DB,
  },
};
const password = path.join(folder, 'postgres-password');
writeFileSync(password, database.POSTGRES_PASSWORD, { mode: 0o600 });
run(path.join(bin, 'initdb'), [
  ...['--pgdata', data, '--username', database.POSTGRES_USER, '--pwfile', password],
  ...['--auth', 'scram-sha-256', '--encoding', 'UTF8', '--locale', 'en_US.UTF-8'],
]);
run(
  path.join(bin, 'pg_ctl'),
  [
    ...['--pgdata', data, '--log', path.join(folder, 'postgres.log'), '--wait'],
    ...['--options', `-p ${env.POSTGRES_PORT} -c listen_addresses=127.0.0.1 -k ''`, 'start'],
  ],
  { stdio: 'ignore' },
);
run(path.join(bin, 'createdb'), [database.POSTGRES_DB], {
  env: { ...admin.env, PGDATABASE: 'postgres' },
});
run(
  path.join(bin, 'psql'),
  ['--file', path.join(root, 'apps', 'server', 'db', 'bootstrap.sql')],
  admin,
);

// A program that ended at once (a setting its version refuses) answers nowhere.
for (const name of ['CENTRIFUGO_PORT', 'VALKEY_PORT', 'STORAGE_PORT', 'IMGPROXY_PORT']) {
  const answers = () =>
    new Promise((resolve) => {
      const socket = net.connect(Number(env[name]), '127.0.0.1');
      socket.once('connect', () => resolve(true)).once('error', () => resolve(false));
      socket.once('connect', () => socket.destroy());
    });
  const until = Date.now() + 30_000;
  while (!(await answers())) {
    assert.ok(Date.now() < until, `nothing answers on ${name}: read the logs in ${folder}`);
    await sleep(500);
  }
}
