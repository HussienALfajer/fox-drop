// Brings a screen of the customer app into each of its named states on a phone,
// takes a picture of each and puts them on one sheet, and records its movements
// (`node scripts/local-run.mjs screens <screen>`). The app's requests are
// answered here, so neither Docker nor the local server is needed.
//
// A screen is a file beside this one:
//
//   opened: a text that says the app has opened, before the first step
//   states: { name: {
//     shows,    the text that says the state is there: a string or a RegExp
//     steps,    what is done after the app has opened (steps.mjs)
//     answers,  rules before the usual answers (smoothness/server.mjs)
//     running,  the orders on their way
//     guest,    true: signed out
//     empty,    true: comes only while the app keeps nothing (each state of an emulator starts so)
//     kept,     true: the app was open before, with the usual answers
//   } }
//   moves: { name: { …the same, does, least } }, where `does` is the step recorded
//     and `least` how little of the screen moves in it (pictures.mjs, `strip`)
import { spawn } from 'node:child_process';
import { mkdirSync, rmSync } from 'node:fs';
import path from 'node:path';
import { setTimeout as sleep } from 'node:timers/promises';
import { parseArgs } from 'node:util';

import { answers, session } from '../smoothness/answers.mjs';
import { ADB, APP, adb, capture, nodes, shell } from '../smoothness/phone.mjs';
import { answerApart } from '../smoothness/server.mjs';
import { changed, save, settle, sheet, strip } from './pictures.mjs';
import { press } from './steps.mjs';

const MODES = { day: 'Day', night: 'Night', small: '360×640, text at 130%' };
const AS_IT_IS = 'as-it-is';
/** What every screen of the app stands on: its first tab. */
const OPENED = /^علامة التبويب 1/;

const fits = (wanted, text) =>
  wanted instanceof RegExp
    ? text.split(' / ').some((line) => wanted.test(line)) || wanted.test(text)
    : text.split(' / ').includes(wanted) || text === wanted;

/** Which states, movements and modes the arguments ask for. */
export function chosen({ states, moves = {} }, args) {
  const { values, positionals } = parseArgs({
    args,
    allowPositionals: true,
    options: { modes: { type: 'string' }, serial: { type: 'string' }, photos: { type: 'string' } },
  });
  const known = [...Object.keys(states), ...Object.keys(moves)];
  const unknown = positionals.filter((name) => !known.includes(name));
  if (unknown.length > 0)
    throw new Error(`no state «${unknown.join(', ')}». There are: ${known.join(', ')}`);
  if (values.serial && values.modes)
    throw new Error("a real phone's settings are never changed: it is taken as it is");
  const modes = values.serial ? [AS_IT_IS] : (values.modes?.split(',') ?? Object.keys(MODES));
  const strange = modes.filter((mode) => mode !== AS_IT_IS && !MODES[mode]);
  if (strange.length > 0)
    throw new Error(`no mode «${strange.join(', ')}». There are: ${Object.keys(MODES).join(', ')}`);
  const of = (all) =>
    Object.keys(all).filter((name) => positionals.length === 0 || positionals.includes(name));
  return { states: of(states), moves: of(moves), modes };
}

/** Looks until a text is on the screen; else says what was there. */
export async function waitFor(wanted, look, seconds = 25) {
  const end = Date.now() + seconds * 1000;
  let all;
  let problem;
  do {
    // Reading fails for a moment while the phone opens the app or changes its size.
    try {
      [all, problem] = [await look(), ''];
    } catch (error) {
      [all, problem] = [[], ` (${error.message})`];
    }
    const found = all.find(({ text }) => fits(wanted, text));
    if (found) return found;
    await sleep(100);
  } while (Date.now() < end);
  const shown = all.map(({ text }) => text.slice(0, 60)).join(' · ');
  throw new Error(`${wanted} did not come. The screen shows ${shown || `nothing${problem}`}`);
}

