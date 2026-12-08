import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { after, describe, it } from 'node:test';

import { checkRegistry } from './registry-check.mjs';

const token = (value) => ({ $type: 'number', $value: value });

// A small repository that agrees with itself; each test breaks one thing.
function fixture(change = () => {}) {
  const files = {
    'docs/design/registry.json': {
      components: [
        { name: 'Icon/plus', kind: 'core', status: 'coded', code: ICON },
        { name: 'Button', kind: 'core', status: 'coded', code: BUTTON },
        { name: 'Chip', kind: 'core', status: 'approved', code: null },
        { name: '_Slot', kind: 'private', status: 'approved', code: null },
      ],
      tokens: {
        collections: {
          Palette: { variables: { 'palette/white': 'k' } },
          Color: { variables: { 'color/bg/canvas': 'k' } },
          Scale: { variables: { 'space/4': 'k' } },
          Type: { variables: { 'font/size/14': 'k' } },
        },
        textStyles: { 'body/md': 'k' },
      },
    },
    'packages/design-tokens/tokens/palette.json': { palette: { white: token('#fff') } },
    'packages/design-tokens/tokens/color.light.json': {
      color: { bg: { canvas: token('{palette.white}') } },
    },
    'packages/design-tokens/tokens/color.dark.json': {
      color: { bg: { canvas: token('{palette.white}') } },
    },
    'packages/design-tokens/tokens/scale.json': { space: { 4: token(4) } },
    'packages/design-tokens/tokens/type.json': { font: { size: { 14: token(14) } } },
    'packages/design-tokens/tokens/text-styles.json': { text: { body: { md: token({}) } } },
    'packages/design-tokens/tokens/icons.json': { icons: { plus: { glyph: 'M 0 0' } } },
    'packages/core_ui/lib/core_ui.dart':
      "library;\n\nexport 'src/button.dart';\nexport 'src/fox_icon.dart';\n",
    'packages/core_ui/lib/src/button.dart':
      'class FoxButton extends StatelessWidget {}\nclass _Inner extends StatelessWidget {}\n',
    'packages/core_ui/lib/src/fox_icon.dart': 'class FoxIcon extends StatelessWidget {}\n',
  };
  change(files);
  const root = mkdtempSync(path.join(os.tmpdir(), 'registry-'));
  roots.push(root);
  for (const [file, content] of Object.entries(files)) {
    mkdirSync(path.dirname(path.join(root, file)), { recursive: true });
    const text = typeof content === 'string' ? content : JSON.stringify(content, null, 2);
    writeFileSync(path.join(root, file), text);
  }
  return checkRegistry({ root }).join('\n');
}
const ICON = { name: 'FoxIcon', path: 'packages/core_ui/lib/src/fox_icon.dart' };
const BUTTON = { name: 'FoxButton', path: 'packages/core_ui/lib/src/button.dart' };
const roots = [];
after(() => roots.forEach((root) => rmSync(root, { recursive: true, force: true })));
const registry = (files) => files['docs/design/registry.json'];

describe('the registry matches the code and the tokens', () => {
  it('holds on the real repository', () => {
    assert.deepEqual(checkRegistry({ root: path.resolve('.') }), []);
  });

  it('holds on the fixture', () => {
    assert.equal(fixture(), '');
  });

  it('fails when a coded entry names a class its file does not declare', () => {
    const errors = fixture((files) => {
      files['packages/core_ui/lib/src/button.dart'] = 'class FoxOther extends StatelessWidget {}\n';
    });
    assert.match(errors, /FoxButton/);
  });

  it('fails when a coded entry has no code, a private entry is coded or a status is unknown', () => {
    assert.match(
      fixture((files) => {
        registry(files).components[1].code = null;
      }),
      /Button/,
    );
    assert.match(
      fixture((files) => {
        Object.assign(registry(files).components[3], { status: 'coded', code: BUTTON });
      }),
      /_Slot/,
    );
    assert.match(
      fixture((files) => {
        registry(files).components[2].status = 'done';
      }),
      /Chip/,
    );
  });

  it('fails when an exported widget has no coded entry', () => {
    const errors = fixture((files) => {
      files['packages/core_ui/lib/src/button.dart'] += 'class FoxChip extends StatefulWidget {}\n';
    });
    assert.match(errors, /FoxChip/);
  });

  it('fails when a variable or a text style is only in the registry or only in the tokens', () => {
    assert.match(
      fixture((files) => {
        registry(files).tokens.collections.Scale.variables['space/8'] = 'k';
      }),
      /space\/8/,
    );
    assert.match(
      fixture((files) => {
        files['packages/design-tokens/tokens/color.dark.json'].color.bg.surface = token('x');
      }),
      /color\/bg\/surface/,
    );
    assert.match(
      fixture((files) => {
        registry(files).tokens.textStyles['body/lg'] = 'k';
      }),
      /body\/lg/,
    );
  });

  it('fails when an icon is only in icons.json, only in the registry, or not coded by FoxIcon', () => {
    assert.match(
      fixture((files) => {
        files['packages/design-tokens/tokens/icons.json'].icons.minus = { glyph: 'M 0 0' };
      }),
      /minus/,
    );
    assert.match(
      fixture((files) => {
        registry(files).components.push({
          name: 'Icon/heart',
          kind: 'core',
          status: 'coded',
          code: ICON,
        });
      }),
      /heart/,
    );
    assert.match(
      fixture((files) => {
        Object.assign(registry(files).components[0], { status: 'approved', code: null });
      }),
      /Icon\/plus/,
    );
  });
});
