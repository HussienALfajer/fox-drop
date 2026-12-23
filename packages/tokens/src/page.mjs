// The owner's page of the values: page.html filled from tokens.json and ar.json.
// Every colour, size and time it draws is a variable of the generated CSS.
import { readFileSync } from 'node:fs';

import { APP_VALUES, MODES, fill, hex, measure, springCourse, strings } from './tokens.mjs';

const escape = (text) => String(text).replace(/[&<>"]/g, (c) => `&#${c.charCodeAt(0)};`);

/** The Arabic file with its placeholders filled, ready for HTML. */
function arabic(ar, tokens) {
  const copy = structuredClone(ar);
  for (const [at, text] of strings(ar)) {
    const keys = at.split('.');
    const last = keys.pop();
    keys.reduce((node, key) => node[key], copy)[last] = escape(fill(text, tokens));
  }
  return copy;
}

const map = (object, draw) =>
  Object.entries(object)
    .map(([name, value]) => draw(name, value))
    .join('\n');

const code = (name) => `<code dir="ltr">${name}</code>`;
const both = (draw) =>
  MODES.map((mode) => `<span class="ground" data-theme="${mode}">${draw(mode)}</span>`).join('');

export function page({ tokens, ar: source, css }) {
  const ar = arabic(source, tokens);
  const t = ar.page;

  /** One value: what it looks like, its name and use, and its numbers. */
  const row = ({ token, look, name, label = token, use, facts = '', kind = '' }) =>
    `<li class="row ${kind}" data-token="${token}"><div class="look">${look}</div><div class="about"><h4>${name}</h4>${code(label)}<p>${use}</p></div><div class="facts">${facts}</div></li>`;
  const number = (value) => `<b class="number">${value}</b>`;

  const colourFacts = (day, night) =>
    [day, night]
      .map(
        ([base, value], i) =>
          `<span class="fact" data-token="base-${base}"><small>${t[MODES[i]]}</small> ${ar.base[base]} ${code(value)}</span>`,
      )
      .join('');
  const colours = map(
    tokens.roles,
    (group, roles) => `<h3>${ar.groups[group]}</h3>
${group === 'states' ? `<p class="lead">${t['states-rule']}</p>` : ''}
<ul class="rows">${map(roles, (role, value) =>
      row({
        token: role,
        look: both(() => `<i class="swatch" style="background:var(--color-${role})"></i>`),
        ...ar.roles[role],
        facts: colourFacts(...MODES.map((mode) => [value[mode], hex(tokens, role, mode)])),
      }),
    )}</ul>`,
  );

  const EDGES = { line: 'thin', outline: 'thin', alarm: 'thick' };
  const STAR =
    '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 2.5l2.9 6.2 6.700.8-5 4.600 1.400 6.700-6-3.400-6 3.400 1.400-6.700-5-4.600 6.700-.8z"/></svg>';
  const sample = ({ text, on, exception }) => {
    const edge = text !== 'alarm' || on === 'surface' ? EDGES[text] : null;
    const style = edge
      ? `box-shadow:inset 0 0 0 var(--stroke-${edge}) var(--color-${text})`
      : `color:var(--color-${text})${exception ? `;font:var(--type-${exception.style})` : ''}`;
    const inside = edge ? '' : text === 'action' ? STAR : t.sample;
    return `<span class="sample" style="background:var(--color-${on});${style}">${inside}</span>`;
  };
  const pairs = tokens.pairs
    .map((pair) => {
      const name = `${pair.text}/${pair.on}`;
      const found = measure(tokens, pair);
      const verdict = (mode) =>
        found[mode] >= found.need
          ? `<span class="verdict met">${t.met}</span>`
          : `<span class="verdict weak">${pair.exception ? t.exception : t.decor}</span>`;
      const { use, why } = ar.pairs[name];
      return `<li class="pair" data-token="${name}"><div class="about"><h4>${use}</h4>${code(`${pair.text} / ${pair.on}`)}${why ? `<p>${why}</p>` : ''}<p>${t.need} ${found.need}</p></div>${MODES.map(
        (mode) =>
          `<div class="try"><span class="ground" data-theme="${mode}">${sample(pair)}</span><span class="result"><small>${t[mode]}</small> ${number(found[mode].toFixed(2))} ${verdict(mode)}</span></div>`,
      ).join('')}</li>`;
    })
    .join('\n');

  const weights = map(
    tokens.font.weights,
    (name, weight) =>
      `<li data-token="weight-${name}" style="font-weight:var(--weight-${name})">${ar.weights[name]} ${number(weight)} ${code(name)}</li>`,
  );
  const type = map(tokens.type, (name, { size, line, weight }) =>
    row({
      token: `type-${name}`,
      look: `<span style="font:var(--type-${name})">${ar.samples[name]}</span>`,
      ...ar.type[name],
      facts: `<span class="fact"><small>${t['type-size']}</small> ${number(size)}</span><span class="fact"><small>${t['type-line']}</small> ${number(line)}</span><span class="fact">${ar.weights[weight]}</span>`,
      kind: 'wide',
    }),
  );

  /** The rows of a group of plain numbers. */
  const numbers = (group, look, shown = (value) => number(value)) =>
    map(tokens[group], (name, value) =>
      row({
        token: `${group}-${name}`,
        look: look(name, value),
        ...ar[group][name],
        facts: shown(value, name),
      }),
    );
  const space = numbers(
    'space',
    (name) => `<i class="bar" style="inline-size:var(--space-${name})"></i>`,
  );
  const size = numbers(
    'size',
    (name) =>
      `<i class="box" style="inline-size:var(--size-${name});block-size:var(--size-${name})"></i>`,
  );
  const radius = numbers(
    'radius',
    (name) => `<i class="corner" style="border-radius:var(--radius-${name})"></i>`,
    (value, name) =>
      name === 'full' ? `<b>${t['radius-full']}</b> ${number(value)}` : number(value),
  );
  const strokes = numbers('stroke', (name) =>
    name.startsWith('icon')
      ? `<svg class="ring" viewBox="0 0 ${tokens.size[name]} ${tokens.size[name]}" style="inline-size:var(--size-${name});stroke-width:var(--stroke-${name})" aria-hidden="true"><circle cx="50%" cy="50%" r="35%"/></svg>`
      : `<i class="stroke" style="block-size:var(--stroke-${name})"></i>`,
  );
  const strength = (alpha) => number(`${Math.round((parseInt(alpha, 16) / 255) * 100)}%`);
  const strengths = (layer) =>
    MODES.map(
      (mode) =>
        `<span class="fact"><small>${t['shadow-strength']}، ${t[mode]}</small> ${strength(layer[mode])}</span>`,
    ).join('');
  const { y, blur, spread } = tokens.float;
  const layers = [
    row({
      token: 'float',
      look: both(() => '<i class="lifted"></i>'),
      label: 'shadow-float',
      ...ar.layers.float,
      facts:
        Object.entries({ drop: y, blur, spread })
          .map(
            ([name, value]) =>
              `<span class="fact"><small>${t[`shadow-${name}`]}</small> ${number(value)}</span>`,
          )
          .join('') + strengths(tokens.float),
    }),
    row({
      token: 'scrim',
      look: both(() => `<i class="veiled">${t.sample}</i>`),
      label: 'color-scrim',
      ...ar.layers.scrim,
      facts: strengths(tokens.scrim),
    }),
  ].join('\n');

  /** A ball that runs its track in the token's own time and curve. */
  const track = (name, time, curve) =>
    `<button type="button" class="play" aria-label="${t.play}: ${name}">${t.play}</button><span class="track"><i style="transition-duration:var(--${time});transition-timing-function:var(--${curve})"></i></span>`;
  const [slowest] = Object.keys(tokens.duration).slice(-1);
  const curves = Object.keys(tokens.curve);
  const duration = numbers(
    'duration',
    (name) => track(ar.duration[name].name, `duration-${name}`, `curve-${curves[0]}`),
    (value) => `${number(value)} <small>${t.ms}</small>`,
  );
  const curve = numbers(
    'curve',
    (name) => track(ar.curve[name].name, `duration-${slowest}`, `curve-${name}`),
    ([x1, y1, x2, y2]) =>
      `<svg class="plot" viewBox="-4 -14 108 118" aria-hidden="true"><path d="M0 100C${x1 * 100} ${100 - y1 * 100} ${x2 * 100} ${100 - y2 * 100} 100 0"/></svg>${code([x1, y1, x2, y2].join(', '))}`,
  );
  const spring = numbers(
    'spring',
    (name) => track(ar.spring[name].name, `spring-${name}-duration`, `spring-${name}-curve`),
    (value) => {
      const { ms, points } = springCourse(value);
      const path = points
        .map(
          (y, i) => `${((i / (points.length - 1)) * 100).toFixed(1)} ${(100 - y * 100).toFixed(1)}`,
        )
        .join('L');
      return `<svg class="plot" viewBox="-4 -14 108 118" aria-hidden="true"><path d="M${path}"/></svg><span class="fact"><small>${t.stiffness}</small> ${number(value.stiffness)}</span><span class="fact"><small>${t.damping}</small> ${number(value.damping)}</span><span class="fact">${number(ms)} <small>${t.ms}</small></span>`;
    },
  );

  const appCell = (key, name) => {
    const group = APP_VALUES[key];
    if (group === 'roles')
      return `<span class="dots">${both(() => `<i class="dot" style="background:var(--color-${name})"></i>`)}</span> ${ar.roles[name].name} ${code(name)}`;
    const value = group === 'type' ? tokens.type[name].size : tokens[group][name];
    return `${number(value)} ${code(`${group}-${name}`)}`;
  };
  const appsHead = map(
    tokens.apps,
    (app) => `<th scope="col" data-token="app-${app}">${ar.apps[app].name}</th>`,
  );
  const appsBody = map(
    APP_VALUES,
    (key) =>
      `<tr><th scope="row">${ar['app-values'][key]}</th>${map(tokens.apps, (app, values) => {
        const differs = values[key] !== tokens.apps.customer[key];
        return `<td${differs ? ' class="differs"' : ''}><small class="app">${ar.apps[app].name}</small>${appCell(key, values[key])}${differs ? `<small class="mark">${t.differs}</small>` : ''}</td>`;
      })}</tr>`,
  );
  const appsNotes = map(
    ar.apps,
    (app, { name, note }) => `<li><h4>${name}</h4><p>${note}</p></li>`,
  );

  const SECTIONS = [
    'colours',
    'contrast',
    'type',
    'space',
    'size',
    'radius',
    'stroke',
    'motion',
    'apps',
  ];
  const nav = SECTIONS.map((id) => `<a href="#${id}">${t[id]}</a>`).join('\n');

  const parts = {
    ...{ css, nav, colours, pairs, weights, type, space, size, radius, strokes, layers },
    ...{ duration, curve, spring, 'apps-head': appsHead, 'apps-body': appsBody },
    'apps-notes': appsNotes,
    family: escape(tokens.font.family),
    ...Object.fromEntries(Object.entries(t).map(([key, text]) => [`page.${key}`, text])),
  };
  return readFileSync(new URL('page.html', import.meta.url), 'utf8').replace(
    /\{\{([^}]+)\}\}/g,
    (_, name) => {
      if (parts[name] === undefined) throw new Error(`page.html: nothing fills ${name}`);
      return parts[name];
    },
  );
}