/** A program of a slow emulator that "isn't responding" stands over the app until it is closed. */
function clearTheWay() {
  const [, app] = /Application Not Responding: ([\w.]+)/.exec(shell('dumpsys window')) ?? [];
  if (app && app !== APP) shell(`am force-stop ${app}`);
}

const look = () => {
  try {
    return nodes();
  } catch (error) {
    if (process.env.ANDROID_SERIAL.startsWith('emulator-')) clearTheWay();
    throw error;
  }
};

/** The last picture taken, which also says how large the screen is. */
let last;
const take = () => (last = capture());

const phone = {
  seen: (text, seconds) => waitFor(text, look, seconds),
  still: () => settle(take),
  /** A text whose middle is between two heights of the screen, 0 to 1. */
  find: (text, from, to) => {
    const { height } = last;
    return look().find(
      (node) => fits(text, node.text) && node.y > from * height && node.y < to * height,
    );
  },
  tap: (x, y) => shell(`input tap ${x} ${y}`),
  type: (text) => shell(`input text ${text}`),
  key: (code) => shell(`input keyevent ${code}`),
  /** The app started again; [anew], with nothing kept but the session. */
  reopen: ({ anew = false } = {}) => {
    stop();
    if (anew) shell(`run-as ${APP} rm -rf files/datastore`);
    open();
  },
  swipe: (from, to, ms) => {
    const { width, height } = last;
    const [x, y1, y2] = [width / 2, from * height, to * height].map(Math.round);
    shell(`input swipe ${x} ${y1} ${x} ${y2} ${ms}`);
  },
};

const size = (small) =>
  small
    ? 'wm size 720x1280; wm density 320; settings put system font_scale 1.3'
    : 'wm size reset; wm density reset; settings put system font_scale 1.0';
const night = (on) => `cmd uimode night ${on ? 'yes' : 'no'}`;
/** An emulator's day, size and text, which a run that was killed leaves changed. */
export const LOOKS_AS_USUAL = `${night(false)}; ${size(false)}`;
const FILM = '/sdcard/fox-move.mp4';
/** The seconds a start may take: 6 as a rule, 26 on a busy computer (2026-12-28). */
const STARTS = 60;
const SIGNALS = ['SIGINT', 'SIGTERM'];

/** What the app keeps on the phone, but for the session: put back before each state. */
const START = 'files/fox-start';
const startOver = () =>
  shell(
    `run-as ${APP} sh -c 'rm -rf files/datastore; [ -d ${START} ] && cp -r ${START} files/datastore; true'`,
  );

const stop = () => shell(`am force-stop ${APP}`);
const open = () => shell(`monkey -p ${APP} -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1`);

