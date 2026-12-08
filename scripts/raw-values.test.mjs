import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { after, describe, it } from 'node:test';

import { ALLOWLIST, inScope, run, scanSource } from './raw-values.mjs';

const kinds = (file, text) => scanSource(file, text).map(({ line, kind }) => `${line} ${kind}`);
const DART = 'apps/customer/lib/src/home.dart';
const TSX = 'apps/admin/src/routes/orders.tsx';
const CSS = 'apps/admin/src/styles.css';

describe('scanSource, Dart', () => {
  it('finds each colour once, with its line', () => {
    const text = [
      'final a = Color(0xFF112233);',
      'final b = Color.fromARGB(255, 1, 2, 3);',
      'final c = Color.fromRGBO(1, 2, 3, 1);',
      'final d = Colors.red;',
    ].join('\n');
    assert.deepEqual(kinds(DART, text), ['1 colour', '2 colour', '3 colour', '4 colour']);
  });

  it('finds each size literal once, with its line', () => {
    const text = [
      'const EdgeInsets.all(16)',
      'const EdgeInsetsDirectional.only(top: 8)',
      'BorderRadius.circular(12)',
      'Radius.circular(4)',
      'const SizedBox(height: 13)',
      'Size(10, 20)',
      'Icon(x, size: 24)',
      'Divider(thickness: 1.5)',
      'BoxConstraints(maxWidth: 400)',
    ].join('\n');
    assert.deepEqual(kinds(DART, text), [
      '1 size',
      '2 size',
      '3 size',
      '4 size',
      '5 size',
      '6 size',
      '7 size',
      '8 size',
      '9 size',
    ]);
  });

  it('finds hand-made text styles', () => {
    const text = [
      'const TextStyle(color: x)',
      'style.copyWith(color: x)',
      'FontWeight.w700',
      "fontFamily: 'Noto'",
    ].join('\n');
    assert.deepEqual(kinds(DART, text), ['1 type', '3 type', '4 type']);
  });

  it('finds a theme read through a variable (DS.5 review)', () => {
    const text = 'final theme = Theme.of(context);\ntheme.colorScheme.primary;\ntheme.textTheme;';
    assert.deepEqual(kinds(DART, text), ['2 material', '3 material']);
  });

  it('finds the Material defaults that bypass the tokens', () => {
    const text = [
      'Icon(Icons.add)',
      'Theme.of(context).colorScheme.primary',
      'Theme.of(context)\n    .textTheme.bodyMedium',
      'ThemeData(useMaterial3: true)',
      'Theme.of(context).extension<FoxColors>()',
    ].join('\n');
    assert.deepEqual(kinds(DART, text), ['1 material', '2 material', '3 material', '5 material']);
  });

  it('never counts a token reference, a zero or Colors.transparent', () => {
    const text = [
      'const EdgeInsets.all(FoxSpace.space16)',
      'Icon(x, size: FoxSize.size24)',
      'const SizedBox(height: 0)',
      'EdgeInsets.only(top: 0.0)',
      'Colors.transparent',
      'final Color color;',
      'FoxColor(1)',
    ].join('\n');
    assert.deepEqual(kinds(DART, text), []);
  });

  it('never counts a commented-out value, but counts one after a URL in a string', () => {
    const text = [
      '// const SizedBox(height: 13)',
      '/* Colors.red',
      '   Color(0xFF000000) */',
      "final url = 'https://x.y'; final c = Colors.red;",
      '/// See [Icons.add].',
    ].join('\n');
    assert.deepEqual(kinds(DART, text), ['4 colour']);
  });
});

