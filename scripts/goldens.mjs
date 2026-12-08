// Runs a package's golden tests on Linux, as CI does, so the images match CI's.
//
//   node scripts/goldens.mjs <package> [--update]
//
// Fetches the fonts first (scripts/fonts.mjs), builds once an image of Debian pinned by digest
// with the Flutter pinned in .fvmrc, then copies the repository into the container (so the
// host's .dart_tool/ and build/ stay untouched), runs `flutter test --tags golden` in the
// package and copies back the golden images (--update) or the failure images.
import { spawnSync } from 'node:child_process';
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { main as fetchFonts } from './fonts.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

const DEBIAN =
  'debian:bookworm-slim@sha256:e67eeead736ff7bbe258ef088bff683635c561b1fcfefad0806c1df4ab49ce0e';
// The Linux archive of the Flutter in .fvmrc and its hash, from
// https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json.
const FLUTTER = {
  version: '3.47.9',
  sha256: '25ed8c3c29d51a7353f2a944310b478af8214920639524b19c50a19e6c044c5a',
};

function fail(message) {
  console.error(`goldens: ${message}`);
  process.exit(1);
}

const args = process.argv.slice(2);
const update = args.includes('--update');
const unknown = args.filter((arg) => arg.startsWith('--') && arg !== '--update');
const [pkg] = args.filter((arg) => !arg.startsWith('--'));
if (!pkg || unknown.length > 0) fail('usage: node scripts/goldens.mjs <package> [--update]');
const packageDir = path.relative(root, path.resolve(root, pkg)).replaceAll('\\', '/');
if (packageDir.startsWith('..') || !existsSync(path.join(root, packageDir, 'pubspec.yaml')))
  fail(`${pkg} is not a package of this repository.`);

const pinned = JSON.parse(readFileSync(path.join(root, '.fvmrc'), 'utf8')).flutter;
if (pinned !== FLUTTER.version)
  fail(
    `.fvmrc pins Flutter ${pinned}; update FLUTTER in scripts/goldens.mjs (version and sha256) to match.`,
  );

if (fetchFonts({ root }) !== 0) process.exit(1);

const docker = (dockerArgs, options = {}) =>
  spawnSync('docker', dockerArgs, { stdio: 'inherit', ...options });
const image = `fox-drop-goldens:${FLUTTER.version}`;

const dockerfile = `FROM ${DEBIAN}
RUN apt-get update && apt-get install --yes --no-install-recommends ca-certificates curl git unzip xz-utils \\
  && rm -rf /var/lib/apt/lists/*
RUN curl --fail --silent --show-error --location --output /tmp/flutter.tar.xz \\
    https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER.version}-stable.tar.xz \\
  && echo "${FLUTTER.sha256}  /tmp/flutter.tar.xz" | sha256sum --check --quiet \\
  && tar -xJf /tmp/flutter.tar.xz -C /opt && rm /tmp/flutter.tar.xz \\
  && git config --global --add safe.directory /opt/flutter
ENV PATH=/opt/flutter/bin:$PATH
RUN flutter --disable-analytics && flutter precache --no-android --no-ios --no-web
`;
if (
  docker(['build', '--quiet', '--tag', image, '-'], {
    input: dockerfile,
    stdio: ['pipe', 'ignore', 'inherit'],
  }).status !== 0
)
  fail('the image did not build.');

// The files to copy: tracked and untracked ones git does not ignore, and the fonts. Never the
// host's build state, .env, the worktrees under .claude/ or node_modules.
const listed = spawnSync('git', ['ls-files', '-z', '--cached', '--others', '--exclude-standard'], {
  cwd: root,
  encoding: 'utf8',
});
if (listed.status !== 0) fail('git ls-files failed.');
const files = listed.stdout
  .split('\0')
  .filter((file) => file && existsSync(path.join(root, file)))
  .concat(readdirSync(path.join(root, '.fonts')).map((file) => `.fonts/${file}`));

// Inside the container: copy those files, test, copy the images back.
const script = `set -eu
mkdir /work
cat > /tmp/files
tar -C /src --null --files-from=/tmp/files -cf - | tar -C /work -xf -
cd /work && dart pub get --enforce-lockfile > /dev/null
cd "/work/$PACKAGE"
status=0
flutter test --tags golden ${update ? '--update-goldens' : ''} || status=$?
# The images: every changed golden with --update, else the failures' diffs.
find test -name '*.png' | while read -r file; do
  if ! cmp -s "$file" "/src/$PACKAGE/$file" 2>/dev/null; then
    mkdir -p "$(dirname "/src/$PACKAGE/$file")" && cp "$file" "/src/$PACKAGE/$file" && echo "copied $PACKAGE/$file"
  fi
done
exit $status
`;
const run = docker(
  [
    'run',
    '--rm',
    '--interactive',
    '--volume',
    `${root}:/src`,
    '--volume',
    'fox-drop-goldens-pub-cache:/root/.pub-cache',
    '--env',
    `PACKAGE=${packageDir}`,
    image,
    'bash',
    '-c',
    script,
  ],
  { input: files.join('\0'), stdio: ['pipe', 'inherit', 'inherit'] },
);
process.exit(run.status ?? 1);
