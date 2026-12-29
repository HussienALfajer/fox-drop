// The phone that measure.mjs presses. Nothing is pressed or read unless the
// customer app's development build is the one in front: the phone itself checks
// it right before each input, since a press meant for the app can land in
// whatever opened over it.
import { execFileSync } from 'node:child_process';
import { existsSync } from 'node:fs';
import path from 'node:path';

export const APP = 'com.foxdrop.customer.dev';

const inSdk = path.join(process.env.LOCALAPPDATA ?? '', 'Android/Sdk/platform-tools/adb.exe');
export const ADB = existsSync(inSdk) ? inSdk : 'adb';
const NOT_OURS = 'NOT-OUR-APP';
const GUARD = `g() { dumpsys window 2>/dev/null | grep -q "mCurrentFocus=.*${APP}/" || { echo ${NOT_OURS}; exit 9; }; }; `;

export const adb = (...args) =>
  execFileSync(ADB, args, { encoding: 'utf8', maxBuffer: 1 << 28, env: process.env });

/** The screen as it is now, four bytes a point. */
export function capture() {
  const raw = execFileSync(ADB, ['exec-out', 'screencap'], { maxBuffer: 1 << 28 });
  const [width, height] = [raw.readUInt32LE(0), raw.readUInt32LE(4)];
  return { width, height, pixels: raw.subarray(raw.length - width * height * 4) };
}

/** Adds the check before each `input` of a shell line. */
export const guarded = (line) => GUARD + line.replace(/\binput /g, 'g; input ');

export function shell(line) {
  if (!/\binput /.test(line) && line !== 'g') return adb('shell', line);
  try {
    return adb('shell', line === 'g' ? GUARD + line : guarded(line));
  } catch (error) {
    if (!String(error.stdout).includes(NOT_OURS)) throw error;
    throw new Error('Stopped: the app is not in front, and nothing was pressed.', { cause: error });
  }
}

export const wait = (ms) => new Promise((done) => setTimeout(done, ms));

/** A new start of the app, with the phone's log emptied first. */
export async function restart() {
  shell(`am force-stop ${APP}`);
  shell('logcat -c');
  shell(`monkey -p ${APP} -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1`);
  await wait(5000);
}

/** A new start that waits, before its first frame, for `connect` to let it go. */
export function startPaused() {
  shell(`am force-stop ${APP}`);
  shell('logcat -c');
  shell(`am start -n ${APP}/com.foxdrop.customer.MainActivity --ez start-paused true`);
}

/** What the screen shows, with the middle and the size of each. Reading it costs frames. */
export function nodes() {
  shell('g');
  const xml = adb(
    'exec-out',
    'rm -f /sdcard/w.xml; uiautomator dump /sdcard/w.xml >/dev/null 2>&1; cat /sdcard/w.xml 2>/dev/null; rm -f /sdcard/w.xml',
  );
  return [...xml.matchAll(/<node [^>]*>/g)].flatMap(([node]) => {
    const value = (name) => new RegExp(` ${name}="([^"]*)"`).exec(node)?.[1] ?? '';
    const text = value('text') || value('content-desc') || value('hint');
    const box = /\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]/.exec(value('bounds'));
    if (!text || !box) return [];
    const [left, top, right, bottom] = box.slice(1).map(Number);
    return [
      {
        text: text.replaceAll('&#10;', ' / '),
        x: (left + right) >> 1,
        y: (top + bottom) >> 1,
        w: right - left,
        h: bottom - top,
      },
    ];
  });
}
