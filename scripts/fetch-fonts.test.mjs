// The brand's font files come from the private repository at one commit, only
// the jobs that ship an app can read them, and none enters this repository.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { after, describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';

import { COMMIT, FONTS, checkBuild, copyFonts } from './fetch-fonts.mjs';

const root = fileURLToPath(new URL('..', import.meta.url));
const scratch = mkdtempSync(path.join(tmpdir(), 'fetch-fonts-'));
after(() => rmSync(scratch, { recursive: true, force: true }));

const git = (cwd, ...args) => execFileSync('git', args, { cwd, encoding: 'utf8' }).trim();
const sha256 = (text) => createHash('sha256').update(text).digest('hex');

/** A stand-in for the private repository's checkout, holding `files`. */
function checkout(name, files) {
  const dir = path.join(scratch, name);
  mkdirSync(dir);
  git(dir, 'init', '--quiet');
  git(dir, 'config', 'core.autocrlf', 'false');
  for (const [file, text] of Object.entries(files)) writeFileSync(path.join(dir, file), text);
  git(dir, 'add', '--all');
  git(dir, '-c', 'user.name=t', '-c', 'user.email=t@t', 'commit', '--quiet', '-m', 'fonts');
  return { dir, commit: git(dir, 'rev-parse', 'HEAD') };
}

describe('the pinned files', () => {
  it('are the three weights and the lira sign in each, at a full commit', () => {
    assert.match(COMMIT, /^[0-9a-f]{40}$/);
    assert.deepEqual(Object.keys(FONTS).sort(), [
      'CoFoSansProArabic-Bold.ttf',
      'CoFoSansProArabic-Book.ttf',
      'CoFoSansProArabic-Medium.ttf',
      'FoxDropLira-Bold.ttf',
      'FoxDropLira-Book.ttf',
      'FoxDropLira-Medium.ttf',
    ]);
    for (const hash of Object.values(FONTS)) assert.match(hash, /^[0-9a-f]{64}$/);
  });
});

describe('copying the files', () => {
  const fonts = { 'A.ttf': sha256('a'), 'B.ttf': sha256('b') };

  it('copies the listed files and nothing else', () => {
    const { dir, commit } = checkout('good', { 'A.ttf': 'a', 'B.ttf': 'b', 'C.ttf': 'c' });
    const to = path.join(scratch, 'good-out');
    copyFonts({ from: dir, to, commit, fonts });
    assert.deepEqual(readdirSync(to).sort(), ['A.ttf', 'B.ttf']);
    assert.equal(readFileSync(path.join(to, 'A.ttf'), 'utf8'), 'a');
  });

  it('refuses a commit other than the pinned one', () => {
    const { dir } = checkout('other', { 'A.ttf': 'a', 'B.ttf': 'b' });
    const to = path.join(scratch, 'other-out');
    assert.throws(() => copyFonts({ from: dir, to, commit: '0'.repeat(40), fonts }), /commit/);
  });

  it('refuses a missing weight and writes nothing', () => {
    const { dir, commit } = checkout('missing', { 'A.ttf': 'a' });
    const to = path.join(scratch, 'missing-out');
    mkdirSync(to);
    assert.throws(() => copyFonts({ from: dir, to, commit, fonts }), /B\.ttf/);
    assert.deepEqual(readdirSync(to), []);
  });

  it('refuses a file whose content is not the pinned one', () => {
    const { dir, commit } = checkout('changed', { 'A.ttf': 'a', 'B.ttf': 'x' });
    const to = path.join(scratch, 'changed-out');
    assert.throws(() => copyFonts({ from: dir, to, commit, fonts }), /B\.ttf/);
  });
});

