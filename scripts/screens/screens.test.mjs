import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync, readdirSync } from 'node:fs';
import { test } from 'node:test';

import { answers, session } from '../smoothness/answers.mjs';
import { answerApart, answerServer } from '../smoothness/server.mjs';
import { firstAlone, nameOf, rowsOf, screensOf, testsOf } from './draw.mjs';
import { changed, png, settle } from './pictures.mjs';
import { chosen, waitFor } from './run.mjs';
import { asks } from './steps.mjs';
import { pubspecOf, withoutWindows } from './window.mjs';

async function served(rules, use, options) {
  const server = await answerServer(options);
  server.answer(rules);
  try {
    await use(`http://127.0.0.1:${server.port}`, server);
  } finally {
    server.close();
  }
}

test('a rule answers with a body, a failure, a delay or no connection', () =>
  served(
    [
      { path: /\/body$/, method: 'GET', body: { a: 1 } },
      { path: /\/fail$/, status: 503 },
      { path: /\/slow$/, delay: 150, body: {} },
      { path: /\/gone$/, drop: true },
      { path: /\/no$/, refuse: true },
    ],
    async (url, server) => {
      const body = await fetch(`${url}/body`);
      assert.deepEqual(await body.json(), { a: 1 });
      // The app reads the server's clock from it (architecture §11.2).
      assert.ok(Math.abs(Number(body.headers.get('server-time')) - Date.now()) < 5000);
      assert.equal((await fetch(`${url}/fail`)).status, 503);
      assert.equal((await fetch(`${url}/no`)).status, 503);
      const since = performance.now();
      await fetch(`${url}/slow`);
      assert.ok(performance.now() - since >= 145);
      await assert.rejects(fetch(`${url}/gone`));
      assert.deepEqual(server.asked, [
        'GET /body',
        'GET /fail',
        'GET /no',
        'GET /slow',
        'GET /gone',
      ]);
      assert.deepEqual([...server.unanswered], []);
    },
  ));

test('the first rule that fits answers, and what no rule answers is named', () =>
  served(
    [
      { path: /\/a/, method: 'POST|PUT', body: 1 },
      { path: /\/a/, body: 2 },
      { path: /\/a/, body: 3 },
      { path: /\/late/, delay: 150 },
      { path: /\/late/, body: 4 },
    ],
    async (url, server) => {
      const since = performance.now();
      assert.equal(await (await fetch(`${url}/late`)).json(), 4);
      assert.ok(performance.now() - since >= 145);
      assert.equal(await (await fetch(`${url}/a`)).json(), 2);
      assert.equal(await (await fetch(`${url}/a`, { method: 'PUT' })).json(), 1);
      assert.equal((await fetch(`${url}/b?x=1`)).status, 404);
      assert.deepEqual([...server.unanswered], ['GET /b?x=1']);
    },
  ));

test('in its thread the server answers while this one waits for a program', async () => {
  const server = await answerApart({});
  try {
    await server.answer([{ path: /\/a$/, body: { a: 1 } }]);
    const ask = `fetch('http://127.0.0.1:${server.port}/a').then((r) => r.text()).then(console.log)`;
    // This blocks the thread of the test, as adb does.
    const got = execFileSync(process.execPath, ['-e', ask], { encoding: 'utf8', timeout: 20_000 });
    assert.equal(got.trim(), '{"a":1}');
    assert.equal((await fetch(`http://127.0.0.1:${server.port}/b`)).status, 404);
    assert.deepEqual(server.asked, ['GET /a', 'GET /b']);
    assert.deepEqual([...server.unanswered], ['GET /b']);
  } finally {
    await server.close();
  }
});

test('a step is not taken to have asked what was asked before it', async () => {
  const server = await answerApart({});
  try {
    await server.answer([{ path: /\/a$/, body: 1 }]);
    const phone = {
      asked: server.count,
      askedFor: (wanted, since) =>
        waitFor(wanted, () => server.asked.slice(since).map((text) => ({ text })), 0.3),
    };
    const ask = `await fetch('http://127.0.0.1:${server.port}/a')`;
    // The thread has it, and this one has not heard of it yet.
    const before = () =>
      execFileSync(process.execPath, ['--input-type=module', '-e', ask], { timeout: 20_000 });
    before();
    await assert.rejects(asks(/\/a$/, () => {})(phone), /did not come/);
    await asks(/\/a$/, before)(phone);
  } finally {
    await server.close();
  }
});

