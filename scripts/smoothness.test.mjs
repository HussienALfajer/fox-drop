import assert from 'node:assert/strict';
import { test } from 'node:test';

import { hitches } from './smoothness.mjs';

const found = (dart) => hitches(dart).map(({ line, text }) => `${line} ${text}`);

test('it refuses every widget that fades by a layer', () => {
  for (const widget of [
    'Opacity',
    'AnimatedOpacity',
    'SliverOpacity',
    'SliverAnimatedOpacity',
    'FadeTransition',
    'SliverFadeTransition',
    'ShaderMask',
  ]) {
    assert.deepEqual(found(`return ${widget}(\n  child: child,\n);`), [`1 ${widget}`]);
  }
});

test('it refuses the whole MediaQuery, and not one measure of it', () => {
  assert.deepEqual(found('final a = 1;\nfinal m = MediaQuery.of(context);'), ['2 MediaQuery.of']);
  assert.deepEqual(found('MediaQuery.maybeOf(context)'), ['1 MediaQuery.maybeOf']);
  assert.deepEqual(found('MediaQuery.sizeOf(context); MediaQuery(data: data)'), []);
});

test('a reason right above it is enough', () => {
  assert.deepEqual(found('// smooth: one icon.\nOpacity('), []);
  assert.deepEqual(found('// smooth: one icon,\n// and rare.\nOpacity('), []);
});

test('a reason that is empty, further up or for something else is not', () => {
  assert.deepEqual(found('// smooth:\nOpacity('), ['2 Opacity']);
  assert.deepEqual(found('// smooth: one icon.\nfinal a = 1;\nOpacity('), ['3 Opacity']);
  assert.deepEqual(found('// It goes.\nOpacity('), ['2 Opacity']);
});

test('it passes over comments and names that only look alike', () => {
  assert.deepEqual(found('/// Like Opacity(opacity: 1).\nStillFade('), []);
  assert.deepEqual(found('withOpacity(0.5); context.pushOpacity(offset)'), []);
});
