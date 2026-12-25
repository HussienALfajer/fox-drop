// The committed outputs are what `pnpm generate:tokens` writes, and the owner's
// page is complete and stands alone.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { describe, it } from 'node:test';

import { outputs } from '../src/outputs.mjs';
import { allRoles, load } from '../src/tokens.mjs';

const values = load();
const { tokens, ar } = values;
const files = outputs(values);
const PAGE = 'packages/tokens/generated/values.html';

describe('the committed outputs', () => {
  it('are the three the apps, the web and the owner read', () => {
    assert.deepEqual(Object.keys(files).sort(), [
      'packages/core_ui/lib/src/generated/tokens.dart',
      'packages/tokens/generated/tokens.css',
      PAGE,
    ]);
  });

  for (const [file, text] of Object.entries(files))
    it(`${file} is current: run pnpm generate:tokens after a change`, () => {
      const committed = readFileSync(new URL(`../../../${file}`, import.meta.url), 'utf8');
      assert.ok(committed === text, `${file} is stale: run pnpm generate:tokens and commit it`);
    });
});

describe('the page of the values', () => {
  const page = files[PAGE];

  it('shows every token', () => {
    const names = [
      ...Object.keys(tokens.base).map((name) => `base-${name}`),
      ...Object.keys(allRoles(tokens)),
      'scrim',
      'float',
      ...['type', 'space', 'radius', 'size', 'stroke', 'duration', 'curve', 'spring'].flatMap(
        (group) => Object.keys(tokens[group]).map((name) => `${group}-${name}`),
      ),
      ...Object.keys(tokens.font.weights).map((name) => `weight-${name}`),
      ...tokens.pairs.map((pair) => `${pair.text}/${pair.on}`),
      ...Object.keys(tokens.apps).map((name) => `app-${name}`),
    ];
    assert.deepEqual(
      names.filter((name) => !page.includes(`data-token="${name}"`)),
      [],
    );
  });

  it('shows every sample', () => {
    for (const sample of Object.values(ar.samples)) assert.ok(page.includes(sample), sample);
  });

  it('is Arabic, right to left', () => {
    assert.match(page, /<html lang="ar" dir="rtl"/);
  });

  it('loads nothing from the network', () => {
    assert.doesNotMatch(page, /https?:|\bsrc="|@import|url\(|<link|fetch\(|import\(/);
    for (const [, target] of page.matchAll(/href="([^"]*)"/g)) assert.match(target, /^#/);
  });

  it('has no unfilled placeholder and no missing value', () => {
    assert.doesNotMatch(page, /\{\{|\}\}|undefined|\bNaN\b|\[object/);
  });
});
