// Answers the customer app in place of the server, by rules: the first one whose
// path and method fit. `measure.mjs` and `scripts/screens/` put the phone's port
// 13000 here.
//
//   { path: RegExp, method: 'GET|PUT', body }  this answer
//   { …, status: 503 } or { …, refuse: true }  a failure
//   { …, delay: 60_000, body }                 an answer that comes late
//   { …, drop: true }                          no connection
//   { …, merge }                               the server's own answer with these fields
//   { …, made: 'quote' }                       a quote of the lines that were sent,
//   { …, made: 'quote', lastGone: true }       the last of them no longer sold
import { once } from 'node:events';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { Worker, parentPort, workerData } from 'node:worker_threads';

import { png } from '../screens/pictures.mjs';
import { quoteOf } from './answers.mjs';

/** A photo where none is given: food on a plate, of 960 × 540, with something in every part. */
function drawnPhoto([table, food]) {
  const [width, height] = [960, 540];
  const pixels = Buffer.alloc(width * height * 4, 255);
  for (let y = 0; y < height; y++)
    for (let x = 0; x < width; x++) {
      const from = Math.hypot(x - width / 2, y - height / 2);
      const colour = from < 130 ? food : from < 200 ? [244, 238, 228] : table;
      const grain = 14 * Math.sin(x / 9 + Math.sin(y / 23) * 3) * Math.cos(y / 11);
      for (let c = 0; c < 3; c++) pixels[(y * width + x) * 4 + c] = colour[c] + grain - 14;
    }
  return png({ width, height, pixels });
}
const DISHES = [
  [
    [120, 82, 60],
    [214, 120, 48],
  ],
  [
    [70, 92, 88],
    [196, 70, 46],
  ],
  [
    [172, 134, 92],
    [118, 146, 62],
  ],
];

/** The photos of a folder, or drawn ones. */
export const photosOf = (folder) =>
  folder && existsSync(folder)
    ? readdirSync(folder)
        .sort() // Linux lists them in an order of its own
        .map((name) => readFileSync(path.join(folder, name)))
    : DISHES.map(drawnPhoto);

/**
 * The same server in a thread of its own, without [onward]: it goes on answering
 * while this one waits for adb.
 */
export async function answerApart(options) {
  const thread = new Worker(new URL(import.meta.url), { workerData: { apart: options } });
  const asked = [];
  const unanswered = new Set();
  const [{ port }] = await once(thread, 'message');
  let taken;
  thread.on('message', ({ request, missing }) => {
    if (request) asked.push(request);
    else if (missing) unanswered.add(missing);
    else taken();
  });
  const tell = (rules) =>
    new Promise((done) => {
      taken = done;
      thread.postMessage(rules);
    });
  return {
    port,
    asked,
    unanswered,
    /** Done once the thread answers by them. */
    answer: tell,
    /** How many requests came until now: those still on their way from the thread too. */
    count: async () => {
      await tell(null);
      return asked.length;
    },
    close: () => thread.terminate(),
  };
}

/** With [onward], the port of the real server, what no rule answers goes on to it. */
export async function answerServer({ photos: folder, onward, port = 0, tell = () => {} } = {}) {
  const photos = photosOf(folder);
  const asked = [];
  const unanswered = new Set();
  let rules = [];

  const server = http.createServer(async (request, response) => {
    const { url, method, headers } = request;
    const json = (status, body) => {
      response.writeHead(status, {
        'content-type': status < 400 ? 'application/json' : 'application/problem+json',
        'server-time': Date.now(),
      });
      response.end(JSON.stringify(body));
    };
    const problem = (status) => json(status, { type: 'about:blank', title: 'made up', status });
    if (url.startsWith('/media/')) {
      // The same key is always the same photo.
      const sum = [...url].reduce((all, letter) => all + letter.charCodeAt(0), 0);
      return response.end(photos[sum % photos.length]);
    }
    asked.push(`${method} ${url}`);
    tell({ request: `${method} ${url}` });
    const fits = rules.filter(
      (each) => each.path.test(url) && (!each.method || each.method.split('|').includes(method)),
    );
    if (fits[0]?.delay) await new Promise((done) => setTimeout(done, fits[0].delay).unref());
    // One that only delays leaves the answer to the next.
    const answers = ['body', 'status', 'refuse', 'drop', 'merge', 'made'];
    const rule = fits.find((each) => !each.delay || answers.some((key) => key in each));
    if (rule?.drop) return request.destroy();
    if (rule?.refuse || rule?.status) return problem(rule.status ?? 503);
    // A name, not a function: rules are sent to the server's own thread.
    if (rule?.made === 'quote') {
      const sent = Buffer.concat(await request.toArray());
      return json(200, quoteOf(JSON.parse(sent), rule));
    }
    if (rule?.body !== undefined) return json(200, rule.body);
    if (!onward) {
      unanswered.add(`${method} ${url}`);
      tell({ missing: `${method} ${url}` });
      return problem(404);
    }
    const passed = http.request(
      { host: '127.0.0.1', port: onward, path: url, method, headers },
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
    passed.on('error', () => request.destroy());
    request.pipe(passed);
  });
  server.listen(port, '127.0.0.1');
  await once(server, 'listening');

  return {
    port: server.address().port,
    /** Every request so far, but the photos: `GET /v1/…`. */
    asked,
    /** What no rule answered. */
    unanswered,
    /** The rules from now on. */
    answer: (next) => {
      rules = next;
    },
    close: () => {
      server.close();
      server.closeAllConnections();
    },
  };
}

if (workerData?.apart) {
  const server = await answerServer({
    ...workerData.apart,
    tell: (message) => parentPort.postMessage(message),
  });
  parentPort.on('message', (rules) => {
    if (rules) server.answer(rules);
    parentPort.postMessage({});
  });
  parentPort.postMessage({ port: server.port });
}
