// Writes the map's styles (architecture §7.2), their sources, glyphs and
// sprites on our own storage:
// - style.json, for the panel, the portal and the captain app: Protomaps'
//   light basemap with Arabic labels (name:ar, then the local name);
// - style-day.json and style-night.json, for the customer app (CU §11.3): the
//   streets in the design values' colours, with the signs of signs.mjs.
// {{MAPS_URL}} is the environment's /maps address (written by maps-publish)
// and {{BUILD}} the build's folder (written by build.sh). Run after updating
// @protomaps/basemaps, the design values or this file:
// pnpm --filter @fox-drop/infra maps:style
import { mkdirSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { hex, load } from '@fox-drop/tokens/values';
import { layers, namedFlavor } from '@protomaps/basemaps';
import { LOOKS, SIGN, sprite, TREE } from './signs.mjs';

const style = (name, signs, drawn) => ({
  version: 8,
  name,
  glyphs: '{{MAPS_URL}}/{{BUILD}}/fonts/{fontstack}/{range}.pbf',
  sprite: `{{MAPS_URL}}/{{BUILD}}/sprites/${signs}`,
  sources: {
    protomaps: {
      type: 'vector',
      url: 'pmtiles://{{MAPS_URL}}/{{BUILD}}/region.pmtiles',
      attribution: '© OpenStreetMap',
    },
  },
  layers: drawn,
});

export const mapStyle = () =>
  style('FOX DROP', 'light', layers('protomaps', namedFlavor('light'), { lang: 'ar' }));

/** `share` of one colour in another, as CSS mixes them in sRGB. */
const mix = (one, other, share) =>
  `#${[1, 3, 5]
    .map((at) =>
      [one, other]
        .map((colour) => parseInt(colour.slice(at, at + 2), 16))
        .reduce((a, b) => a * share + b * (1 - share)),
    )
    .map((part) => Math.round(part).toString(16).padStart(2, '0'))
    .join('')}`;

/** What the customer's map is drawn in, by day or by night. */
export function colours(look) {
  const { tokens } = load();
  const role = (name) => hex(tokens, name, look);
  const day = look === 'day';
  return {
    grounds: {
      field: role('canvas'),
      land: role(day ? 'sunken' : 'surface'),
      green: mix(role('ok'), role('ok-ground'), day ? 0.22 : 0.12),
      school: role('tint-butter'),
      care: role('bad-ground'),
      rock: day ? role('line') : mix(role('line'), role('surface'), 0.6),
      water: role('tint-sky'),
      houses: role(day ? 'divider' : 'sunken'),
    },
    roads: role(day ? 'surface' : 'line'),
    edge: role(day ? 'divider' : 'canvas'),
    line: role('pick'),
    name: role('text'),
    street: role('text-2'),
    sign: role(SIGN),
    tree: role(TREE),
  };
}

const kinds = (...names) => ['in', ['get', 'kind'], ['literal', names]];
const arabic = ['coalesce', ['get', 'name:ar'], ['get', 'name'], ''];

/** A street follows the ground between two widths that read, from far and near. */
const width = (stops, edge = 0) => [
  'interpolate',
  ['exponential', 2],
  ['zoom'],
  ...stops.flatMap(([zoom, wide]) => [zoom, wide + edge]),
];
const SMALL = [
  [12, 0.4],
  [14.4, 3],
  [16.5, 13],
];
const LARGE = [
  [10, 1.5],
  [14.6, 6],
  [16.4, 21],
];

/** Which sign a place has; one without a sign is not on the map. */
const sign = [
  'case',
  ['==', ['get', 'kind'], 'castle'],
  'castle',
  ['==', ['get', 'kind'], 'place_of_worship'],
  'mosque',
  kinds('park', 'garden'),
  'tree',
  kinds('hospital', 'clinic'),
  'care',
  kinds('school', 'kindergarten', 'college', 'university'),
  'school',
  kinds('marketplace', 'supermarket', 'mall'),
  'shop',
  // OpenStreetMap knows Azaz's markets and roundabouts by their names only.
  ['==', ['slice', arabic, 0, 4], 'سوق '],
  'shop',
  ['==', ['slice', arabic, 0, 5], 'دوار '],
  'ring',
  '',
];

/** The map of the customer app: the layers of the approved drawing. */
export function orderStyle(look) {
  const { grounds, roads, edge, name, street } = colours(look);
  const on = (id, type, from, rest) => ({
    id,
    type,
    source: 'protomaps',
    'source-layer': from,
    ...rest,
  });
  const area = (id, from, colour, ...names) =>
    on(id, 'fill', from, {
      ...(names.length && { filter: kinds(...names) }),
      paint: { 'fill-color': colour },
    });
  const road = (id, names, colour, wide, rest = {}) =>
    on(id, 'line', 'roads', {
      filter: kinds(...names),
      layout: { 'line-cap': 'round', 'line-join': 'round' },
      paint: { 'line-color': colour, 'line-width': wide, ...rest },
    });
  const minor = ['minor_road'];
  const major = ['major_road', 'highway'];
  const words = (font, size) => ({
    'text-field': arabic,
    'text-font': [font],
    'text-size': size,
  });
  const halo = { 'text-halo-color': grounds.land, 'text-halo-width': 1.5 };
  return style(`FOX DROP ${look}`, look, [
    { id: 'ground', type: 'background', paint: { 'background-color': grounds.field } },
    area('built', 'landuse', grounds.land, 'residential', 'industrial', 'commercial'),
    area('green', 'landuse', grounds.green, 'park', 'garden', 'pitch', 'meadow', 'cemetery'),
    area('school', 'landuse', grounds.school, 'school', 'college', 'university'),
    area('care', 'landuse', grounds.care, 'hospital'),
    area('rock', 'landuse', grounds.rock, 'bare_rock'),
    on('water', 'fill', 'water', {
      filter: ['==', ['geometry-type'], 'Polygon'],
      paint: { 'fill-color': grounds.water },
    }),
    on('streams', 'line', 'water', {
      filter: kinds('stream', 'river'),
      paint: { 'line-color': grounds.water, 'line-width': 2 },
    }),
    area('houses', 'buildings', grounds.houses, 'building', 'building_part'),
    road('paths', ['path', 'other'], roads, 2, { 'line-dasharray': [1.5, 2] }),
    road('streets-small-edge', minor, edge, width(SMALL, 2)),
    road('streets-large-edge', major, edge, width(LARGE, 2.5)),
    road('streets-small', minor, roads, width(SMALL)),
    road('streets-large', major, roads, width(LARGE)),
    on('street-names', 'symbol', 'roads', {
      minzoom: 15,
      filter: kinds(...minor, ...major),
      layout: { ...words('Noto Sans Regular', 12), 'symbol-placement': 'line' },
      paint: { 'text-color': street, ...halo, 'text-halo-color': roads },
    }),
    on('places', 'symbol', 'pois', {
      minzoom: 14.4,
      filter: ['all', ['has', 'name'], ['!=', sign, '']],
      layout: {
        ...words('Noto Sans Medium', 13),
        'icon-image': sign,
        // The sign first, then the name, as Arabic is read.
        'text-anchor': 'right',
        'text-offset': [-0.9, 0],
        'text-max-width': 14,
      },
      paint: { 'text-color': name, ...halo },
    }),
    on('towns', 'symbol', 'places', {
      maxzoom: 14.4,
      filter: kinds('locality'),
      layout: words('Noto Sans Medium', 15),
      paint: { 'text-color': name, ...halo },
    }),
  ]);
}

/** Every style by its file, without the ending. */
const WRITTEN = {
  style: mapStyle,
  ...Object.fromEntries(LOOKS.map((look) => [`style-${look}`, () => orderStyle(look)])),
};
export const STYLES = Object.keys(WRITTEN);

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const at = (file) => new URL(file, import.meta.url);
  for (const [name, make] of Object.entries(WRITTEN)) {
    writeFileSync(at(`${name}.json`), `${JSON.stringify(make(), null, 2)}\n`);
  }
  mkdirSync(at('sprites/'), { recursive: true });
  for (const look of LOOKS) {
    for (const [scale, suffix] of [
      [1, ''],
      [2, '@2x'],
    ]) {
      const { index, png } = sprite(look, scale);
      writeFileSync(at(`sprites/${look}${suffix}.json`), `${JSON.stringify(index, null, 2)}\n`);
      writeFileSync(at(`sprites/${look}${suffix}.png`), png);
    }
  }
}
