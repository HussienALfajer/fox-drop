import assert from 'node:assert/strict';
import { mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { describe, it } from 'node:test';

import { readResults, saveTokens, tokenFiles } from './save-tokens.mjs';

// The checksum of prelude.js's fox.pack.
function pack(data) {
  const text = JSON.stringify(data);
  let sum = 5381;
  for (let i = 0; i < text.length; i++) sum = (sum * 33 + text.charCodeAt(i)) % 4294967296;
  return { sum, data };
}

const code = (name) => {
  const parts = name.split('/');
  const camel = parts
    .flatMap((part) => part.split('-'))
    .map((part, i) => (i === 0 ? part : part[0].toUpperCase() + part.slice(1)))
    .join('');
  return { WEB: `var(--${parts.join('-')})`, ANDROID: camel, iOS: camel };
};
const variable = (name, type, scopes, values) => ({
  name,
  type,
  scopes,
  codeSyntax: code(name),
  values,
});

// A small export of «Fox Drop · Tokens»: the five results of fox.exportTokens().
function results() {
  return [
    pack({
      collections: ['Palette', 'Color', 'Scale', 'Type'],
      textStyles: [
        {
          name: 'body/md-underline',
          description: 'The inline link.',
          fontName: { family: 'Noto Sans Arabic', style: 'Medium' },
          fontSize: 13,
          lineHeight: { unit: 'PIXELS', value: 17 },
          letterSpacing: { unit: 'PERCENT', value: 0 },
          textDecoration: 'UNDERLINE',
          textDecorationOffset: { unit: 'PIXELS', value: 4 },
          textDecorationThickness: { unit: 'PIXELS', value: 1.5 },
          textDecorationSkipInk: false,
          bound: {
            fontFamily: 'Type/font/family/base',
            fontSize: 'Type/font/size/13',
            fontWeight: 'Type/font/weight/medium',
            lineHeight: 'Type/font/line-height/13',
          },
        },
      ],
    }),
    pack({
      collection: 'Palette',
      modes: ['Value'],
      variables: [
        variable('palette/ivory', 'COLOR', [], { Value: '#FFFAED' }),
        variable('palette/black', 'COLOR', [], { Value: '#0E0E0E' }),
        variable('palette/red/50', 'COLOR', [], { Value: '#FDECEA' }),
      ],
    }),
    pack({
      collection: 'Color',
      modes: ['Light', 'Dark'],
      variables: [
        variable('color/bg/canvas', 'COLOR', ['FRAME_FILL', 'SHAPE_FILL'], {
          Light: { alias: 'Palette/palette/ivory' },
          Dark: { alias: 'Palette/palette/black' },
        }),
      ],
    }),
    pack({
      collection: 'Scale',
      modes: ['Value'],
      variables: [
        variable('space/16', 'FLOAT', ['GAP'], { Value: 16 }),
        variable('radius/full', 'FLOAT', ['CORNER_RADIUS'], { Value: 9999 }),
      ],
    }),
    pack({
      collection: 'Type',
      modes: ['Value'],
      variables: [
        variable('font/family/base', 'STRING', ['FONT_FAMILY'], { Value: 'Noto Sans Arabic' }),
        variable('font/weight/medium', 'FLOAT', ['FONT_WEIGHT'], { Value: 500 }),
        variable('font/size/13', 'FLOAT', ['FONT_SIZE'], { Value: 13 }),
        variable('font/line-height/13', 'FLOAT', ['LINE_HEIGHT'], { Value: 17 }),
      ],
    }),
  ];
}

const parsed = (files) =>
  Object.fromEntries(Object.entries(files).map(([name, text]) => [name, JSON.parse(text)]));

describe('save-tokens', () => {
  it('writes the six DTCG files', async () => {
    const files = await tokenFiles(results());
    assert.deepEqual(Object.keys(files).sort(), [
      'color.dark.json',
      'color.light.json',
      'palette.json',
      'scale.json',
      'text-styles.json',
      'type.json',
    ]);
  });

  it('refuses a result whose checksum does not match its data', async () => {
    const bad = results();
    bad[1].data.variables[0].values.Value = '#000000';
    await assert.rejects(tokenFiles(bad), /checksum/);
  });

  it('refuses an export with a collection missing', async () => {
    await assert.rejects(
      tokenFiles(results().filter((result) => result.data.collection !== 'Scale')),
      /Scale/,
    );
  });

  it('keeps an alias as a reference and writes both colour modes', async () => {
    const files = parsed(await tokenFiles(results()));
    assert.equal(files['color.light.json'].color.bg.canvas.$value, '{palette.ivory}');
    assert.equal(files['color.dark.json'].color.bg.canvas.$value, '{palette.black}');
    assert.equal(files['color.light.json'].color.bg.canvas.$type, 'color');
  });

  it('writes colours, dimensions, weights and families in DTCG 2025.10', async () => {
    const files = parsed(await tokenFiles(results()));
    const ivory = files['palette.json'].palette.ivory;
    assert.equal(ivory.$type, 'color');
    assert.equal(ivory.$value.colorSpace, 'srgb');
    assert.equal(ivory.$value.hex, '#fffaed');
    assert.equal(ivory.$value.components.length, 3);
    assert.equal(files['palette.json'].palette.red['50'].$value.hex, '#fdecea');
    assert.deepEqual(files['scale.json'].space['16'], {
      $type: 'dimension',
      $value: { value: 16, unit: 'px' },
      $extensions: {
        'com.figma': {
          codeSyntax: { ANDROID: 'space16', WEB: 'var(--space-16)', iOS: 'space16' },
          scopes: ['GAP'],
        },
      },
    });
    assert.deepEqual(files['type.json'].font.weight.medium.$value, 500);
    assert.equal(files['type.json'].font.weight.medium.$type, 'fontWeight');
    assert.equal(files['type.json'].font.family.base.$type, 'fontFamily');
    assert.equal(files['type.json'].font.family.base.$value, 'Noto Sans Arabic');
  });

  it('writes a text style as a typography token of references, with its decoration', async () => {
    const style = parsed(await tokenFiles(results()))['text-styles.json'].text.body['md-underline'];
    assert.equal(style.$type, 'typography');
    assert.equal(style.$description, 'The inline link.');
    assert.deepEqual(style.$value, {
      fontFamily: '{font.family.base}',
      fontSize: '{font.size.13}',
      fontWeight: '{font.weight.medium}',
      letterSpacing: { value: 0, unit: 'px' },
      lineHeight: '{font.line-height.13}',
    });
    assert.deepEqual(style.$extensions['com.figma'].textDecoration, {
      line: 'underline',
      offset: { value: 4, unit: 'px' },
      thickness: { value: 1.5, unit: 'px' },
      skipInk: false,
    });
  });

  it('refuses a variable without its three code names', async () => {
    const bad = results();
    delete bad[3].data.variables[0].codeSyntax.ANDROID;
    bad[3] = pack(bad[3].data);
    await assert.rejects(tokenFiles(bad), /space\/16.*code/);
  });

  it('refuses a text style with a value not bound to a variable', async () => {
    const bad = results();
    delete bad[0].data.textStyles[0].bound.fontSize;
    bad[0] = pack(bad[0].data);
    await assert.rejects(tokenFiles(bad), /body\/md-underline.*fontSize/);
  });

  it('reads results saved one per file or as one list', () => {
    const folder = mkdtempSync(path.join(tmpdir(), 'save-tokens-in-'));
    try {
      const [first, ...rest] = results();
      writeFileSync(path.join(folder, 'a.json'), JSON.stringify(first));
      writeFileSync(path.join(folder, 'b.json'), JSON.stringify(rest));
      writeFileSync(path.join(folder, 'notes.txt'), 'ignored');
      assert.equal(readResults(folder).length, 5);
    } finally {
      rmSync(folder, { recursive: true, force: true });
    }
  });

  it('changes nothing on a second save of the same export, in any order', async () => {
    const target = mkdtempSync(path.join(tmpdir(), 'save-tokens-out-'));
    try {
      const first = await saveTokens(results(), target);
      assert.equal(first.length, 6);
      const before = Object.fromEntries(
        readdirSync(target).map((file) => [file, readFileSync(path.join(target, file), 'utf8')]),
      );
      const shuffled = results().reverse();
      shuffled[1].data.variables.reverse();
      shuffled[1] = pack(shuffled[1].data);
      assert.deepEqual(await saveTokens(shuffled, target), []);
      for (const [file, text] of Object.entries(before))
        assert.equal(readFileSync(path.join(target, file), 'utf8'), text, file);
    } finally {
      rmSync(target, { recursive: true, force: true });
    }
  });
});

// A result of fox.exportIcons() (scripts/figma/export-icons.js).
const icons = (problems = []) =>
  pack({
    icons: [
      { name: 'plus', glyph: 'M 4 12 L 20 12 M 12 20 L 12 11', ember: 'M 12 11 L 12 4' },
      {
        name: 'chevron-left',
        glyph: 'M 15 19 L 9 12 L 10.44 10.31',
        ember: 'M 10.44 10.31 L 15 5',
      },
    ],
    problems,
  });

describe('save-tokens with the icons', () => {
  it('writes icons.json, by name, with the glyph and the ember of each', async () => {
    const files = parsed(await tokenFiles([...results(), icons()]));
    assert.deepEqual(files['icons.json'], {
      icons: {
        'chevron-left': { ember: 'M 10.44 10.31 L 15 5', glyph: 'M 15 19 L 9 12 L 10.44 10.31' },
        plus: { ember: 'M 12 11 L 12 4', glyph: 'M 4 12 L 20 12 M 12 20 L 12 11' },
      },
    });
  });

  it('writes only icons.json from an export of the icons alone', async () => {
    assert.deepEqual(Object.keys(await tokenFiles([icons()])), ['icons.json']);
  });

  it('writes no icons.json from an export of the tokens alone', async () => {
    assert.ok(!('icons.json' in (await tokenFiles(results()))));
  });

  it('refuses an icons result that reports a problem', async () => {
    await assert.rejects(
      tokenFiles([icons(['plus/glyph: has a fill'])]),
      /plus\/glyph: has a fill/,
    );
  });

  it('refuses an icon without its ember or with a name twice', async () => {
    const missing = icons();
    delete missing.data.icons[0].ember;
    await assert.rejects(tokenFiles([pack(missing.data)]), /plus: no ember/);
    const twice = icons();
    twice.data.icons.push({ ...twice.data.icons[0] });
    await assert.rejects(tokenFiles([pack(twice.data)]), /plus: two icons/);
  });
});