test('without a rule a request goes on to the server, and one may change its answer', () =>
  served([{ path: /./, body: { a: 1, b: 1 } }], (_, behind) =>
    served(
      [{ path: /\/changed/, merge: { b: 2 } }],
      async (url) => {
        assert.deepEqual(await (await fetch(`${url}/changed`)).json(), { a: 1, b: 2 });
        assert.deepEqual(await (await fetch(`${url}/other`)).json(), { a: 1, b: 1 });
      },
      { onward: behind.port },
    ),
  ));

test('the made-up session needs no server', () => {
  const rules = [...session, ...answers()];
  const first = (method, url) =>
    rules.find((rule) => rule.path.test(url) && (!rule.method || rule.method.includes(method)));
  for (const [method, url] of [
    ['POST', '/v1/customer/auth/code'],
    ['POST', '/v1/customer/auth/sign-in'],
    ['POST', '/v1/customer/auth/refresh'],
    ['GET', '/v1/customer/profile'],
    ['GET', '/v1/customer/platform?version=0.1.0'],
    ['GET', '/v1/customer/emergency-stop?latitude=1'],
  ])
    assert.ok(first(method, url)?.body, `${method} ${url}`);
  assert.equal(first('PUT', '/v1/customer/profile').refuse, true);
});

const frame = (value, size = 10_000) => ({
  width: 100,
  height: size / 100,
  pixels: Buffer.alloc(size * 4, value),
});

test('two pictures differ by the share of their points that changed', () => {
  const one = frame(0);
  const half = frame(0);
  half.pixels.fill(200, 0, half.pixels.length / 2);
  assert.equal(changed(one, frame(0)), 0);
  assert.ok(Math.abs(changed(one, half) - 0.5) < 0.02);
  assert.equal(changed(one, frame(0, 5000)), 1);
});

test('a screen is taken once it stands still, or named as moving', async () => {
  const shown = [frame(0), frame(90), frame(180), frame(250), frame(250), frame(250), frame(250)];
  let at = 0;
  const { frame: taken, still } = await settle(() => shown[at++]);
  assert.equal(still, true);
  assert.equal(taken.pixels[0], 250);
  assert.equal(at, 6);
  const never = await settle(() => frame(at++ % 2 ? 0 : 200), { seconds: 0.05 });
  assert.equal(never.still, false);
});

test('a picture is a PNG of its own size', () => {
  const file = png(frame(7));
  assert.equal(file.toString('latin1', 1, 4), 'PNG');
  assert.deepEqual([file.readUInt32BE(16), file.readUInt32BE(20)], [100, 100]);
});

test('a wait ends with what it looked for, or says what was there instead', async () => {
  let looks = 0;
  const look = () => (++looks < 3 ? [{ text: 'جارٍ التحميل' }] : [{ text: 'الأقرب إليك / كل' }]);
  assert.equal((await waitFor('الأقرب إليك', look)).text, 'الأقرب إليك / كل');
  await assert.rejects(waitFor(/^غير موجود/, look, 0.01), /غير موجود.*shows.*الأقرب إليك/s);
  await assert.rejects(
    waitFor('x', () => [], 0.01),
    /shows nothing/,
  );
});

test('states and modes are chosen by name', () => {
  const screen = { states: { top: {}, loading: {} }, moves: { turn: {} } };
  assert.deepEqual(chosen(screen, []), {
    states: ['top', 'loading'],
    moves: ['turn'],
    modes: ['day', 'night', 'small'],
  });
  assert.deepEqual(chosen(screen, ['loading', '--modes=night']), {
    states: ['loading'],
    moves: [],
    modes: ['night'],
  });
  assert.deepEqual(chosen(screen, ['turn']).moves, ['turn']);
  assert.throws(() => chosen(screen, ['lodaing']), /lodaing.*top, loading, turn/s);
  assert.throws(() => chosen(screen, ['--modes=dark']), /dark.*day, night, small/s);
  // The settings of a real phone are its owner's.
  assert.deepEqual(chosen(screen, ['--serial=X']).modes, ['as-it-is']);
  assert.throws(() => chosen(screen, ['--serial=X', '--modes=night']), /never changed/);
});

test('a screen is drawn from its layout tests, by its shortest name', () => {
  const files = [
    'home_layout_test.dart',
    'home_full_layout_test.dart',
    'opening_ride_layout_test.dart',
  ];
  assert.deepEqual(screensOf(files), ['home', 'opening_ride']);
  assert.deepEqual(testsOf(files, 'home'), files.slice(0, 2));
  assert.deepEqual(testsOf(files, 'opening'), files.slice(2));
  assert.deepEqual(testsOf(files, 'hom'), []);
});

