// The pictures of the real map that stand under the captain in the customer
// app's layout tests, by day and by night (`apps/customer/test/map/`):
//
//   node scripts/map-pictures.mjs
//
// It draws `infra/maps/style-*.json` over the tiles of
// `docker compose run --rm --build maps-build`, without the names of the streets, as
// under the captain (`packages/core_maps/lib/src/ride_map.dart`). Run it again
// after a change of the styles or of the signs.
import { existsSync, mkdirSync, readFileSync, readdirSync } from 'node:fs';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..');
const admin = createRequire(path.join(root, 'apps/admin/package.json'));
const { chromium } = admin('@playwright/test');
const tiles = path.join(root, '.maps/out');
const styles = path.join(root, 'infra/maps');
const libraries = {
  gl: path.join(root, 'apps/admin/node_modules/maplibre-gl/dist'),
  pmtiles: path.join(root, 'apps/admin/node_modules/pmtiles/dist'),
};
const build = existsSync(tiles)
  ? readdirSync(tiles)
      .filter((name) => /^\d+$/.test(name))
      .sort()
      .at(-1)
  : undefined;
if (!build) throw new Error('No tiles: run `docker compose run --rm --build maps-build` first.');

// The piece that `apps/customer/test/ride_map_picture.dart` lays them over.
const PIECE = { center: [37.0468, 36.5852], zoom: 16, width: 1600, height: 1900 };

const server = createServer((request, answer) => {
  const url = decodeURIComponent(request.url.split('?')[0]);
  if (url === '/') {
    answer.setHeader('content-type', 'text/html');
    return answer.end('<!doctype html><body style="margin:0"><div id="map"></div>');
  }
  if (url.startsWith('/style-')) {
    const maps = `http://127.0.0.1:${server.address().port}/maps`;
    return answer.end(
      readFileSync(path.join(styles, url), 'utf8')
        .replaceAll('{{MAPS_URL}}', maps)
        .replaceAll('{{BUILD}}', build),
    );
  }
  const [, folder, ...rest] = url.split('/');
  const inTiles = path.join(tiles, ...rest);
  const file = libraries[folder]
    ? path.join(libraries[folder], ...rest)
    : url.includes('/sprites/')
      ? path.join(styles, 'sprites', path.basename(url))
      : inTiles;
  if (!existsSync(file)) return answer.writeHead(404).end();
  const data = readFileSync(file);
  if (/\.m?js$/.test(file)) answer.setHeader('content-type', 'text/javascript');
  const range = /bytes=(\d+)-(\d+)/.exec(request.headers.range ?? '');
  if (!range) return answer.end(data);
  const [from, to] = [Number(range[1]), Math.min(Number(range[2]), data.length - 1)];
  answer.writeHead(206, { 'content-range': `bytes ${from}-${to}/${data.length}` });
  answer.end(data.subarray(from, to + 1));
}).listen(0, '127.0.0.1');
await new Promise((resolve) => server.once('listening', resolve));

const output = path.join(root, 'apps/customer/test/map');
mkdirSync(output, { recursive: true });
const browser = await chromium.launch({
  args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'],
});
try {
  for (const look of ['day', 'night']) {
    const page = await browser.newPage({
      viewport: { width: PIECE.width, height: PIECE.height },
      deviceScaleFactor: 2,
    });
    const errors = [];
    page.on('pageerror', (error) => errors.push(error.message));
    page.on('response', (response) => {
      if (response.status() === 404 && !response.url().endsWith('favicon.ico'))
        errors.push(`missing: ${response.url()}`);
    });
    await page.goto(`http://127.0.0.1:${server.address().port}/`);
    await page.addScriptTag({ url: '/pmtiles/pmtiles.js' });
    await page.evaluate(
      async ({ piece, look }) => {
        const { window, document } = globalThis;
        const { Map: GlMap, addProtocol } = await import('/gl/maplibre-gl.mjs');
        addProtocol('pmtiles', new window.pmtiles.Protocol().tile);
        const container = document.getElementById('map');
        container.style.cssText = `width:${piece.width}px;height:${piece.height}px`;
        const map = new GlMap({
          container,
          style: `/style-${look}.json`,
          center: piece.center,
          zoom: piece.zoom,
          attributionControl: false,
          fadeDuration: 0,
        });
        await new Promise((resolve) => map.once('load', resolve));
        map.setLayoutProperty('street-names', 'visibility', 'none');
        await new Promise((resolve) => map.once('idle', resolve));
      },
      { piece: PIECE, look },
    );
    if (errors.length) throw new Error(errors.join('\n'));
    await page.screenshot({ path: path.join(output, `${look}.jpg`), type: 'jpeg', quality: 80 });
    await page.close();
  }
} finally {
  await browser.close();
  server.close();
}
