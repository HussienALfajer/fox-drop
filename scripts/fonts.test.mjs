import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterEach, beforeEach, describe, it } from 'node:test';

import { FontsError, main, syncFonts, withKeyFile } from './fonts.mjs';

const KEY =
  '-----BEGIN OPENSSH PRIVATE KEY-----\nTHE-SECRET-KEY-BODY\n-----END OPENSSH PRIVATE KEY-----';
const FONT = Buffer.from('the real font bytes');
const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');

let root;
beforeEach(() => {
  root = mkdtempSync(path.join(os.tmpdir(), 'fonts-'));
  mkdirSync(path.join(root, 'scripts'));
  writeFileSync(path.join(root, 'scripts', 'fonts.sha256'), `${sha256(FONT)}  Font-Bold.ttf\n`);
});
afterEach(() => rmSync(root, { recursive: true, force: true }));

// A stand-in for the clone of the private repository: writes the given files into dir.
const cloneWith = (files) => (dir) => {
  mkdirSync(dir, { recursive: true });
  for (const [name, bytes] of Object.entries(files)) writeFileSync(path.join(dir, name), bytes);
};
const fetched = () => path.join(root, '.fonts', 'Font-Bold.ttf');

describe('fonts', () => {
  it('copies the fonts into .fonts/ when their hashes match', () => {
    syncFonts({ root, env: {}, clone: cloneWith({ 'Font-Bold.ttf': FONT }) });
    assert.deepEqual(readFileSync(fetched()), FONT);
  });

  it('does not fetch again when .fonts/ already holds the right files', () => {
    syncFonts({ root, env: {}, clone: cloneWith({ 'Font-Bold.ttf': FONT }) });
    syncFonts({
      root,
      env: {},
      clone: () => assert.fail('fetched although the fonts were present'),
    });
  });

  it('refuses a file whose hash does not match, and copies nothing', () => {
    assert.throws(
      () => syncFonts({ root, env: {}, clone: cloneWith({ 'Font-Bold.ttf': 'other bytes' }) }),
      (error) =>
        error instanceof FontsError &&
        /Font-Bold\.ttf/.test(error.message) &&
        /hash/.test(error.message),
    );
    assert.equal(existsSync(fetched()), false);
  });

  it('refuses a file missing from the repository', () => {
    assert.throws(
      () => syncFonts({ root, env: {}, clone: cloneWith({}) }),
      (error) => error instanceof FontsError && /Font-Bold\.ttf/.test(error.message),
    );
  });

  it('reports a failed fetch in one message, without a stack or the key', () => {
    const lines = [];
    const code = main({
      root,
      env: { FONTS_DEPLOY_KEY: KEY },
      clone: () => {
        throw new Error(`git failed with ${KEY}`);
      },
      log: (line) => lines.push(line),
    });
    assert.equal(code, 1);
    const output = lines.join('\n');
    assert.match(output, /Could not fetch the fonts/);
    assert.match(output, /FONTS_DEPLOY_KEY/, 'says how to give access');
    assert.doesNotMatch(output, /\n\s+at /, 'no stack');
    assert.doesNotMatch(output, /THE-SECRET-KEY-BODY/);
  });

  it('keeps the key in a private file only while the fetch runs', () => {
    let keyFile;
    assert.throws(() =>
      withKeyFile(KEY, (file) => {
        keyFile = file;
        assert.equal(readFileSync(file, 'utf8').trim(), KEY);
        throw new Error('the fetch failed');
      }),
    );
    assert.equal(existsSync(keyFile), false);
    assert.equal(existsSync(path.dirname(keyFile)), false);
  });
});