test('the states asked for are the tests that start with their names', () => {
  const runs = (asked, name) => new RegExp(nameOf(asked)).test(name);
  assert.ok(runs(['open'], 'open, 390 × 844'));
  assert.ok(runs(['a cart', 'opens'], 'film: opens, and closes'));
  assert.ok(runs(['place'], 'film: place'));
  assert.ok(!runs(['open'], 'opens, 390 × 844'));
  assert.ok(!runs(['a.b'], 'acb, 390 × 844'));
});

test('the other parts start once the first has what they share', async () => {
  const started = [];
  const ends = [];
  let begun = false;
  const run = (i) => {
    started.push(i);
    return new Promise((done) => (ends[i] = done));
  };
  const all = firstAlone(3, run, () => begun);
  await new Promise((done) => setTimeout(done, 150));
  assert.deepEqual(started, [0]);
  begun = true;
  await waitFor('all', () => (started.length === 3 ? [{ text: 'all' }] : []), 2);
  ends.forEach((end, i) => end(i === 1 ? 'a fault' : null));
  assert.deepEqual(await all, [null, 'a fault', null]);
});

test('a first part that fails before that is told, and the others never start', async () => {
  const started = [];
  const run = async (i) => {
    started.push(i);
    return 'exit code 1';
  };
  assert.deepEqual(await firstAlone(3, run, () => false), ['exit code 1']);
  assert.deepEqual(started, [0]);
});

test('the sheet has a row for each look that was drawn', () => {
  const rows = rowsOf(['x/day-b.png', 'x/day-a.png', 'x/small-a.png', 'x/film-a-1.png']);
  assert.deepEqual(
    rows.map(({ title, pictures }) => [title, pictures.map(({ name }) => name)]),
    [
      ['Day', ['a', 'b']],
      ['360 × 640, text at 130%', ['a']],
    ],
  );
});

test("a package's pubspec loses its Windows plugin alone", () => {
  const plugin = (platforms) => `flutter:\n  plugin:\n    platforms:\n${platforms}`;
  const [ios, windows, web] = ['ios', 'windows', 'web'].map(
    (name) => `      ${name}:\n        pluginClass: Some${name}\n`,
  );
  assert.equal(withoutWindows(plugin(ios + windows + web)), plugin(ios + web));
  assert.equal(withoutWindows(plugin(ios + web + windows)), plugin(ios + web));
  assert.equal(withoutWindows(plugin(ios + web)), plugin(ios + web));
});

test("the window's app has the workspace's packages, and the customer app's assets", () => {
  const read = (file) => readFileSync(new URL(`../../${file}`, import.meta.url), 'utf8');
  const pubspec = pubspecOf({
    workspace: read('pubspec.yaml'),
    customer: read('apps/customer/pubspec.yaml'),
    folder: 'D:/x',
  });
  assert.match(pubspec, /^ {2}customer:\n {4}path: D:\/x\/apps\/customer$/m);
  assert.match(pubspec, /^ {2}core_ui:\n {4}path: D:\/x\/packages\/core_ui$/m);
  assert.match(pubspec, /^ {2}firebase_core:\n {4}path: without_windows\/firebase_core$/m);
  assert.match(pubspec, /^ {4}- path: assets\/fox\/$/m);
  assert.doesNotMatch(pubspec, /default-flavor:/);
});

const NOT_SCREENS = new Set([
  'draw.mjs',
  'pictures.mjs',
  'run.mjs',
  'steps.mjs',
  'window.mjs',
  'screens.test.mjs',
]);
for (const file of readdirSync(import.meta.dirname).filter((name) => !NOT_SCREENS.has(name)))
  test(`${file}: every state says what shows it`, async () => {
    const { default: screen } = await import(`./${file}`);
    const all = { ...screen.states, ...screen.moves };
    assert.equal(
      Object.keys(all).length,
      Object.keys(screen.states).length + Object.keys(screen.moves ?? {}).length,
      'a state and a movement share a name',
    );
    for (const [name, state] of Object.entries(all)) {
      assert.match(name, /^[a-z][a-z0-9-]*$/);
      assert.ok(state.shows, `${name} has no text to wait for`);
      for (const rule of state.answers ?? []) assert.ok(rule.path instanceof RegExp, name);
    }
    for (const [name, move] of Object.entries(screen.moves ?? {})) assert.ok(move.does, name);
  });