describe('scanSource, web', () => {
  it('finds colours in strings', () => {
    const text = [
      "const a = '#ff8800';",
      'const b = "rgba(0, 0, 0, 0.5)";',
      'const c = `oklch(0.7 0.1 50)`;',
      "const d = '#not-a-colour';",
    ].join('\n');
    assert.deepEqual(kinds(TSX, text), ['1 colour', '2 colour', '3 colour']);
  });

  it('finds lengths and colours inside a style string (DS.5 review)', () => {
    const text = [
      "<div style={{ padding: '8px 16px' }} />",
      "<div style={{ border: '1px solid #ccc' }} />",
      "<div style={{ width: 'calc(100% - 12px)', height: '100%' }} />",
      "<div style={{ margin: 'var(--space-4)' }} />",
    ].join('\n');
    assert.deepEqual(kinds(TSX, text), ['1 size', '2 size', '2 colour', '3 size']);
  });

  it('finds Tailwind arbitrary values and style numbers', () => {
    const text = [
      '<div className="p-[13px] text-sm" />',
      '<div className="min-h-[40vh] grid" />',
      '<div style={{ width: 120 }} />',
      "<div style={{ marginTop: '1.5rem' }} />",
    ].join('\n');
    assert.deepEqual(kinds(TSX, text), ['1 size', '2 size', '3 size', '4 size']);
  });

  it('never counts a token class, a variable, a variant or a zero', () => {
    const text = [
      '<div className="p-space-16 bg-bg-canvas" />',
      '<div className="w-[var(--space-16)]" />',
      '<div className="data-[state=open]:p-space-4" />',
      '<div style={{ margin: 0, color: "var(--color-fg-default)" }} />',
      '// <div className="p-[13px]" />',
    ].join('\n');
    assert.deepEqual(kinds(TSX, text), []);
  });

  it('finds CSS colours, lengths and type values, but not variables, selectors or print units', () => {
    const text = [
      '#map { color: #fff; }',
      '.a { padding: 12px; }',
      '.b { font-weight: 700; }',
      '.c { margin: var(--space-16, 4px); width: 4mm; height: 0; }',
      '.d:hover { background: rgb(1 2 3); }',
      '/* .e { padding: 9px; } */',
    ].join('\n');
    assert.deepEqual(kinds(CSS, text), ['1 colour', '2 size', '3 type', '5 colour']);
  });
});

describe('inScope', () => {
  it('scans app and shared package code', () => {
    for (const file of [
      'apps/customer/lib/main.dart',
      'apps/captain/lib/src/home_screen.dart',
      'apps/merchant/lib/src/x.dart',
      'packages/core_maps/lib/src/pin_map.dart',
      'packages/core_ui/lib/src/button.dart',
      'apps/admin/src/routes/orders.tsx',
      'apps/merchant-portal/src/lib/format.ts',
      'apps/merchant-portal/src/components/pin-map.css',
    ])
      assert.equal(inScope(file), true, file);
  });

  it('never scans tests, generated files, the token packages or print styles', () => {
    for (const file of [
      'apps/customer/test/home_test.dart',
      'apps/admin/src/routes/orders.test.tsx',
      'apps/admin/e2e/smoke.spec.ts',
      'apps/admin/src/e2e/x.ts',
      'packages/core_l10n/lib/src/generated/app_localizations.dart',
      'apps/customer/lib/src/x.g.dart',
      'packages/core_api/lib/src/model/order.dart',
      'packages/core_theme/lib/src/theme.dart',
      'packages/design-tokens/build.mjs',
      'apps/merchant-portal/src/receipt-print.css',
      'apps/server/src/index.ts',
      'scripts/verify.mjs',
    ])
      assert.equal(inScope(file), false, file);
  });
});

