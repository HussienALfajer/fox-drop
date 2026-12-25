// Reads the values (tokens.json) with their Arabic (ar.json) and checks them:
// the generator writes nothing while `check` finds a fault.
import { readFileSync } from 'node:fs';

const read = (file) => JSON.parse(readFileSync(new URL(`../${file}`, import.meta.url), 'utf8'));

export const load = () => ({ tokens: read('tokens.json'), ar: read('ar.json') });

export const MODES = ['day', 'night'];

/** The groups of plain tokens: one Arabic entry per name, one variable each. */
export const GROUPS = ['type', 'space', 'radius', 'size', 'stroke', 'duration', 'curve', 'spring'];

/** What each value of an app names. */
export const APP_VALUES = {
  main: 'roles',
  'on-main': 'roles',
  'main-height': 'size',
  'button-height': 'size',
  'button-edge': 'roles',
  'smallest-text': 'type',
  'card-radius': 'radius',
  'card-padding': 'space',
  'badge-height': 'size',
};

/** The apps that may use the orange action (owner, 2026-12-24). */
const ORANGE_APPS = ['customer', 'merchant'];
const EXCEPTION_MIN_SIZE = 19;

/** Every role by its name, out of its group. */
export const allRoles = (tokens) => Object.assign({}, ...Object.values(tokens.roles));

/** A role's colour in `mode`, as #rrggbb. */
export const hex = (tokens, role, mode) => tokens.base[allRoles(tokens)[role][mode]];

const luminance = (colour) =>
  [1, 3, 5]
    .map((at) => parseInt(colour.slice(at, at + 2), 16) / 255)
    .map((part) => (part <= 0.04045 ? part / 12.92 : ((part + 0.055) / 1.055) ** 2.4))
    .reduce((sum, part, i) => sum + part * [0.2126, 0.7152, 0.0722][i], 0);

/** The WCAG contrast of two colours, cut to two decimals. */
export function ratio(one, other) {
  const [light, dark] = [luminance(one), luminance(other)].sort((a, b) => b - a);
  return Math.floor(((light + 0.05) / (dark + 0.05)) * 100) / 100;
}

/** A pair's contrast by day and by night, what it needs, and whether it meets it. */
export function measure(tokens, pair) {
  const [day, night] = MODES.map((mode) =>
    ratio(hex(tokens, pair.text, mode), hex(tokens, pair.on, mode)),
  );
  const need = tokens.contrast[pair.need];
  return { day, night, need, met: Math.min(day, night) >= need };
}

const PLACEHOLDER = /\{\{([^}]+)\}\}/g;

/** The value a placeholder such as `type.name.size` names, or undefined. */
const lookup = (tokens, at) => at.split('.').reduce((node, key) => node?.[key], tokens);

/** `text` with each `{{group.name}}` replaced by its value. */
export const fill = (text, tokens) =>
  text.replace(PLACEHOLDER, (_, at) => String(lookup(tokens, at)));

/** Every string inside `node`, as [path, text]. */
export const strings = (node, at = '') =>
  typeof node === 'string'
    ? [[at, node]]
    : Object.entries(node).flatMap(([key, child]) => strings(child, at ? `${at}.${key}` : key));

