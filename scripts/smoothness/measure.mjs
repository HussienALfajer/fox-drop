// Measures how smooth the customer app's movements are on a phone, and prints
// the table for the slice file (docs/performance/customer-app.md).
//
//   node scripts/smoothness/measure.mjs <flow…> [--rounds=3] [--photos=<folder>]
//
// It needs the local server (`node scripts/local-run.mjs up`), one phone on the
// cable (or its serial in ANDROID_SERIAL) and a profile build on it, signed in:
//
//   flutter build apk --profile --target-platform=android-arm64
//     --android-project-arg=kotlin.incremental=false (Windows, pub cache on another drive)
//     --dart-define=API_BASE_URL=http://127.0.0.1:13000
//     --dart-define=MEDIA_BASE_URL=http://127.0.0.1:13000/media
//
// The phone's port 13000 leads here: `answers.mjs` answers for the server, and
// only the session goes on to it. Each flow starts once to learn where its texts
// are, since reading the screen costs frames, then once for each round.
import { parseArgs } from 'node:util';

import { answers } from './answers.mjs';
import { flows } from './flows.mjs';
import { connect, table } from './frames.mjs';
import { adb, nodes, restart, shell, startPaused, wait } from './phone.mjs';
import { answerServer } from './server.mjs';

const { values, positionals } = parseArgs({
  allowPositionals: true,
  options: {
    rounds: { type: 'string', default: '3' },
    photos: { type: 'string' },
  },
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

/** The start of the app itself, from its first frame. */
async function measureOpening(name, { opens }) {
  const taken = [];
  for (let round = 0; round < Number(values.rounds); round++) {
    startPaused();
    const app = await connect({ paused: true });
    try {
      await wait(opens);
      taken.push(...app.take());
    } finally {
      app.close();
    }
  }
  return [[name, taken]];
}

async function measure(name, flow) {
  server.answer(answers(flow));
  if (flow.opens) return measureOpening(name, flow);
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
const server = await answerServer({ photos: values.photos, onward: 13000 });
adb('reverse', 'tcp:13000', `tcp:${server.port}`);
try {
  const movements = [];
  for (const name of positionals) movements.push(...(await measure(name, flows[name])));
  console.log(table(movements));
} finally {
  adb('reverse', '--remove', 'tcp:13000');
  server.close();
}
