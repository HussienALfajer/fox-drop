// Measures how smooth the customer app's movements are on a phone, and prints
// the table for the slice file (docs/performance/customer-app.md).
//
//   node scripts/smoothness/measure.mjs <flow…> [--rounds=3] [--photos=<folder>]
//
// It needs the local server (`node scripts/local-run.mjs up`), one phone on the
// cable (or its serial in ANDROID_SERIAL) and a profile build on it, signed in:
//
//   flutter build apk --profile --target-platform=android-arm64
//     --dart-define=API_BASE_URL=http://127.0.0.1:13000
//     --dart-define=MEDIA_BASE_URL=http://127.0.0.1:13000/media
//
// The phone's port 13000 leads here: `answers.mjs` answers for the server, and
// only the session goes on to it. Each flow starts once to learn where its texts
// are, since reading the screen costs frames, then once for each round.
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { parseArgs } from 'node:util';
import { crc32, deflateSync } from 'node:zlib';

import { answers } from './answers.mjs';
import { flows } from './flows.mjs';
import { connect, table } from './frames.mjs';
import { adb, nodes, restart, shell, wait } from './phone.mjs';

const { values, positionals } = parseArgs({
  allowPositionals: true,
  options: {
    rounds: { type: 'string', default: '3' },
    photos: { type: 'string' },
  },
});

/** A photo where none is given: a picture of 960 × 540 with something in every part. */
function drawnPhoto() {
  const [width, height] = [960, 540];
  const rows = Buffer.alloc((width * 3 + 1) * height);
  for (let y = 0; y < height; y++)
    for (let x = 0; x < width * 3; x++)
      rows[y * (width * 3 + 1) + 1 + x] = 128 + 100 * Math.sin(x / 90) * Math.cos(y / 40);
  const chunk = (name, data) => {
    const body = Buffer.concat([Buffer.from(name), data]);
    const [length, check] = [Buffer.alloc(4), Buffer.alloc(4)];
    length.writeUInt32BE(data.length);
    check.writeUInt32BE(crc32(body));
    return Buffer.concat([length, body, check]);
  };
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0);
  header.writeUInt32BE(height, 4);
  header.set([8, 2], 8);
  return Buffer.concat([
    Buffer.from('\x89PNG\r\n\x1a\n', 'latin1'),
    chunk('IHDR', header),
    chunk('IDAT', deflateSync(rows)),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

const photos =
  values.photos && existsSync(values.photos)
    ? readdirSync(values.photos).map((name) => readFileSync(path.join(values.photos, name)))
    : [drawnPhoto()];

let rules = [];

const server = http.createServer((request, response) => {
  const json = (status, body) => {
    response.writeHead(status, { 'content-type': 'application/json' });
    response.end(JSON.stringify(body));
  };
  if (request.url.startsWith('/media/')) {
    // The same key is always the same photo.
    const sum = [...request.url].reduce((all, letter) => all + letter.charCodeAt(0), 0);
    return response.end(photos[sum % photos.length]);
  }
  const rule = rules.find(
    ({ path: asked, method }) =>
      asked.test(request.url) && (!method || method.split('|').includes(request.method)),
  );
  if (rule?.refuse) return json(503, { type: 'about:blank', title: 'measuring', status: 503 });
  if (rule?.body) return json(200, rule.body);
  const { url, method, headers } = request;
  const onward = http.request(
    { host: '127.0.0.1', port: 13000, path: url, method, headers },
    async (answer) => {
      if (!rule?.merge) {
        response.writeHead(answer.statusCode, answer.headers);
        return answer.pipe(response);
      }
      const parts = [];
      for await (const part of answer) parts.push(part);
      json(200, { ...JSON.parse(Buffer.concat(parts)), ...rule.merge });
    },
  );
  onward.on('error', () => request.destroy());
  request.pipe(onward);
});

const isLine = (does) => typeof does === 'string' && does.startsWith('input ');

/** Goes through a flow by reading the screen: the shell line of each step. */
async function learn(name, { steps }) {
  await restart();
  const lines = [];
  for (const { name: step, does, ms } of steps) {
    let line = does;
    if (!isLine(does)) {
      const all = nodes();
      const found = all.find(({ text }) =>
        does instanceof RegExp ? does.test(text) : text.split(' / ')[0] === does,
      );
      if (!found)
        throw new Error(
          `${name}/${step ?? 'way'}: ${does} is not on the screen, which shows ${all.map(({ text }) => text.slice(0, 24)).join(' · ')}`,
        );
      line = `input tap ${found.x} ${found.y}`;
    }
    lines.push(line);
    shell(line);
    await wait(ms + 500);
  }
  return lines;
}

async function measure(name, flow) {
  rules = answers(flow);
  const lines = await learn(name, flow);
  const taken = new Map();
  for (let round = 0; round < Number(values.rounds); round++) {
    await restart();
    const app = await connect();
    try {
      for (const [i, { name: step, ms }] of flow.steps.entries()) {
        app.take();
        shell(lines[i]);
        await wait(ms);
        if (step) taken.set(step, [...(taken.get(step) ?? []), ...app.take()]);
      }
    } finally {
      app.close();
    }
  }
  return [...taken].map(([step, frames]) => [`${name}/${step}`, frames]);
}

const unknown = positionals.filter((name) => !flows[name]);
if (positionals.length === 0 || unknown.length > 0) {
  console.error(`Name one flow or more of: ${Object.keys(flows).join(', ')}`);
  process.exit(1);
}
await new Promise((done) => server.listen(0, '127.0.0.1', done));
adb('reverse', 'tcp:13000', `tcp:${server.address().port}`);
try {
  const movements = [];
  for (const name of positionals) movements.push(...(await measure(name, flows[name])));
  console.log(table(movements));
} finally {
  adb('reverse', '--remove', 'tcp:13000');
  server.close();
  server.closeAllConnections();
}
