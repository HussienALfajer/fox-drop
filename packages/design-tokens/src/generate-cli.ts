// pnpm generate:tokens: writes the CSS and the Dart file, then formats the Dart
// with the pinned SDK so `dart format` in CI finds nothing to change.
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, writeFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

import { CSS_FILE, DART_FILE, generateCss, generateDart } from './generate.ts';

for (const [file, content] of [
  [CSS_FILE, generateCss()],
  [DART_FILE, generateDart()],
] as const) {
  mkdirSync(path.dirname(file), { recursive: true });
  writeFileSync(file, content);
  console.log(`wrote ${file}`);
}

// The pinned SDK's dart (a worktree has no .fvm link: the SessionStart hook
// puts the main checkout's on PATH).
const root = fileURLToPath(new URL('../../../', import.meta.url));
const pinned = path.join(root, '.fvm', 'flutter_sdk', 'bin', 'cache', 'dart-sdk', 'bin', 'dart');
const dart = existsSync(`${pinned}${process.platform === 'win32' ? '.exe' : ''}`) ? pinned : 'dart';
const result = spawnSync(dart, ['format', DART_FILE], { stdio: 'inherit' });
if (result.status !== 0) {
  console.error('generate:tokens: dart format failed');
  process.exit(1);
}
