// Fetches the licensed CoFo Sans Pro Arabic files the goldens render with into .fonts/
// (git-ignored) and checks each against scripts/fonts.sha256. The files live in the private
// repository FONTS_REPO, never in this public one (docs/code/infra.md, "Fonts").
//
//   node scripts/fonts.mjs
//
// In CI the read-only deploy key comes in FONTS_DEPLOY_KEY; locally git's own GitHub sign-in
// (`gh auth login`) is used. The key goes to a private temporary file only while git runs,
// never to the output, a URL or the command line.
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import {
  copyFileSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

export const FONTS_REPO = 'HussienALfajer/fox-drop-fonts';
// github.com's SSH host key, from `gh api meta` (.ssh_keys).
const GITHUB_HOST_KEY =
  'github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl';

export class FontsError extends Error {}

const sha256 = (file) => createHash('sha256').update(readFileSync(file)).digest('hex');

function readManifest(root) {
  return readFileSync(path.join(root, 'scripts', 'fonts.sha256'), 'utf8')
    .split('\n')
    .filter((line) => line.trim())
    .map((line) => {
      const [hash, name] = line.trim().split(/\s+\*?/);
      return { hash, name };
    });
}

// Runs fn with the key in a file only this user can read, and removes it afterwards.
export function withKeyFile(key, fn) {
  const dir = mkdtempSync(path.join(os.tmpdir(), 'fonts-key-'));
  try {
    const file = path.join(dir, 'key');
    writeFileSync(file, `${key.trim()}\n`, { mode: 0o600 });
    return fn(file);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

function withoutKey(env) {
  const rest = { ...env };
  delete rest.FONTS_DEPLOY_KEY;
  return rest;
}

function git(args, env) {
  const result = spawnSync('git', args, {
    encoding: 'utf8',
    // git and ssh read the key from its file only: it stays out of their environment.
    env: { ...withoutKey(process.env), ...env, GIT_TERMINAL_PROMPT: '0' },
  });
  if (result.status !== 0) {
    // git's reason, such as "Permission denied (publickey)" or "Repository not found".
    const lines = (result.stderr || String(result.error ?? ''))
      .split('\n')
      .filter((line) => line.trim());
    const reason = lines.find((line) => /denied|not found|fatal/i.test(line)) ?? lines[0];
    throw new Error(reason?.trim() || `git exited with ${result.status}`);
  }
}

// Clones the fonts repository into dir: over SSH with the deploy key in CI, else over HTTPS
// with git's own credentials.
function cloneFonts(dir, env) {
  const key = env.FONTS_DEPLOY_KEY;
  // A pull request from a fork gets no secrets: say so rather than try git's sign-in.
  if (!key && env.CI) throw new Error('FONTS_DEPLOY_KEY is empty in CI');
  if (!key)
    return git(['clone', '--depth=1', '--quiet', `https://github.com/${FONTS_REPO}.git`, dir], {});
  return withKeyFile(key, (keyFile) => {
    const knownHosts = path.join(path.dirname(keyFile), 'known_hosts');
    writeFileSync(knownHosts, `${GITHUB_HOST_KEY}\n`);
    const slash = (file) => file.replaceAll('\\', '/');
    const ssh = `ssh -i "${slash(keyFile)}" -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile="${slash(knownHosts)}"`;
    git(['clone', '--depth=1', '--quiet', `git@github.com:${FONTS_REPO}.git`, dir], {
      GIT_SSH_COMMAND: ssh,
    });
  });
}

// Makes root/.fonts/ hold exactly the manifest's files; fetches only when one is missing or stale.
export function syncFonts({ root, env = process.env, clone = cloneFonts }) {
  const manifest = readManifest(root);
  const target = path.join(root, '.fonts');
  const ready = ({ hash, name }) =>
    existsSync(path.join(target, name)) && sha256(path.join(target, name)) === hash;
  if (manifest.every(ready)) return;

  const temp = mkdtempSync(path.join(os.tmpdir(), 'fonts-'));
  try {
    const dir = path.join(temp, 'repo');
    try {
      clone(dir, env);
    } catch (error) {
      const reason = env.FONTS_DEPLOY_KEY
        ? error.message.replaceAll(env.FONTS_DEPLOY_KEY, '<key>')
        : error.message;
      throw new FontsError(
        `Could not fetch the fonts from the private repository ${FONTS_REPO} (${reason.split('\n')[0]}). ` +
          'In CI, the Actions secret FONTS_DEPLOY_KEY must hold its read-only deploy key; locally, sign in with `gh auth login` as an account that can read it.',
      );
    }
    for (const { hash, name } of manifest) {
      const file = path.join(dir, name);
      if (!existsSync(file)) throw new FontsError(`${name} is missing from ${FONTS_REPO}.`);
      if (sha256(file) !== hash)
        throw new FontsError(
          `${name} from ${FONTS_REPO} does not match its hash in scripts/fonts.sha256.`,
        );
    }
    mkdirSync(target, { recursive: true });
    for (const { name } of manifest) copyFileSync(path.join(dir, name), path.join(target, name));
  } finally {
    rmSync(temp, { recursive: true, force: true });
  }
}

export function main({ root, env = process.env, clone = cloneFonts, log = console.error }) {
  try {
    syncFonts({ root, env, clone });
    return 0;
  } catch (error) {
    if (!(error instanceof FontsError)) throw error;
    log(`fonts: ${error.message}`);
    return 1;
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  process.exitCode = main({
    root: path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..'),
  });
}