describe('checking a build', () => {
  const fonts = { 'A.ttf': sha256('a'), 'B.ttf': sha256('b') };
  const assets = 'flutter_assets/packages/core_ui/fonts';

  const folder = (name, files) => {
    const dir = path.join(scratch, name);
    mkdirSync(path.join(dir, 'data', assets), { recursive: true });
    for (const [file, text] of Object.entries(files))
      writeFileSync(path.join(dir, 'data', assets, file), text);
    return dir;
  };

  it('accepts a folder that holds every font', () => {
    checkBuild(folder('build-good', { 'A.ttf': 'a', 'B.ttf': 'b' }), fonts);
  });

  it('refuses a folder without one, and says what to run', () => {
    const build = folder('build-bad', { 'A.ttf': 'a' });
    assert.throws(() => checkBuild(build, fonts), /B\.ttf[\s\S]*node scripts\/fetch-fonts\.mjs/);
  });

  it('reads the names an APK lists', () => {
    const apk = path.join(scratch, 'app.apk');
    writeFileSync(apk, `PK assets/${assets}/A.ttf PK assets/${assets}/B.ttf`);
    checkBuild(apk, fonts);
    writeFileSync(apk, `PK assets/${assets}/A.ttf PK`);
    assert.throws(() => checkBuild(apk, fonts), /B\.ttf/);
  });
});

describe('this public repository', () => {
  it('tracks no font file, embedded ones included', () => {
    const tracked = git(root, 'ls-files').split('\n');
    assert.deepEqual(
      tracked.filter((file) => /\.(ttf|otf|ttc|woff2?|eot)$/i.test(file)),
      [],
    );
    // A font's data address, then the start of a WOFF2, WOFF, OTF and TTF file
    // in base64. git grep exits 1 when nothing matches, which is what is wanted.
    const embedded =
      '(data:(font|application/(x-)?font)[^,]*;base64,|d09GMg|d09GRg|T1RUTw|AAEAAAA[A-Za-f]A[QI])';
    assert.throws(
      () => git(root, 'grep', '-lE', embedded, '--', ':!scripts/fetch-fonts.test.mjs'),
      { status: 1 },
    );
  });

  const workflow = readFileSync(path.join(root, '.github/workflows/ci.yml'), 'utf8');
  const jobs = Object.fromEntries(
    workflow
      .slice(workflow.indexOf('\njobs:'))
      .split(/\n(?= {2}[\w-]+:\s*(?:#.*)?\n)/)
      .slice(1)
      .map((text) => [text.trim().split(':')[0], text]),
  );
  // Only main may use the staging environment, so no pull request, a fork's
  // included, runs a job that receives the key.
  const mainOnly = (job) =>
    /\n {4}environment:( staging|\n {6}name: staging)\n/.test(job) &&
    job.includes("\n    if: github.event_name == 'push' && github.ref == 'refs/heads/main' && ");

  it('gives the key to the jobs of the staging environment only', () => {
    const readers = Object.entries(jobs).filter(([, job]) => job.includes('FONTS_DEPLOY_KEY'));
    assert.ok(readers.length > 0, 'no job reads the key');
    // A variable set for the whole workflow would reach every job.
    const head = workflow.slice(0, workflow.indexOf('\njobs:'));
    assert.ok(!head.includes('FONTS_DEPLOY_KEY'), 'the key is set for the whole workflow');
    for (const [name, job] of readers) assert.ok(mainOnly(job), name);
    const files = git(root, 'grep', '-l', 'FONTS_DEPLOY_KEY', '--', '.github').split('\n');
    assert.deepEqual(files, ['.github/workflows/ci.yml']);
    assert.throws(() => git(root, 'grep', '-l', 'pull_request_target', '--', '.github'), {
      status: 1,
    });
  });

  it('reads every job of the workflow, whatever its name', () => {
    assert.ok(jobs.e2e && jobs.lint && !jobs.lint.includes('\n  e2e:'));
  });

  for (const name of ['staging-apks', 'staging-ios', 'staging-windows'])
    it(`${name} fetches the fonts before it builds and checks the build after`, () => {
      const job = jobs[name];
      const fetch = job.indexOf('uses: ./.github/actions/brand-fonts');
      const build = job.indexOf('flutter build');
      const check = job.indexOf('fetch-fonts.mjs --check=');
      assert.ok(fetch > 0 && fetch < build && build < check);
    });
});
