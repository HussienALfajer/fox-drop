#!/usr/bin/env node
// PreToolUse (Edit|Write|MultiEdit|NotebookEdit): refuses edits to generated files, the
// read-only archives, merged migrations and the slice's locked tests (lib/policy.mjs), and asks
// the owner before an edit outside the project folder.
// Fails closed: any unexpected error blocks the call, a broken import included (the modules load
// inside the try).
import { existsSync, readFileSync, realpathSync } from 'node:fs';
import { basename, dirname, join, resolve } from 'node:path';

/** The path with its links followed; the part that does not exist yet is kept as written. */
function realPath(path) {
  if (existsSync(path)) return realpathSync.native(path);
  const parent = dirname(path);
  return parent === path ? path : join(realPath(parent), basename(path));
}

try {
  const { block, git, projectDir, readEvent } = await import('./lib/io.mjs');
  const { checkEdit, isOutside, toRepoPath } = await import('./lib/policy.mjs');
  const event = await readEvent({ failClosed: true });
  const input = event.tool_input ?? {};
  const filePath = input.file_path ?? input.notebook_path;
  if (!filePath) process.exit(0);

  // The checkout the file is in (a worktree under .claude/worktrees/ is its own root).
  const root = projectDir(event, dirname(resolve(event.cwd ?? '.', filePath)));
  const repoPath = toRepoPath(filePath, root);

  // Merged work is protected; work on the branch is not.
  const onMain = ['main', 'origin/main'].some((ref) => {
    try {
      git(['cat-file', '-e', `${ref}:${repoPath}`], root);
      return true;
    } catch {
      return false;
    }
  });

  const lockedFile = join(root, '.claude', 'state', 'locked-tests.txt');
  const lockedTests = existsSync(lockedFile)
    ? readFileSync(lockedFile, 'utf8')
        .split('\n')
        .map((l) => l.trim())
        .filter((l) => l && !l.startsWith('#'))
        .map((l) => toRepoPath(l, root))
    : [];

  const reason = checkEdit(repoPath, { onMain, lockedTests });
  if (reason) block(reason);

  // Outside the project folder the owner decides, file by file (workflow §10). Links are followed:
  // `.fvm/flutter_sdk` leads to the SDK every project shares.
  const project = process.env.CLAUDE_PROJECT_DIR || projectDir(event);
  if (isOutside(realPath(resolve(event.cwd ?? '.', filePath)), realPath(resolve(project)))) {
    process.stdout.write(
      JSON.stringify({
        hookSpecificOutput: {
          hookEventName: 'PreToolUse',
          permissionDecision: 'allow',
          permissionDecisionReason: `هذا الملف خارج مجلد المشروع: ${filePath}`,
        },
      }),
    );
  }
} catch (err) {
  process.stderr.write(
    `the edit guard failed (${err instanceof Error ? err.message : String(err)}), so the call is refused.\n`,
  );
  process.exit(2);
}