function checkRoles(tokens, errors) {
  const used = new Set();
  const use = (name, by) => {
    if (!tokens.base[name]) errors.push(`${by} names no base value: ${name}`);
    used.add(name);
  };
  for (const [role, value] of Object.entries(allRoles(tokens)))
    for (const mode of MODES) use(value[mode], `${role} by ${mode}`);
  use(tokens.scrim.base, 'scrim');
  use(tokens.float.base, 'float');
  for (const [name, value] of Object.entries(tokens.base)) {
    if (!used.has(name)) errors.push(`no role uses the base value ${name}`);
    if (!/^#[0-9a-f]{6}$/.test(value)) errors.push(`${name} is not a #rrggbb colour: ${value}`);
  }
}

function checkPairs(tokens, errors) {
  for (const pair of tokens.pairs) {
    const name = `${pair.text} on ${pair.on}`;
    const { day, night, need, met } = measure(tokens, pair);
    if (!need) errors.push(`${name}: unknown need ${pair.need}`);
    else if (!met && !pair.decor && !pair.exception)
      errors.push(`${name}: ${day} by day and ${night} by night, needs ${need}`);
    if (!pair.exception) continue;
    // The one exception (design method §5): short bold text on the main action.
    const style = tokens.type[pair.exception.style];
    if (pair.text !== 'on-action' || pair.on !== 'action')
      errors.push(`${name}: only on-action on action may be an exception`);
    if (style?.weight !== 'bold' || style.size < EXCEPTION_MIN_SIZE)
      errors.push(`${name}: the exception needs bold text of at least ${EXCEPTION_MIN_SIZE}`);
    if (pair.exception.apps.some((app) => !ORANGE_APPS.includes(app)))
      errors.push(`${name}: the exception is for ${ORANGE_APPS.join(' and ')} only`);
  }
}

function checkApps(tokens, errors) {
  const groups = { ...tokens, roles: allRoles(tokens) };
  for (const [app, values] of Object.entries(tokens.apps)) {
    for (const [key, group] of Object.entries(APP_VALUES))
      if (typeof values[key] !== 'string' || !groups[group][values[key]])
        errors.push(`${app}: ${key} names no token of ${group}: ${values[key]}`);
    for (const [key, name] of Object.entries(values))
      if (!APP_VALUES[key]) errors.push(`${app}: unknown value ${key}: ${name}`);
    if (!ORANGE_APPS.includes(app) && Object.values(values).some((name) => /action$/.test(name)))
      errors.push(`${app} never uses action`);
  }
}

function checkArabic(tokens, ar, errors) {
  const same = (group, names, texts) => {
    for (const name of names) if (!texts?.[name]) errors.push(`ar.json, ${group}: no ${name}`);
    for (const name of Object.keys(texts ?? {}))
      if (!names.includes(name)) errors.push(`ar.json, ${group}: ${name} is left over`);
  };
  const keys = Object.keys;
  same('base', keys(tokens.base), ar.base);
  same('groups', keys(tokens.roles), ar.groups);
  same('roles', keys(allRoles(tokens)), ar.roles);
  for (const group of GROUPS) same(group, keys(tokens[group]), ar[group]);
  same('weights', keys(tokens.font.weights), ar.weights);
  same('samples', keys(tokens.type), ar.samples);
  same('apps', keys(tokens.apps), ar.apps);
  same('app-values', keys(APP_VALUES), ar['app-values']);
  same('layers', ['scrim', 'float'], ar.layers);
  same(
    'pairs',
    tokens.pairs.map((pair) => `${pair.text}/${pair.on}`),
    ar.pairs,
  );
  for (const pair of tokens.pairs)
    if ((pair.decor || pair.exception) && !ar.pairs[`${pair.text}/${pair.on}`]?.why)
      errors.push(`ar.json, pairs: ${pair.text}/${pair.on} gives no reason`);

  for (const [at, text] of strings(ar)) {
    for (const [, name] of text.matchAll(PLACEHOLDER))
      if (typeof lookup(tokens, name) !== 'number') errors.push(`ar.json, ${at}: no value ${name}`);
    // \p{Nd} is every script's digits: only 0 to 9 are Western (AP §4.7).
    if (/(?![0-9])\p{Nd}/u.test(text)) errors.push(`ar.json, ${at}: a digit is not Western`);
    if (!at.startsWith('samples.') && /[0-9]/.test(text.replace(PLACEHOLDER, '')))
      errors.push(`ar.json, ${at}: a digit is typed, use a placeholder`);
  }
}

/** Every fault in the values and their Arabic, as one line each. */
export function check(tokens, ar) {
  const errors = [];
  checkRoles(tokens, errors);
  // The contrast needs the colours: a missing one is the fault to fix first.
  if (errors.length === 0) checkPairs(tokens, errors);
  checkApps(tokens, errors);
  checkArabic(tokens, ar, errors);
  return errors;
}

const SETTLED = 0.002;

/**
 * A spring of mass 1 let go at rest, from 0 to 1: how long it takes to settle
 * (ms) and its course as evenly spaced points, for CSS `linear()` and the page.
 */
export function springCourse({ stiffness, damping }) {
  const course = [0];
  let [at, speed, last] = [0, 0, 0];
  for (let ms = 1; ms <= 3000; ms += 1) {
    speed += ((1 - at) * stiffness - speed * damping) / 1000;
    at += speed / 1000;
    course.push(at);
    if (Math.abs(1 - at) > SETTLED) last = ms;
  }
  const ms = Math.ceil((last + 1) / 10) * 10;
  const steps = 32;
  const points = Array.from({ length: steps + 1 }, (_, i) =>
    i === steps ? 1 : Number(course[Math.round((i / steps) * ms)].toFixed(3)),
  );
  return { ms, points };
}