export async function screens({ name, serial, emulator, args, out, say }) {
  process.env.ANDROID_SERIAL = serial; // adb reads it
  const { default: screen } = await import(`./${name}.mjs`);
  const wanted = chosen(screen, args);
  const photos = args.find((arg) => arg.startsWith('--photos='))?.slice(9);
  rmSync(out, { recursive: true, force: true });
  mkdirSync(out, { recursive: true });

  const server = await answerApart({ photos });
  // A debug build reads its photos from port 8088 (apps/customer/lib/src/media.dart).
  for (const port of [13000, 8088]) adb('reverse', `tcp:${port}`, `tcp:${server.port}`);
  /** Leaves the phone as it was, whatever of it fails. */
  const leave = () => {
    for (const step of [
      () => emulator && shell(LOOKS_AS_USUAL),
      () => adb('reverse', '--remove', 'tcp:8088'),
      // The emulator's port as `phone` leaves it.
      () => adb('reverse', ...(emulator ? ['tcp:13000', 'tcp:13000'] : ['--remove', 'tcp:13000'])),
    ])
      try {
        step();
      } catch (error) {
        say(`  not put back: ${error.message.split('\n')[0]}`);
      }
  };
  const stopped = () => {
    leave();
    shell(`pkill -INT screenrecord; rm -f ${FILM}`);
    process.exit(130);
  };
  for (const signal of SIGNALS) process.on(signal, stopped);
  // A real phone keeps its own session: a made-up token saved over it would sign it out.
  // After a 503 the app would ask again for 7 s before each request (core_auth, session.dart).
  const signedIn = emulator ? session : [{ path: /\/auth\//, status: 500 }, ...session];
  phone.asked = server.count;
  phone.askedFor = (request, since) =>
    waitFor(request, () => server.asked.slice(since).map((text) => ({ text })));
  const began = Date.now();
  const failures = [];

  /** The app from its start, in a state, up to the text that says so. */
  async function bring({ answers: extra = [], running, steps = [], shows, kept, does }) {
    stop();
    if (emulator) startOver();
    if (kept) {
      await server.answer([...signedIn, ...answers()]);
      open();
      await phone.seen(screen.opened, STARTS);
      await phone.still();
      stop();
    }
    await server.answer([...extra, ...signedIn, ...answers({ running })]);
    open();
    if (steps.length > 0) {
      await phone.seen(screen.opened, STARTS);
      await phone.still();
    }
    for (const step of steps) await step(phone);
    await phone.seen(shows, steps.length > 0 ? undefined : STARTS);
    const { frame, still } = await phone.still();
    if (!still && !does) say('  still moving when its picture was taken');
    return frame;
  }

  /** Signed in, with a place to deliver to and nothing read yet: where each state starts. */
  async function signIn() {
    const failed = { path: /\/restaurants\?/, status: 503 };
    await server.answer([...(emulator ? [failed] : []), ...signedIn, ...answers()]);
    stop();
    if (emulator) shell(`run-as ${APP} rm -rf files/datastore ${START}`);
    open();
    await phone.seen(OPENED, STARTS);
    await phone.still();
    const entry = look().find(({ text }) => text === 'تسجيل الدخول');
    if (!emulator) {
      if (entry) throw new Error('sign in on the phone first, by hand');
      return;
    }
    if (entry) {
      phone.tap(entry.x, entry.y);
      await phone.seen('إرسال الرمز');
      await phone.still();
      phone.type('0944123456');
      await press('إرسال الرمز')(phone);
      await phone.seen(/^أرسلنا الرمز/);
      await phone.still();
      phone.type('123456');
      await phone.seen('استخدم موقعي الحالي', 40); // the panel of places, over the home
      await phone.still();
    }
    await press('استخدم موقعي الحالي')(phone);
    await phone.seen('تعذّر تحميل المطاعم');
    stop();
    shell(`run-as ${APP} cp -r files/datastore ${START}`);
  }

  async function attempt(label, does) {
    const since = Date.now();
    try {
      await does();
      say(`${((Date.now() - since) / 1000).toFixed(0).padStart(4)} s  ${label}`);
      return true;
    } catch (error) {
      const file = path.join(out, `failed-${label.replace(' ', '-')}.png`);
      save(file, capture());
      failures.push(label);
      say(`  FAILED  ${label}: ${error.message}\n          ${file}`);
      return false;
    }
  }

  const taken = Object.fromEntries(wanted.modes.map((mode) => [mode, []]));
  const keep = (mode, state, frame) => {
    const file = path.join(out, `${mode}-${state}.png`);
    save(file, frame);
    taken[mode].push({ name: state, file });
  };

  /** The states of one size. Night comes by the switch, on the same screen as its day. */
  async function pictures(names, small) {
    const modes = wanted.modes.filter((mode) => (mode === 'small') === small);
    if (modes.length === 0) return;
    for (const state of names)
      await attempt(`${modes.join('+')} ${state}`, async () => {
        let frame = await bring(screen.states[state]);
        for (const mode of modes) {
          if (mode === 'night') {
            shell(night(true));
            for (const end = Date.now() + 10_000; changed(frame, capture()) < 0.3;)
              if (Date.now() > end) throw new Error('the night did not come');
            ({ frame } = await phone.still());
          }
          keep(mode, state, frame);
        }
      }).finally(() => modes.includes('night') && shell(night(false)));
  }

  async function record(move) {
    const { does, least, ...state } = screen.moves[move];
    await bring({ ...state, does });
    const go = does.aim ? await does.aim(phone) : () => does(phone);
    const file = path.join(out, `move-${move}.mp4`);
    shell(`rm -f ${FILM}`);
    const recorder = spawn(ADB, ['shell', `screenrecord --bit-rate 12000000 ${FILM}`]);
    const ended = new Promise((done) => recorder.once('exit', done));
    const finish = async () => {
      shell('pkill -INT screenrecord || true');
      await ended;
    };
    try {
      // It records from the moment its file has something in it.
      for (
        const end = Date.now() + 10_000;
        !(Number(shell(`stat -c %s ${FILM} 2>/dev/null || echo 0`)) > 0);
      )
        if (Date.now() > end) throw new Error('the recording did not start');
      await go();
      await phone.still();
      await finish();
      adb('pull', '-q', FILM, file);
    } finally {
      await finish();
      shell(`rm -f ${FILM}`);
    }
    const picture = file.replace('.mp4', '.png');
    say(`         ${await strip(file, picture, least)} ms of movement: ${picture}`);
  }

  try {
    if (emulator) {
      shell('svc power stayon true; wm dismiss-keyguard');
      shell(`${LOOKS_AS_USUAL}; cmd location set-location-enabled true`);
      for (const kind of ['FINE', 'COARSE'])
        shell(`pm grant ${APP} android.permission.ACCESS_${kind}_LOCATION`);
    }
    const guests = wanted.states.filter((state) => screen.states[state].guest);
    const ours = (state) => emulator || !screen.states[state].empty;
    const users = wanted.states.filter((state) => !screen.states[state].guest && ours(state));
    const skipped = wanted.states.filter((state) => !users.includes(state));
    if (!emulator && skipped.length > 0)
      say(`skipped, as they need an app signed out or with nothing kept: ${skipped.join(', ')}`);
    const wantsSmall = wanted.modes.includes('small');
    if (guests.length > 0 && emulator) {
      shell(`pm clear ${APP}`);
      for (const kind of ['FINE', 'COARSE'])
        shell(`pm grant ${APP} android.permission.ACCESS_${kind}_LOCATION`);
      await pictures(guests, false);
      if (wantsSmall) {
        shell(size(true));
        await pictures(guests, true);
        shell(size(false));
      }
    }
    if (users.length + wanted.moves.length > 0 && (await attempt('signing in', signIn))) {
      await pictures(users, false);
      for (const move of wanted.moves) await attempt(`move ${move}`, () => record(move));
      if (wantsSmall && users.length > 0) {
        shell(size(true));
        await pictures(users, true);
      }
    }
  } finally {
    leave();
    for (const signal of SIGNALS) process.off(signal, stopped);
    await server.close();
  }
  const rows = Object.entries(taken)
    .filter(([, all]) => all.length > 0)
    .map(([mode, all]) => ({ title: MODES[mode] ?? 'The phone as it is', pictures: all }));
  if (rows.length > 0) {
    const file = path.join(out, 'sheet.png');
    await sheet(rows, file);
    say(`\nthe sheet: ${file}`);
  }
  if (server.unanswered.size > 0)
    say(`no answer is written for: ${[...server.unanswered].join(', ')}`);
  const count = rows.reduce((sum, row) => sum + row.pictures.length, 0);
  say(`${count} pictures in ${((Date.now() - began) / 60_000).toFixed(1)} min`);
  if (failures.length > 0) throw new Error(`not seen: ${failures.join(', ')}`);
}
