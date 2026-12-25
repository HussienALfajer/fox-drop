// The values and their Arabic (design method §2, «Where the apps differ», §5).
// Each rule is tested twice: the committed files follow it, and `check` names
// the fault in a copy that breaks it, so the generator refuses it too.
import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { allRoles, check, load, ratio } from '../src/tokens.mjs';

const { tokens, ar } = load();
const roles = allRoles(tokens);

/** What `check` says about a copy of the files that `change` broke. */
function faults(change) {
  const copy = structuredClone({ tokens, ar });
  change(copy.tokens, copy.ar);
  return check(copy.tokens, copy.ar).join('\n');
}

describe('the values', () => {
  it('pass every check', () => {
    assert.deepEqual(check(tokens, ar), []);
  });

  it('name a base value by day and by night, and use every base value', () => {
    const used = new Set([tokens.scrim.base, tokens.float.base]);
    for (const [name, role] of Object.entries(roles))
      for (const mode of ['day', 'night']) {
        assert.ok(tokens.base[role[mode]], `${name} by ${mode}`);
        used.add(role[mode]);
      }
    assert.deepEqual(
      Object.keys(tokens.base).filter((name) => !used.has(name)),
      [],
    );
    assert.match(
      faults((t) => (t.roles.grounds.canvas.day = 'lilac')),
      /canvas.*lilac/,
    );
    assert.match(
      faults((t) => (t.base.lilac = '#c8a2c8')),
      /lilac/,
    );
  });
});

describe('the contrast', () => {
  it('is WCAG’s, cut down and never rounded up', () => {
    assert.equal(ratio('#000000', '#ffffff'), 21);
    // The two figures the design method cites.
    assert.equal(ratio('#ffffff', '#ff6e31'), 2.79);
    assert.equal(ratio('#c4281c', '#1c1c1c'), 2.97);
  });

  it('is met by every pair by day and by night, or the pair says why not', () => {
    assert.deepEqual(tokens.contrast, { text: 4.5, mark: 3 });
    for (const pair of tokens.pairs) {
      const need = tokens.contrast[pair.need];
      assert.ok(need, `${pair.text} on ${pair.on} needs text or mark`);
      if (pair.decor || pair.exception) continue;
      for (const mode of ['day', 'night']) {
        const found = ratio(tokens.base[roles[pair.text][mode]], tokens.base[roles[pair.on][mode]]);
        assert.ok(found >= need, `${pair.text} on ${pair.on} by ${mode}: ${found} < ${need}`);
      }
    }
    assert.match(
      faults((t) => (t.base.slate = '#c0c8d8')),
      /text-2 on canvas/,
    );
  });

  it('covers the pairs the approved drawings use', () => {
    const listed = new Set(tokens.pairs.map((pair) => `${pair.text}/${pair.on}`));
    for (const pair of [
      ...['canvas', 'surface', 'sunken'].flatMap((on) => [`text/${on}`, `text-2/${on}`]),
      ...['peach', 'ember', 'butter', 'sky'].map((tint) => `text/tint-${tint}`),
      ...['ok', 'warn', 'bad', 'pick', 'outline'].flatMap((text) => [
        `${text}/canvas`,
        `${text}/surface`,
      ]),
      ...['ok', 'warn', 'bad', 'info'].map((state) => `${state}/${state}-ground`),
      'on-pick/pick',
      'on-alarm/alarm',
      'on-action/action',
    ])
      assert.ok(listed.has(pair), pair);
  });

  it('allows white on the orange once: bold, at least 19, two apps only', () => {
    const excepted = tokens.pairs.filter((pair) => pair.exception);
    assert.equal(excepted.length, 1);
    const [{ text, on, exception }] = excepted;
    assert.deepEqual([text, on], ['on-action', 'action']);
    assert.deepEqual(exception.apps, ['customer', 'merchant']);
    const style = tokens.type[exception.style];
    assert.equal(style.weight, 'bold');
    assert.ok(style.size >= 19);
    assert.match(
      faults((t) => (t.type.name.size = 18)),
      /exception/,
    );
    assert.match(
      faults((t) => (t.type.name.weight = 'medium')),
      /exception/,
    );
    assert.match(
      faults((t) => (t.pairs.find((pair) => pair.text === 'text').exception = exception)),
      /exception/,
    );
  });
});

describe('where the apps differ', () => {
  it('uses the orange for the customer and the restaurant only', () => {
    const orange = Object.keys(tokens.apps).filter((app) =>
      Object.values(tokens.apps[app]).some((name) => /action$/.test(name)),
    );
    assert.deepEqual(orange, ['customer', 'merchant']);
    for (const app of ['captain', 'panel'])
      assert.match(
        faults((t) => (t.apps[app].main = 'action')),
        new RegExp(`${app}.*action`),
      );
  });

  it('names existing tokens, never a number', () => {
    assert.deepEqual(Object.keys(tokens.apps), ['customer', 'captain', 'merchant', 'panel']);
    for (const values of Object.values(tokens.apps))
      for (const name of Object.values(values)) assert.equal(typeof name, 'string');
    assert.match(
      faults((t) => (t.apps.panel['main-height'] = 36)),
      /panel.*main-height/,
    );
    assert.match(
      faults((t) => (t.apps.panel.card = 'huge')),
      /panel.*huge/,
    );
  });

  it('keeps the captain’s text at 16 or more', () => {
    assert.equal(tokens.type[tokens.apps.captain['smallest-text']].size, 16);
  });
});

describe('the Arabic', () => {
  it('covers every token and has nothing left over', () => {
    assert.match(
      faults((t, a) => delete a.space.xs),
      /space.*xs/,
    );
    assert.match(
      faults((t, a) => (a.space.huge = a.space.xs)),
      /space.*huge/,
    );
    assert.match(
      faults((t, a) => delete a.pairs['text/canvas']),
      /text\/canvas/,
    );
  });

  it('types no value: digits stand in the samples only, and are Western', () => {
    assert.match(
      faults((t, a) => (a.space.xs.use += ' 4')),
      /digit/,
    );
    assert.match(
      faults((t, a) => (a.samples.body += ' ٤')),
      /Western/,
    );
    assert.match(
      faults((t, a) => (a.space.xs.use += ' {{space.huge}}')),
      /space\.huge/,
    );
  });
});
