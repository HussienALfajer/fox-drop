// The pictures of a phone's screen: when it stands still, the PNG, the sheet of
// all of them, and the frames of a recording side by side.
/* global document, OffscreenCanvas -- what `strip` runs in the browser */
import { readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import path from 'node:path';
import { crc32, deflateSync } from 'node:zlib';

/** The PNG of a picture of four bytes a point. */
export function png({ width, height, pixels }) {
  const rows = Buffer.alloc((width * 3 + 1) * height);
  for (let y = 0, to = 0, from = 0; y < height; y++) {
    to++; // no filter
    for (let x = 0; x < width; x++, from += 4) {
      rows[to++] = pixels[from];
      rows[to++] = pixels[from + 1];
      rows[to++] = pixels[from + 2];
    }
  }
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
    chunk('IDAT', deflateSync(rows, { level: 3 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

/** The share of the points that differ, over one in 37. */
export function changed(one, other) {
  if (one.width !== other.width || one.height !== other.height) return 1;
  let [points, differ] = [0, 0];
  for (let at = 0; at < one.pixels.length; at += 37 * 4, points++)
    for (let c = 0; c < 3; c++)
      if (Math.abs(one.pixels[at + c] - other.pixels[at + c]) > 8) {
        differ++;
        break;
      }
  return differ / points;
}

/**
 * Takes the screen until three pictures in a row are the same but for a small
 * part, since a fox or a wait mark never stops. After [seconds] it is taken as
 * it is, and `still` is false.
 */
export async function settle(take, { seconds = 8, part = 0.02 } = {}) {
  const end = Date.now() + seconds * 1000;
  let frame = await take();
  for (let same = 0; same < 2;) {
    if (Date.now() > end) return { frame, still: false };
    const next = await take();
    same = changed(frame, next) <= part ? same + 1 : 0;
    frame = next;
  }
  return { frame, still: true };
}

/** A page of the browser the web apps' tests use. The installed Chrome plays the recordings. */
async function page(options, use) {
  const admin = path.resolve(import.meta.dirname, '../../apps/admin/package.json');
  const { chromium } = createRequire(admin)('@playwright/test');
  const browser = await chromium.launch(options);
  try {
    return await use(await browser.newPage({ viewport: { width: 1960, height: 600 } }));
  } finally {
    await browser.close();
  }
}

const HEAD = `<style>
  body { margin: 0; padding: 12px; background: #777; color: #fff; font: 14px sans-serif }
  h2 { margin: 10px 0 6px; font-size: 18px }
  section { display: flex; flex-wrap: wrap; gap: 10px; align-items: flex-start }
  figure { margin: 0 } img, canvas { display: block; margin-top: 3px }
</style>`;

/** One picture of [rows]: { title, pictures: [{ name, file }] }. */
export const sheet = (rows, out) =>
  page({}, async (tab) => {
    const image = ({ name, file }) =>
      `<figure>${name}<img width="230" src="data:image/png;base64,${readFileSync(file, 'base64')}"></figure>`;
    await tab.setContent(
      HEAD +
        rows
          .map(
            ({ title, pictures }) =>
              `<h2>${title}</h2><section>${pictures.map(image).join('')}</section>`,
          )
          .join(''),
    );
    await tab.screenshot({ path: out, fullPage: true });
  });

/**
 * The frames of the part of a recording in which something moves, side by side:
 * more than [least] of its 6318 squares, since a fox or a wait mark never stops.
 */
export const strip = (video, out, least = 60) =>
  page({ channel: 'chrome' }, async (tab) => {
    await tab.setContent(`${HEAD}<section></section>`);
    const span = await tab.evaluate(
      async ({ src, least }) => {
        const film = document.createElement('video');
        film.muted = true;
        film.src = src;
        await new Promise((done, failed) => {
          film.onloadeddata = done;
          film.onerror = () => failed(new Error(film.error.message));
        });
        const at = async (time) => {
          film.currentTime = Math.min(time, film.duration - 0.001);
          await new Promise((done) => (film.onseeked = done));
        };
        const small = new OffscreenCanvas(54, 117).getContext('2d', { willReadFrequently: true });
        const look = () => {
          small.drawImage(film, 0, 0, 54, 117);
          return small.getImageData(0, 0, 54, 117).data;
        };
        let [first, last, before] = [film.duration, 0, null];
        for (let time = 0; time < film.duration; time += 1 / 30) {
          await at(time);
          const now = look();
          let differ = 0;
          for (let i = 0; before && i < now.length; i += 4)
            if (Math.abs(now[i] - before[i]) + Math.abs(now[i + 1] - before[i + 1]) > 16) differ++;
          if (differ > least) [first, last] = [Math.min(first, time), time];
          before = now;
        }
        if (last === 0) return null;
        const from = Math.max(0, first - 1 / 30);
        const count = Math.min(24, Math.ceil((last - from) * 30) + 2);
        for (let i = 0; i < count; i++) {
          const time = from + ((last + 1 / 30 - from) * i) / (count - 1);
          await at(time);
          const canvas = document.createElement('canvas');
          [canvas.width, canvas.height] = [
            306,
            Math.round((306 * film.videoHeight) / film.videoWidth),
          ];
          canvas.style.width = '153px';
          canvas.getContext('2d').drawImage(film, 0, 0, canvas.width, canvas.height);
          const figure = document.createElement('figure');
          figure.append(`${Math.round((time - from) * 1000)} ms`, canvas);
          document.querySelector('section').append(figure);
        }
        return Math.round((last - from) * 1000);
      },
      { src: `data:video/mp4;base64,${readFileSync(video, 'base64')}`, least },
    );
    if (span === null) throw new Error('nothing moves in the recording');
    await tab.screenshot({ path: out, fullPage: true });
    return span;
  });

export const save = (file, frame) => writeFileSync(file, png(frame));