describe('run, on a git repository', () => {
  const repo = mkdtempSync(path.join(os.tmpdir(), 'raw-values-'));
  after(() => rmSync(repo, { recursive: true, force: true }));
  const git = (...args) =>
    spawnSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@t', ...args], {
      cwd: repo,
      encoding: 'utf8',
    });
  const put = (file, text) => {
    mkdirSync(path.dirname(path.join(repo, file)), { recursive: true });
    writeFileSync(path.join(repo, file), text);
  };
  const list = () => JSON.parse(readFileSync(path.join(repo, ALLOWLIST), 'utf8'));
  const commitAsMain = () => {
    git('add', '--all');
    git('commit', '--quiet', '-m', 'main');
    git('update-ref', 'refs/remotes/origin/main', 'HEAD');
  };
  const A = 'apps/customer/lib/a.dart';

  it('fails on a file with raw values and no entry, and --write lists it', () => {
    git('init', '--quiet');
    put(A, 'Color(1);\nColors.red;\n');
    put('apps/customer/test/a_test.dart', 'Color(1);\n');
    let result = run({ cwd: repo });
    assert.equal(result.ok, false);
    assert.match(result.errors.join('\n'), /apps\/customer\/lib\/a\.dart.*2.*0|new raw value/);
    result = run({ cwd: repo, write: true });
    assert.equal(result.ok, true, result.errors.join('\n'));
    assert.deepEqual(list(), { [A]: 2 });
    assert.equal(run({ cwd: repo }).ok, true);
    commitAsMain();
  });

  it('fails when a count goes above its entry', () => {
    put(A, 'Color(1);\nColors.red;\nColors.blue;\n');
    const result = run({ cwd: repo });
    assert.equal(result.ok, false);
    assert.match(result.errors.join('\n'), /new raw value/);
  });

  it('refuses to raise an entry above origin/main', () => {
    const result = run({ cwd: repo, write: true });
    assert.equal(result.ok, false);
    assert.deepEqual(list(), { [A]: 2 }, 'nothing written');
    writeFileSync(path.join(repo, ALLOWLIST), JSON.stringify({ [A]: 3 }));
    assert.match(run({ cwd: repo }).errors.join('\n'), /origin\/main/);
    writeFileSync(path.join(repo, ALLOWLIST), JSON.stringify({ [A]: 2 }, null, 2) + '\n');
  });

  it('refuses a new entry once origin/main has an allowlist', () => {
    put(A, 'Color(1);\nColors.red;\n');
    put('apps/customer/lib/b.dart', 'Colors.red;\n');
    assert.equal(run({ cwd: repo, write: true }).ok, false);
    writeFileSync(
      path.join(repo, ALLOWLIST),
      JSON.stringify({ [A]: 2, 'apps/customer/lib/b.dart': 1 }),
    );
    assert.match(run({ cwd: repo }).errors.join('\n'), /origin\/main/);
    rmSync(path.join(repo, 'apps/customer/lib/b.dart'));
    writeFileSync(path.join(repo, ALLOWLIST), JSON.stringify({ [A]: 2 }, null, 2) + '\n');
  });

  it('fails when a count goes below its entry, with the --write hint, and --write lowers it', () => {
    put(A, 'Color(1);\n');
    const result = run({ cwd: repo });
    assert.equal(result.ok, false);
    assert.match(result.errors.join('\n'), /--write/);
    assert.equal(run({ cwd: repo, write: true }).ok, true);
    assert.deepEqual(list(), { [A]: 1 });
    commitAsMain();
  });

  it('never allows an entry under packages/core_ui', () => {
    put('packages/core_ui/lib/src/x.dart', 'Colors.red;\n');
    assert.equal(run({ cwd: repo, write: true }).ok, false);
    writeFileSync(
      path.join(repo, ALLOWLIST),
      JSON.stringify({ [A]: 1, 'packages/core_ui/lib/src/x.dart': 1 }),
    );
    assert.match(run({ cwd: repo }).errors.join('\n'), /core_ui/);
    rmSync(path.join(repo, 'packages/core_ui'), { recursive: true });
    writeFileSync(path.join(repo, ALLOWLIST), JSON.stringify({ [A]: 1 }, null, 2) + '\n');
  });

  it('fails when the base ref is required and missing', () => {
    assert.throws(() => run({ cwd: repo, base: 'origin/gone', requireBase: true }), /missing/);
  });

  it('carries the entry of a file renamed by git to its new path', () => {
    git('mv', A, 'apps/customer/lib/renamed.dart');
    const result = run({ cwd: repo, write: true });
    assert.equal(result.ok, true, result.errors.join('\n'));
    assert.deepEqual(list(), { 'apps/customer/lib/renamed.dart': 1 });
    assert.equal(run({ cwd: repo }).ok, true);
  });
});
