// Flutter's own time of each frame, from the VM service of a profile build, and
// what the frames of one movement say (docs/performance/customer-app.md).
import { APP, adb, shell, wait } from './phone.mjs';

/** The time of one frame at 120 Hz, in ms. */
export const BUDGET = 1000 / 120;

/** With [paused], after `startPaused`: the app goes on once its frames are listened to. */
export async function connect({ paused = false } = {}) {
  let url;
  for (let tries = 0; tries < 80 && !url; tries++) {
    const pid = shell(`pidof ${APP} || true`).trim();
    const log = pid ? adb('logcat', '-d', `--pid=${pid}`, '-s', 'flutter') : '';
    url = [...log.matchAll(/listening on http:\/\/127\.0\.0\.1:(\d+)\/([^/\s]+)\//g)].at(-1);
    if (!url) await wait(250);
  }
  if (!url) throw new Error('No VM service: is the installed app a profile build?');
  const port = adb('forward', 'tcp:0', `tcp:${url[1]}`).trim();
  const socket = new WebSocket(`ws://127.0.0.1:${port}/${url[2]}/ws`);
  await new Promise((done, failed) => {
    socket.onopen = done;
    socket.onerror = failed;
  });
  const frames = [];
  let asked = 0;
  const ask = (method, params = {}) =>
    new Promise((done, failed) => {
      const id = String(++asked);
      const hear = ({ data }) => {
        const answer = JSON.parse(data);
        if (answer.id !== id) return;
        socket.removeEventListener('message', hear);
        if (answer.error) failed(new Error(`${method}: ${answer.error.message}`));
        else done(answer.result);
      };
      socket.addEventListener('message', hear);
      socket.send(JSON.stringify({ jsonrpc: '2.0', id, method, params }));
    });
  socket.onmessage = ({ data }) => {
    const event = JSON.parse(data).params?.event;
    if (event?.extensionKind !== 'Flutter.Frame') return;
    const { build, raster } = event.extensionData;
    frames.push({ build: build / 1000, raster: raster / 1000 });
  };
  await ask('streamListen', { streamId: 'Extension' });
  if (paused) {
    const { isolates } = await ask('getVM');
    for (const { id } of isolates) await ask('resume', { isolateId: id });
  }
  return {
    /** The frames since the last call. */
    take: () => frames.splice(0),
    close: () => {
      socket.close();
      adb('forward', '--remove', `tcp:${port}`);
    },
  };
}

const column = (values) => {
  const sorted = values.toSorted((a, b) => a - b);
  return { p99: sorted[Math.floor(0.99 * sorted.length)] ?? 0, max: sorted.at(-1) ?? 0 };
};

/** A frame is late when its build or its raster takes longer than one frame has. */
export function stats(frames) {
  const late = frames.filter((frame) => Math.max(frame.build, frame.raster) > BUDGET);
  const build = column(frames.map((frame) => frame.build));
  const raster = column(frames.map((frame) => frame.raster));
  const share = (100 * late.length) / (frames.length || 1);
  const result =
    frames.length < 40
      ? 'too few frames to judge'
      : share > 3
        ? '**hitches**'
        : Math.max(build.max, raster.max) > 16.7
          ? 'one slow frame'
          : 'smooth';
  return { frames: frames.length, build, raster, share, result };
}

const ms = ({ p99, max }) => `${p99.toFixed(1)} / ${max.toFixed(1)}`;

/** The rows for a slice file: [[name, frames]]. */
export const table = (movements) =>
  [
    '| Step | Frames | Build p99 / max (ms) | Raster p99 / max (ms) | Late | Result |',
    '| --- | --- | --- | --- | --- | --- |',
    ...movements.map(([name, frames]) => {
      const { build, raster, share, result, frames: count } = stats(frames);
      return `| \`${name}\` | ${count} | ${ms(build)} | ${ms(raster)} | ${share.toFixed(1)}% | ${result} |`;
    }),
  ].join('\n');
